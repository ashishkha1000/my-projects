// Run with: node --test tests/
const test = require('node:test');
const assert = require('node:assert/strict');
const Bank = require('../js/bank.js');

const DAY = 24 * 3600 * 1000;
const NOW = Date.parse('2026-12-08T12:00:00+05:30');
const fresh = () => Bank.seed(NOW);

test('parseAmount is exact and strict', () => {
  assert.equal(Bank.parseAmount('1,234.5'), 123450);
  assert.equal(Bank.parseAmount('0.1') + Bank.parseAmount('0.2'), 30);
  for (const bad of ['', '-5', '1.234', 'abc', '1e3', '12.']) assert.equal(Bank.parseAmount(bad), null, bad);
});

test('formatINR uses Indian grouping', () => {
  assert.equal(Bank.formatINR(1234567890), '₹1,23,45,678.90');
  assert.equal(Bank.formatINR(-5), '-₹0.05');
  assert.equal(Bank.formatINR(100, { sign: true }), '+₹1.00');
});

test('seed data is consistent: running balances match account balances', () => {
  const s = fresh();
  for (const a of s.accounts) {
    const mine = s.transactions.filter((t) => t.accountId === a.id);
    assert.equal(mine[0].balanceAfter, a.balance, a.id);
    assert.equal(mine.reduce((sum, t) => sum + t.amount, 0), a.balance, a.id);
  }
  // newest first
  for (let i = 1; i < s.transactions.length; i++) assert.ok(s.transactions[i - 1].date >= s.transactions[i].date);
});

test('own transfer moves exact paise and keeps totals', () => {
  const s = fresh();
  const before = Bank.netWorth(s).cash;
  const sav = s.accounts[0].balance;
  Bank.transferOwn(s, { fromId: 'CUR', toId: 'SAV', amount: 123456 }, NOW);
  assert.equal(s.accounts[0].balance, sav + 123456);
  assert.equal(Bank.netWorth(s).cash, before);
  assert.throws(() => Bank.transferOwn(s, { fromId: 'SAV', toId: 'SAV', amount: 100 }, NOW), /different accounts/);
});

test('savings keeps the ₹1,000 minimum balance', () => {
  const s = fresh();
  const sav = s.accounts[0];
  const usable = sav.balance - Bank.LIMITS.minBalanceSavings;
  assert.throws(() => Bank.transferOwn(s, { fromId: 'SAV', toId: 'CUR', amount: usable + 1 }, NOW), /Insufficient funds/);
  Bank.transferOwn(s, { fromId: 'SAV', toId: 'CUR', amount: usable }, NOW);
  assert.equal(sav.balance, Bank.LIMITS.minBalanceSavings);
});

test('payee transfer limits: per-transfer, new payee cooling, daily', () => {
  const s = fresh();
  const payee = s.payees[0];
  s.accounts[1].balance += 100000000; // fund the current account so limits, not balance, are what's tested
  assert.throws(() => Bank.transferToPayee(s, { fromId: 'CUR', payeeId: payee.id, amount: Bank.LIMITS.perTransfer + 1 }, NOW), /Maximum per transfer/);
  const p = Bank.addPayee(s, { name: 'New Person', accountNumber: '123456789', confirmAccountNumber: '123456789', ifsc: 'UTIB0000001' }, NOW);
  assert.throws(() => Bank.transferToPayee(s, { fromId: 'CUR', payeeId: p.id, amount: 5000001 }, NOW + 1000), /first 24 hours/);
  Bank.transferToPayee(s, { fromId: 'CUR', payeeId: p.id, amount: 5000000 }, NOW + 1000);
  Bank.transferToPayee(s, { fromId: 'CUR', payeeId: payee.id, amount: 50000000 }, NOW + 2000);
  assert.throws(() => Bank.transferToPayee(s, { fromId: 'SAV', payeeId: payee.id, amount: 50000000 }, NOW + 3000), /Daily transfer limit/);
  // next day the limit resets
  assert.doesNotThrow(() => Bank.transferToPayee(s, { fromId: 'SAV', payeeId: payee.id, amount: 100000 }, NOW + DAY));
});

test('payee validation', () => {
  const s = fresh();
  const e = Bank.validatePayee({ name: 'X', accountNumber: '12', confirmAccountNumber: '12', ifsc: 'bad' }, s.payees);
  assert.ok(e.name && e.accountNumber && e.ifsc);
  const m = Bank.validatePayee({ name: 'Ok Name', accountNumber: '123456789', confirmAccountNumber: '123456780', ifsc: 'HDFC0000001' }, []);
  assert.match(m.confirmAccountNumber, /do not match/);
  const dup = s.payees[0];
  const d = Bank.validatePayee({ name: 'Dup', accountNumber: dup.accountNumber, confirmAccountNumber: dup.accountNumber, ifsc: dup.ifsc }, s.payees);
  assert.match(d.accountNumber, /already added/);
  assert.equal(Bank.bankFromIfsc('sbin0001234'), 'State Bank of India');
});

test('bill payment validates consumer number and debits', () => {
  const s = fresh();
  assert.throws(() => Bank.payBill(s, { fromId: 'SAV', billerId: 'water', consumerNo: '12', amount: 100 }, NOW), /Consumer number/);
  const bal = s.accounts[0].balance;
  const r = Bank.payBill(s, { fromId: 'SAV', billerId: 'water', consumerNo: 'wb123456', amount: 45000 }, NOW);
  assert.match(r.ref, /^BIL/);
  assert.equal(s.accounts[0].balance, bal - 45000);
  assert.equal(s.transactions[0].category, 'Bills');
});

test('FD maturity uses quarterly compounding', () => {
  // ₹1,00,000 at 7.10% for 12 months: 4 quarters of 1.775%
  assert.equal(Bank.fdMaturity(10000000, 710, 12), 10729129);
  assert.equal(Bank.fdMaturity(10000000, 710, 0), 10000000);
});

test('open and prematurely close an FD', () => {
  const s = fresh();
  const cur = s.accounts[1].balance;
  const fd = Bank.openFD(s, { fromId: 'CUR', amount: 2000000, months: 24 }, NOW);
  assert.equal(fd.rateBps, 710);
  assert.equal(s.accounts[1].balance, cur - 2000000);
  assert.throws(() => Bank.openFD(s, { fromId: 'CUR', amount: 100000, months: 12 }, NOW), /Minimum deposit/);
  Bank.closeFD(s, fd.id, NOW + 200 * DAY);
  assert.equal(fd.status, 'Closed');
  assert.ok(fd.payout > 2000000 && fd.payout < Bank.fdMaturity(2000000, 710, 6));
});

test('EMI and amortisation close the loan exactly', () => {
  const plan = Bank.amortization(50000000, 850, 240); // ₹5,00,000 @ 8.5% for 20y
  assert.equal(plan.emi, 433912);
  assert.equal(plan.rows.at(-1).balance, 0);
  assert.equal(plan.rows.reduce((s, r) => s + r.principal, 0), 50000000);
  assert.equal(Bank.emi(120000, 0, 12), 10000);
});

test('filters, spending summary and CSV', () => {
  const s = fresh();
  const rent = Bank.filterTransactions(s.transactions, { query: 'lakshmi', type: 'debit' });
  assert.equal(rent.length, 3);
  assert.ok(Bank.filterTransactions(s.transactions, { type: 'credit' }).every((t) => t.amount > 0));
  const spend = Bank.spendingByCategory(s.transactions);
  assert.equal(spend[0].category, 'Rent');
  assert.ok(!spend.some((x) => x.category === 'Investments'));
  const csv = Bank.toCSV(rent);
  assert.equal(csv.split('\n').length, 4);
  assert.match(csv.split('\n')[1], /,24000\.00,,/);
});

test('cards: freeze and limit validation', () => {
  const s = fresh();
  Bank.setCardFrozen(s, 'DC1', true);
  assert.equal(s.cards[0].frozen, true);
  assert.throws(() => Bank.setCardLimit(s, 'DC1', 30000000), /cannot exceed/);
  Bank.setCardLimit(s, 'DC1', 1000000);
  assert.equal(s.cards[0].dailyLimit, 1000000);
});
