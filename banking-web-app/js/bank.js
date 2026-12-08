/*
 * NovaBank core: pure banking logic, no DOM.
 * All money is integer paise (₹1 = 100 paise); never floating-point rupees.
 * Works as a browser global (window.Bank) and as a CommonJS module (tests).
 */
(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.Bank = api;
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';

  class BankError extends Error {
    constructor(message, field) {
      super(message);
      this.name = 'BankError';
      this.field = field || null;
    }
  }

  // ---------- money ----------

  /** "1,234.5" / "1234.50" -> 123450 paise. Returns null if not a valid amount. */
  function parseAmount(input) {
    const s = String(input == null ? '' : input).trim().replace(/,/g, '');
    const m = /^(\d{1,12})(?:\.(\d{1,2}))?$/.exec(s);
    if (!m) return null;
    return Number(m[1]) * 100 + Number((m[2] || '').padEnd(2, '0'));
  }

  const grouping = new Intl.NumberFormat('en-IN');

  /** 123456789 -> "₹12,34,567.89" (Indian grouping). */
  function formatINR(paise, { sign = false } = {}) {
    const neg = paise < 0;
    const abs = Math.abs(paise);
    const body = '₹' + grouping.format(Math.floor(abs / 100)) + '.' + String(abs % 100).padStart(2, '0');
    if (neg) return '-' + body;
    return sign && paise > 0 ? '+' + body : body;
  }

  /** Integer division rounded half away from zero. */
  function divRound(n, d) {
    const q = Math.trunc(n / d);
    const r = n - q * d;
    if (Math.abs(r) * 2 >= Math.abs(d)) return q + ((n < 0) !== (d < 0) ? -1 : 1);
    return q;
  }

  function maskAccount(number) {
    return 'XXXX' + String(number).slice(-4);
  }

  // ---------- limits ----------

  const LIMITS = {
    perTransfer: 50000000,      // ₹5,00,000 per external transfer
    dailyExternal: 100000000,   // ₹10,00,000 per day to payees
    minBalanceSavings: 100000,  // ₹1,000 minimum balance in savings
    newPayeeCooling: 5000000,   // ₹50,000 cap in the first 24h after adding a payee
  };

  // ---------- validation ----------

  const IFSC_RE = /^[A-Z]{4}0[A-Z0-9]{6}$/;

  function validatePayee({ name, accountNumber, confirmAccountNumber, ifsc, nickname }, existing) {
    const errors = {};
    const n = String(name || '').trim();
    if (n.length < 2) errors.name = 'Enter the beneficiary name';
    else if (!/^[A-Za-z][A-Za-z .'-]{1,59}$/.test(n)) errors.name = 'Use letters, spaces and . \' - only';
    const acc = String(accountNumber || '').trim();
    if (!/^\d{9,18}$/.test(acc)) errors.accountNumber = 'Account number must be 9–18 digits';
    else if (acc !== String(confirmAccountNumber || '').trim()) errors.confirmAccountNumber = 'Account numbers do not match';
    const code = String(ifsc || '').trim().toUpperCase();
    if (!IFSC_RE.test(code)) errors.ifsc = 'IFSC must look like ABCD0123456';
    if (!errors.accountNumber && (existing || []).some((p) => p.accountNumber === acc && p.ifsc === code)) {
      errors.accountNumber = 'This beneficiary is already added';
    }
    if (nickname && String(nickname).length > 20) errors.nickname = 'Nickname is at most 20 characters';
    return errors;
  }

  // ---------- state helpers ----------

  function uid(prefix, state) {
    state.seq = (state.seq || 0) + 1;
    return prefix + String(state.seq).padStart(6, '0');
  }

  function dayKey(date) {
    const d = new Date(date);
    return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
  }

  function account(state, id) {
    const a = state.accounts.find((x) => x.id === id);
    if (!a) throw new BankError('Account not found', 'from');
    return a;
  }

  function post(state, acc, amount, desc, category, now, ref) {
    acc.balance += amount;
    const txn = {
      id: uid('TXN', state),
      accountId: acc.id,
      date: new Date(now).toISOString(),
      desc,
      category,
      amount,
      balanceAfter: acc.balance,
      ref: ref || null,
    };
    state.transactions.unshift(txn);
    return txn;
  }

  function available(acc) {
    return acc.type === 'Savings' ? acc.balance - LIMITS.minBalanceSavings : acc.balance;
  }

  function externalSentOn(state, now) {
    const key = dayKey(now);
    return state.transactions
      .filter((t) => t.category === 'Transfer out' && t.amount < 0 && dayKey(t.date) === key)
      .reduce((s, t) => s - t.amount, 0);
  }

  function checkDebit(acc, amount) {
    if (amount > available(acc)) {
      const extra = acc.type === 'Savings' ? ' (keeping ₹1,000 minimum balance)' : '';
      throw new BankError('Insufficient funds: you can use up to ' + formatINR(Math.max(0, available(acc))) + extra, 'amount');
    }
  }

  function requireAmount(amount) {
    if (!Number.isInteger(amount) || amount <= 0) throw new BankError('Enter an amount greater than zero', 'amount');
  }

  // ---------- operations (mutate state, return a receipt) ----------

  /** Move money between two of the customer's own accounts. */
  function transferOwn(state, { fromId, toId, amount, note }, now = Date.now()) {
    requireAmount(amount);
    if (fromId === toId) throw new BankError('Choose two different accounts', 'to');
    const from = account(state, fromId);
    const to = account(state, toId);
    checkDebit(from, amount);
    const ref = uid('REF', state);
    const memo = note ? ' · ' + note : '';
    post(state, from, -amount, 'To own ' + to.type + ' ' + maskAccount(to.number) + memo, 'Self transfer', now, ref);
    post(state, to, amount, 'From own ' + from.type + ' ' + maskAccount(from.number) + memo, 'Self transfer', now, ref);
    return { ref, amount, from: from.id, to: to.id, date: new Date(now).toISOString(), mode: 'Own account' };
  }

  /** Send money to a saved beneficiary (IMPS/NEFT simulated as instant). */
  function transferToPayee(state, { fromId, payeeId, amount, note, mode = 'IMPS' }, now = Date.now()) {
    requireAmount(amount);
    const from = account(state, fromId);
    const payee = state.payees.find((p) => p.id === payeeId);
    if (!payee) throw new BankError('Choose a beneficiary', 'to');
    if (amount > LIMITS.perTransfer) throw new BankError('Maximum per transfer is ' + formatINR(LIMITS.perTransfer), 'amount');
    const ageMs = now - new Date(payee.addedAt).getTime();
    if (ageMs < 24 * 3600 * 1000 && amount > LIMITS.newPayeeCooling) {
      throw new BankError('New beneficiary: up to ' + formatINR(LIMITS.newPayeeCooling) + ' in the first 24 hours', 'amount');
    }
    const sent = externalSentOn(state, now);
    if (sent + amount > LIMITS.dailyExternal) {
      throw new BankError('Daily transfer limit reached: ' + formatINR(LIMITS.dailyExternal - sent) + ' left today', 'amount');
    }
    checkDebit(from, amount);
    const ref = uid('REF', state);
    post(state, from, -amount, mode + ' to ' + payee.name + ' ' + maskAccount(payee.accountNumber) + (note ? ' · ' + note : ''),
      'Transfer out', now, ref);
    return { ref, amount, from: from.id, to: payee.name, date: new Date(now).toISOString(), mode };
  }

  function addPayee(state, input, now = Date.now()) {
    const errors = validatePayee(input, state.payees);
    if (Object.keys(errors).length) {
      const e = new BankError(Object.values(errors)[0]);
      e.errors = errors;
      throw e;
    }
    const payee = {
      id: uid('PAY', state),
      name: input.name.trim().replace(/\s+/g, ' '),
      nickname: (input.nickname || '').trim(),
      accountNumber: input.accountNumber.trim(),
      ifsc: input.ifsc.trim().toUpperCase(),
      bank: bankFromIfsc(input.ifsc),
      addedAt: new Date(now).toISOString(),
    };
    state.payees.push(payee);
    return payee;
  }

  function removePayee(state, id) {
    state.payees = state.payees.filter((p) => p.id !== id);
  }

  const BANKS = { HDFC: 'HDFC Bank', ICIC: 'ICICI Bank', SBIN: 'State Bank of India', UTIB: 'Axis Bank', KKBK: 'Kotak Mahindra Bank', PUNB: 'Punjab National Bank', NOVA: 'NovaBank' };
  function bankFromIfsc(ifsc) {
    return BANKS[String(ifsc).slice(0, 4).toUpperCase()] || 'Other bank';
  }

  const BILLERS = [
    { id: 'electricity', name: 'Electricity', icon: '⚡', provider: 'City Power Ltd' },
    { id: 'mobile', name: 'Mobile postpaid', icon: '📱', provider: 'Airwave Telecom' },
    { id: 'broadband', name: 'Broadband', icon: '🌐', provider: 'FiberNet' },
    { id: 'gas', name: 'Piped gas', icon: '🔥', provider: 'Metro Gas' },
    { id: 'water', name: 'Water', icon: '💧', provider: 'Municipal Water Board' },
    { id: 'dth', name: 'DTH', icon: '📺', provider: 'SkyView DTH' },
  ];

  function payBill(state, { fromId, billerId, consumerNo, amount }, now = Date.now()) {
    requireAmount(amount);
    const biller = BILLERS.find((b) => b.id === billerId);
    if (!biller) throw new BankError('Choose a biller', 'biller');
    if (!/^[A-Za-z0-9]{6,16}$/.test(String(consumerNo || '').trim())) {
      throw new BankError('Consumer number must be 6–16 letters or digits', 'consumerNo');
    }
    const from = account(state, fromId);
    checkDebit(from, amount);
    const ref = uid('BIL', state);
    post(state, from, -amount, biller.name + ' · ' + biller.provider + ' · ' + consumerNo.trim().toUpperCase(), 'Bills', now, ref);
    return { ref, amount, from: from.id, to: biller.provider, date: new Date(now).toISOString(), mode: 'Bill payment' };
  }

  // ---------- deposits & loans ----------

  /**
   * Fixed-deposit maturity with quarterly compounding (Indian bank convention).
   * rateBps: annual rate in basis points (7.10% = 710). Returns paise.
   */
  function fdMaturity(principal, rateBps, months) {
    const quarters = Math.floor(months / 3);
    const remMonths = months % 3;
    let amount = principal;
    for (let q = 0; q < quarters; q++) amount += divRound(amount * rateBps, 40000);
    if (remMonths) amount += divRound(amount * rateBps * remMonths, 120000); // simple interest for the broken quarter
    return amount;
  }

  function fdRate(months) {
    if (months < 6) return 450;
    if (months < 12) return 575;
    if (months < 24) return 690;
    if (months < 60) return 710;
    return 675;
  }

  function openFD(state, { fromId, amount, months }, now = Date.now()) {
    requireAmount(amount);
    if (amount < 500000) throw new BankError('Minimum deposit is ₹5,000', 'amount');
    if (!Number.isInteger(months) || months < 3 || months > 120) throw new BankError('Tenure must be 3–120 months', 'months');
    const from = account(state, fromId);
    checkDebit(from, amount);
    const rateBps = fdRate(months);
    const start = new Date(now);
    const maturityDate = new Date(start);
    maturityDate.setMonth(maturityDate.getMonth() + months);
    const fd = {
      id: uid('FD', state),
      principal: amount,
      rateBps,
      months,
      openedAt: start.toISOString(),
      maturesAt: maturityDate.toISOString(),
      maturityAmount: fdMaturity(amount, rateBps, months),
      fromId,
      status: 'Active',
    };
    state.deposits.push(fd);
    post(state, from, -amount, 'Fixed deposit ' + fd.id + ' opened', 'Investments', now, fd.id);
    return fd;
  }

  /** Premature closure: rate drops 1% and only applies to the time actually held. */
  function closeFD(state, fdId, now = Date.now()) {
    const fd = state.deposits.find((d) => d.id === fdId && d.status === 'Active');
    if (!fd) throw new BankError('Deposit not found');
    const heldMonths = Math.max(0, monthsBetween(new Date(fd.openedAt), new Date(now)));
    const rate = Math.max(0, fdRate(Math.max(heldMonths, 1)) - 100);
    const payout = heldMonths < 1 ? fd.principal : fdMaturity(fd.principal, rate, heldMonths);
    fd.status = 'Closed';
    fd.closedAt = new Date(now).toISOString();
    fd.payout = payout;
    post(state, account(state, fd.fromId), payout, 'Fixed deposit ' + fd.id + ' closed', 'Investments', now, fd.id);
    return fd;
  }

  function monthsBetween(a, b) {
    let m = (b.getFullYear() - a.getFullYear()) * 12 + (b.getMonth() - a.getMonth());
    if (b.getDate() < a.getDate()) m -= 1;
    return m;
  }

  /**
   * EMI for a reducing-balance loan: P·r·(1+r)^n / ((1+r)^n − 1).
   * Uses floating point only for the growth factor, then rounds to paise;
   * the schedule makes the last instalment absorb the rounding so it closes exactly.
   */
  function emi(principal, rateBps, months) {
    if (rateBps === 0) return divRound(principal, months);
    const r = rateBps / 10000 / 12;
    const f = Math.pow(1 + r, months);
    return Math.round((principal * r * f) / (f - 1));
  }

  function amortization(principal, rateBps, months) {
    const pay = emi(principal, rateBps, months);
    const rows = [];
    let balance = principal;
    let totalInterest = 0;
    for (let i = 1; i <= months; i++) {
      const interest = divRound(balance * rateBps, 120000);
      let principalPart = pay - interest;
      if (i === months || principalPart > balance) principalPart = balance;
      balance -= principalPart;
      totalInterest += interest;
      rows.push({ month: i, emi: principalPart + interest, interest, principal: principalPart, balance });
    }
    return { emi: pay, rows, totalInterest, totalPayment: principal + totalInterest };
  }

  // ---------- cards ----------

  function setCardFrozen(state, cardId, frozen) {
    const card = state.cards.find((c) => c.id === cardId);
    if (!card) throw new BankError('Card not found');
    card.frozen = !!frozen;
    return card;
  }

  function setCardLimit(state, cardId, limit) {
    const card = state.cards.find((c) => c.id === cardId);
    if (!card) throw new BankError('Card not found');
    requireAmount(limit);
    if (limit > card.maxLimit) throw new BankError('Limit cannot exceed ' + formatINR(card.maxLimit), 'limit');
    card.dailyLimit = limit;
    return card;
  }

  // ---------- reporting ----------

  function filterTransactions(txns, { accountId, query, type, category, from, to } = {}) {
    const q = String(query || '').trim().toLowerCase();
    return txns.filter((t) => {
      if (accountId && t.accountId !== accountId) return false;
      if (type === 'credit' && t.amount < 0) return false;
      if (type === 'debit' && t.amount > 0) return false;
      if (category && t.category !== category) return false;
      if (from && dayKey(t.date) < from) return false;
      if (to && dayKey(t.date) > to) return false;
      if (q && !(t.desc.toLowerCase().includes(q) || (t.ref || '').toLowerCase().includes(q) || t.id.toLowerCase().includes(q))) return false;
      return true;
    });
  }

  /** Debits grouped by category, largest first: [{category, total}] (total positive paise). */
  function spendingByCategory(txns, sinceIso) {
    const totals = {};
    for (const t of txns) {
      if (t.amount >= 0 || t.category === 'Self transfer' || t.category === 'Investments') continue;
      if (sinceIso && t.date < sinceIso) continue;
      totals[t.category] = (totals[t.category] || 0) - t.amount;
    }
    return Object.entries(totals).map(([category, total]) => ({ category, total })).sort((a, b) => b.total - a.total);
  }

  function csvEscape(v) {
    const s = String(v);
    return /[",\n]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s;
  }

  function toCSV(txns) {
    const head = ['Date', 'Transaction ID', 'Description', 'Category', 'Debit', 'Credit', 'Balance', 'Reference'];
    const plain = (p) => (p / 100).toFixed(2);
    const rows = txns.map((t) => [
      dayKey(t.date), t.id, t.desc, t.category,
      t.amount < 0 ? plain(-t.amount) : '', t.amount > 0 ? plain(t.amount) : '', plain(t.balanceAfter), t.ref || '',
    ]);
    return [head, ...rows].map((r) => r.map(csvEscape).join(',')).join('\n');
  }

  function netWorth(state) {
    const cash = state.accounts.reduce((s, a) => s + a.balance, 0);
    const fds = state.deposits.filter((d) => d.status === 'Active').reduce((s, d) => s + d.principal, 0);
    return { cash, fds, total: cash + fds };
  }

  // ---------- seed data ----------

  function seed(now = Date.now()) {
    const state = {
      version: 1,
      seq: 0,
      user: { name: 'Aarav Sharma', customerId: 'NB20481937', email: 'aarav.sharma@example.com', phone: '+91 98XXXX2210', lastLogin: null },
      accounts: [
        { id: 'SAV', type: 'Savings', name: 'Savings Account', number: '50100284731956', ifsc: 'NOVA0001024', branch: 'Koramangala, Bengaluru', balance: 0 },
        { id: 'CUR', type: 'Current', name: 'Current Account', number: '50200719284603', ifsc: 'NOVA0001024', branch: 'Koramangala, Bengaluru', balance: 0 },
      ],
      payees: [],
      transactions: [],
      deposits: [],
      cards: [
        { id: 'DC1', kind: 'Debit', network: 'RuPay', last4: '4821', holder: 'AARAV SHARMA', expiry: '08/29', accountId: 'SAV', frozen: false, dailyLimit: 5000000, maxLimit: 20000000, online: true, international: false },
        { id: 'CC1', kind: 'Credit', network: 'Visa', last4: '7703', holder: 'AARAV SHARMA', expiry: '11/28', accountId: null, frozen: false, dailyLimit: 10000000, maxLimit: 30000000, online: true, international: true, creditLimit: 30000000, outstanding: 1845650 },
      ],
    };
    const day = 24 * 3600 * 1000;
    const sav = state.accounts[0];
    const cur = state.accounts[1];
    // 60 days of realistic history, oldest first.
    const history = [
      [59, sav, 18500000, 'Opening balance', 'Opening'],
      [59, cur, 42500000, 'Opening balance', 'Opening'],
      [55, sav, -2400000, 'Rent · UPI to Lakshmi Properties', 'Rent'],
      [52, sav, -184900, 'Swiggy · UPI', 'Food'],
      [50, sav, -650000, 'Amazon · Debit card 4821', 'Shopping'],
      [47, sav, -129900, 'Electricity · City Power Ltd', 'Bills'],
      [44, cur, 15000000, 'NEFT from Brightline Consulting · INV-2291', 'Income'],
      [42, sav, -320000, 'Fuel · Indian Oil · Debit card 4821', 'Travel'],
      [38, sav, -99900, 'Netflix · Auto-debit', 'Entertainment'],
      [33, sav, 12500000, 'Salary · Orbit Technologies Pvt Ltd', 'Income'],
      [31, sav, -2400000, 'Rent · UPI to Lakshmi Properties', 'Rent'],
      [29, sav, -458000, 'BigBasket · UPI', 'Groceries'],
      [26, sav, -1250000, 'Flight · IndiGo · Debit card 4821', 'Travel'],
      [24, cur, -2750000, 'GST payment · Challan 7731', 'Taxes'],
      [21, sav, -236500, 'Zomato · UPI', 'Food'],
      [18, sav, -79900, 'Mobile postpaid · Airwave Telecom', 'Bills'],
      [15, sav, 145000, 'Interest credit · Savings', 'Interest'],
      [12, sav, -512000, 'Myntra · Debit card 4821', 'Shopping'],
      [9, cur, 9800000, 'IMPS from Kavya Designs · INV-2307', 'Income'],
      [7, sav, -372400, 'DMart · Debit card 4821', 'Groceries'],
      [4, sav, -149900, 'Broadband · FiberNet', 'Bills'],
      [3, sav, 12500000, 'Salary · Orbit Technologies Pvt Ltd', 'Income'],
      [2, sav, -2400000, 'Rent · UPI to Lakshmi Properties', 'Rent'],
      [1, sav, -88500, 'Uber · UPI', 'Travel'],
    ];
    const old = now - 58 * day;
    addPayee(state, { name: 'Priya Nair', accountNumber: '918273645501', confirmAccountNumber: '918273645501', ifsc: 'HDFC0002231', nickname: 'Sister' }, old);
    addPayee(state, { name: 'Rohan Mehta', accountNumber: '33019284756', confirmAccountNumber: '33019284756', ifsc: 'SBIN0004412', nickname: 'Flatmate' }, old);
    addPayee(state, { name: 'Lakshmi Properties', accountNumber: '120034558812', confirmAccountNumber: '120034558812', ifsc: 'ICIC0000418', nickname: 'Landlord' }, old);
    for (const [ago, acc, amount, desc, category] of history) {
      const at = now - ago * day + 10 * 3600 * 1000;
      if (ago < 20 && !state.deposits.length) openFD(state, { fromId: 'CUR', amount: 10000000, months: 12 }, now - 20 * day);
      post(state, acc, amount, desc, category, at, null);
    }
    return state;
  }

  return {
    BankError, LIMITS, BILLERS, IFSC_RE,
    parseAmount, formatINR, divRound, maskAccount, dayKey,
    validatePayee, addPayee, removePayee, bankFromIfsc,
    transferOwn, transferToPayee, payBill,
    fdRate, fdMaturity, openFD, closeFD, emi, amortization,
    setCardFrozen, setCardLimit,
    filterTransactions, spendingByCategory, toCSV, netWorth, available,
    seed,
  };
});
