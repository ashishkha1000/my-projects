/* NovaBank UI: hash router + views. Banking rules live in bank.js. */
(function () {
  'use strict';
  const B = window.Bank;
  const STORE_KEY = 'novabank.v1';
  const SESSION_KEY = 'novabank.session';
  const IDLE_MS = 5 * 60 * 1000;
  const DEMO = { id: 'NB20481937', password: 'Nova@1234' };

  // ---------- state ----------
  let state = load();
  let session = JSON.parse(sessionStorage.getItem(SESSION_KEY) || 'null');
  let loginFails = 0;
  let lockUntil = 0;
  let idleTimer = null;
  let flow = null; // in-progress transfer / bill payment (survives re-render, not reload)

  function load() {
    try {
      const raw = localStorage.getItem(STORE_KEY);
      if (raw) {
        const s = JSON.parse(raw);
        if (s && s.version === 1 && Array.isArray(s.accounts)) return s;
      }
    } catch (e) { /* corrupt storage: fall through to fresh seed */ }
    const s = B.seed();
    localStorage.setItem(STORE_KEY, JSON.stringify(s));
    return s;
  }
  function save() { localStorage.setItem(STORE_KEY, JSON.stringify(state)); }

  // ---------- helpers ----------
  const $ = (sel, root = document) => root.querySelector(sel);
  const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));
  const esc = (v) => String(v == null ? '' : v).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const inr = (p, o) => '<span class="num">' + esc(B.formatINR(p, o)) + '</span>';
  const fmtDate = (iso, time) => new Date(iso).toLocaleString('en-IN', time
    ? { day: '2-digit', month: 'short', year: 'numeric', hour: '2-digit', minute: '2-digit' }
    : { day: '2-digit', month: 'short', year: 'numeric' });
  const initials = (name) => name.split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase();
  const accById = (id) => state.accounts.find((a) => a.id === id);
  const accLabel = (a) => a.type + ' ' + B.maskAccount(a.number);

  function toast(html, kind) {
    const el = document.createElement('div');
    el.className = 'toast' + (kind ? ' ' + kind : '');
    el.innerHTML = html;
    $('#toasts').appendChild(el);
    setTimeout(() => el.remove(), kind === 'sms' ? 15000 : 4000);
  }

  function modal({ title, body, confirm = 'Confirm', danger = false, onConfirm }) {
    const back = document.createElement('div');
    back.className = 'modal-back';
    back.innerHTML = '<div class="modal" role="dialog" aria-modal="true" aria-labelledby="m-title"><h2 id="m-title">' + esc(title) + '</h2>' +
      '<div class="muted">' + body + '</div><div class="actions"><button class="btn ghost" data-x>Cancel</button>' +
      '<button class="btn ' + (danger ? 'danger' : '') + '" data-ok>' + esc(confirm) + '</button></div></div>';
    const close = () => back.remove();
    back.addEventListener('click', (e) => { if (e.target === back || e.target.hasAttribute('data-x')) close(); });
    back.addEventListener('keydown', (e) => { if (e.key === 'Escape') close(); });
    $('[data-ok]', back).addEventListener('click', () => { close(); onConfirm(); });
    document.body.appendChild(back);
    $('[data-ok]', back).focus();
  }

  function fieldErr(form, name, msg) {
    const input = form.elements[name];
    const err = $('[data-err="' + name + '"]', form);
    if (input) input.setAttribute('aria-invalid', msg ? 'true' : 'false');
    if (err) err.textContent = msg || '';
  }
  function clearErrs(form) { $$('[data-err]', form).forEach((e) => fieldErr(form, e.dataset.err, '')); }

  // ---------- session ----------
  function login() {
    session = { at: Date.now() };
    state.user.previousLogin = state.user.lastLogin;
    state.user.lastLogin = new Date().toISOString();
    save();
    sessionStorage.setItem(SESSION_KEY, JSON.stringify(session));
    bumpIdle();
  }
  function logout(reason) {
    session = null;
    flow = null;
    sessionStorage.removeItem(SESSION_KEY);
    clearTimeout(idleTimer);
    location.hash = '#/login';
    if (reason) toast(esc(reason));
  }
  function bumpIdle() {
    if (!session) return;
    clearTimeout(idleTimer);
    idleTimer = setTimeout(() => logout('You were logged out after 5 minutes of inactivity.'), IDLE_MS);
  }
  ['click', 'keydown'].forEach((ev) => document.addEventListener(ev, bumpIdle, { passive: true }));

  // ---------- router ----------
  const NAV = [
    ['dashboard', 'Dashboard', '🏠'],
    ['accounts', 'Accounts', '💳'],
    ['transfer', 'Transfer', '↗️'],
    ['payees', 'Beneficiaries', '👥'],
    ['bills', 'Pay bills', '🧾'],
    ['deposits', 'Deposits', '🏦'],
    ['loans', 'Loan calculator', '📊'],
    ['cards', 'Cards', '🪪'],
    ['profile', 'Profile', '⚙️'],
  ];

  function parseHash() {
    const h = location.hash.replace(/^#\/?/, '');
    const [path, qs] = h.split('?');
    return { route: path || 'dashboard', params: new URLSearchParams(qs || '') };
  }

  function render() {
    const { route, params } = parseHash();
    if (!session) {
      if (route !== 'login') { location.hash = '#/login'; return; }
      return renderLogin();
    }
    if (route === 'login') { location.hash = '#/dashboard'; return; }
    const view = VIEWS[route] || VIEWS.dashboard;
    const app = $('#app');
    app.innerHTML = shell(route, view.title, view.html(params));
    document.title = view.title + ' · NovaBank';
    bindShell();
    if (view.bind) view.bind($('.content'), params);
    window.scrollTo(0, 0);
  }

  function shell(route, title, body) {
    const u = state.user;
    return '<div class="shell"><aside class="sidebar" id="sidebar">' +
      '<a class="brand" href="#/dashboard"><span class="brand-mark">N</span>NovaBank</a><nav class="nav" aria-label="Main">' +
      NAV.map(([r, label, ico]) => '<a href="#/' + r + '"' + (r === route ? ' aria-current="page"' : '') + '><span class="ico" aria-hidden="true">' + ico + '</span>' + label + '</a>').join('') +
      '</nav><div class="sidebar-foot">Demo app · no real money<br>Customer ID ' + esc(u.customerId) + '</div></aside>' +
      '<div class="main"><header class="topbar"><div style="display:flex;gap:12px;align-items:center">' +
      '<button class="btn ghost sm menu-btn" id="menu" aria-label="Open menu">☰</button><h1>' + esc(title) + '</h1></div>' +
      '<div class="who"><div class="hide-sm" style="text-align:right"><div style="font-weight:600">' + esc(u.name) + '</div>' +
      '<div class="small muted">Last login ' + (u.previousLogin ? fmtDate(u.previousLogin, true) : '—') + '</div></div>' +
      '<div class="avatar" aria-hidden="true">' + initials(u.name) + '</div><button class="btn ghost sm" id="logout">Log out</button></div></header>' +
      '<main class="content" id="main">' + body + '</main></div></div>';
  }

  function bindShell() {
    $('#logout').addEventListener('click', () => logout('You have been logged out securely.'));
    $('#menu').addEventListener('click', () => $('#sidebar').classList.toggle('open'));
    $$('.nav a').forEach((a) => a.addEventListener('click', () => $('#sidebar').classList.remove('open')));
  }

  // ---------- login ----------
  function renderLogin() {
    document.title = 'Login · NovaBank';
    $('#app').innerHTML = '<div class="login"><section class="login-art"><a class="brand" href="#/login"><span class="brand-mark">N</span>NovaBank</a>' +
      '<div><h1>Banking that keeps up with you.</h1><ul><li>✓ Instant transfers with OTP confirmation</li><li>✓ Fixed deposits, bills and cards in one place</li>' +
      '<li>✓ Downloadable statements & spending insights</li></ul></div><div class="small muted">Demo application for portfolio purposes. No real accounts or money.</div></section>' +
      '<section class="login-form"><form class="card" id="login-form" novalidate><h2>Log in to Internet Banking</h2><p class="muted small">Use your Customer ID and password.</p>' +
      '<div id="login-alert"></div>' +
      '<div class="field"><label for="cid">Customer ID</label><input id="cid" name="cid" autocomplete="username" inputmode="text" required><div class="err" data-err="cid"></div></div>' +
      '<div class="field"><label for="pwd">Password</label><input id="pwd" name="pwd" type="password" autocomplete="current-password" required><div class="err" data-err="pwd"></div></div>' +
      '<button class="btn block" type="submit">Log in</button>' +
      '<div class="demo-box">Demo credentials: <b>' + DEMO.id + '</b> / <b>' + DEMO.password + '</b><br><button type="button" class="link-btn" id="fill-demo">Fill demo credentials</button></div>' +
      '</form></section></div>';
    const form = $('#login-form');
    $('#fill-demo').addEventListener('click', () => { form.cid.value = DEMO.id; form.pwd.value = DEMO.password; form.pwd.focus(); });
    form.addEventListener('submit', (e) => {
      e.preventDefault();
      clearErrs(form);
      const alertBox = $('#login-alert');
      alertBox.innerHTML = '';
      if (Date.now() < lockUntil) {
        alertBox.innerHTML = '<div class="alert error">Too many attempts. Try again in ' + Math.ceil((lockUntil - Date.now()) / 1000) + ' s.</div>';
        return;
      }
      const cid = form.cid.value.trim().toUpperCase();
      const pwd = form.pwd.value;
      if (!cid) return fieldErr(form, 'cid', 'Enter your Customer ID');
      if (!pwd) return fieldErr(form, 'pwd', 'Enter your password');
      if (cid !== DEMO.id || pwd !== DEMO.password) {
        loginFails++;
        if (loginFails >= 3) { lockUntil = Date.now() + 30000; loginFails = 0; }
        alertBox.innerHTML = '<div class="alert error">Customer ID or password is incorrect.' + (lockUntil > Date.now() ? ' Login locked for 30 seconds.' : '') + '</div>';
        return;
      }
      loginFails = 0;
      login();
      location.hash = '#/dashboard';
    });
  }

  // ---------- shared fragments ----------
  function txnRows(txns, showAccount) {
    if (!txns.length) return '<div class="empty"><span class="ico">🔍</span>No transactions match these filters.</div>';
    return '<div class="table-wrap"><table><thead><tr><th>Date</th><th>Description</th>' + (showAccount ? '<th class="hide-sm">Account</th>' : '') +
      '<th class="hide-sm">Category</th><th class="r">Amount</th><th class="r hide-sm">Balance</th></tr></thead><tbody>' +
      txns.map((t) => '<tr><td class="num small">' + fmtDate(t.date) + '</td><td><div class="txn-desc">' + esc(t.desc) + '</div><div class="small muted">' + esc(t.id) + (t.ref ? ' · ' + esc(t.ref) : '') + '</div></td>' +
        (showAccount ? '<td class="hide-sm small">' + esc(accLabel(accById(t.accountId))) + '</td>' : '') +
        '<td class="hide-sm"><span class="pill">' + esc(t.category) + '</span></td>' +
        '<td class="r ' + (t.amount < 0 ? 'debit' : 'credit') + '">' + inr(t.amount, { sign: true }) + '</td><td class="r hide-sm">' + inr(t.balanceAfter) + '</td></tr>').join('') +
      '</tbody></table></div>';
  }

  function accountOptions(selected) {
    return state.accounts.map((a) => '<option value="' + a.id + '"' + (a.id === selected ? ' selected' : '') + '>' + esc(accLabel(a)) + ' · ' + esc(B.formatINR(a.balance)) + '</option>').join('');
  }

  function receipt(r, title) {
    return '<div class="card receipt"><div class="tick" aria-hidden="true">✓</div><h2>' + esc(title) + '</h2><div class="amt num">' + esc(B.formatINR(r.amount)) + '</div>' +
      '<dl class="summary-list"><dt>Reference</dt><dd class="num">' + esc(r.ref) + '</dd><dt>From</dt><dd>' + esc(accLabel(accById(r.from))) + '</dd>' +
      '<dt>To</dt><dd>' + esc(typeof r.to === 'string' && accById(r.to) ? accLabel(accById(r.to)) : r.to) + '</dd><dt>Mode</dt><dd>' + esc(r.mode) + '</dd>' +
      '<dt>Date & time</dt><dd>' + fmtDate(r.date, true) + '</dd></dl>' +
      '<div class="no-print" style="display:flex;gap:10px;justify-content:center"><button class="btn ghost" onclick="window.print()">Print / save PDF</button><a class="btn" href="#/dashboard">Done</a></div></div>';
  }

  // ---------- OTP step (transfers & bills) ----------
  function startOtp() {
    flow.otp = String(Math.floor(100000 + Math.random() * 900000));
    flow.otpExpires = Date.now() + 120000;
    flow.otpTries = 0;
    toast('📩 SMS from NOVABK: <b>' + flow.otp + '</b> is your OTP to authorise ' + esc(B.formatINR(flow.amount)) + '. Valid 2 min. Never share it.', 'sms');
  }

  function otpHtml() {
    return '<div class="card" style="max-width:460px"><h2>Enter OTP</h2><p class="muted">We sent a 6-digit OTP to ' + esc(state.user.phone) + ' (shown as a notification in this demo).</p>' +
      '<form id="otp-form" novalidate><div class="field"><label for="otp">One-time password</label><input id="otp" name="otp" inputmode="numeric" maxlength="6" autocomplete="one-time-code" style="letter-spacing:6px;font-size:20px">' +
      '<div class="err" data-err="otp"></div></div><div style="display:flex;gap:10px"><button class="btn" type="submit">Authorise payment</button>' +
      '<button class="btn ghost" type="button" id="resend">Resend OTP</button><button class="btn ghost" type="button" id="cancel">Cancel</button></div></form></div>';
  }

  function bindOtp(root, onSuccess) {
    const form = $('#otp-form', root);
    form.otp.focus();
    $('#resend', root).addEventListener('click', () => { startOtp(); fieldErr(form, 'otp', ''); });
    $('#cancel', root).addEventListener('click', () => { flow = null; render(); });
    form.addEventListener('submit', (e) => {
      e.preventDefault();
      const v = form.otp.value.trim();
      if (!/^\d{6}$/.test(v)) return fieldErr(form, 'otp', 'Enter the 6-digit OTP');
      if (Date.now() > flow.otpExpires) return fieldErr(form, 'otp', 'OTP expired. Tap “Resend OTP”.');
      if (v !== flow.otp) {
        flow.otpTries++;
        if (flow.otpTries >= 3) { flow = null; toast('Payment cancelled after 3 wrong OTPs.'); render(); return; }
        return fieldErr(form, 'otp', 'Incorrect OTP. ' + (3 - flow.otpTries) + ' attempt(s) left.');
      }
      $$('.toast.sms').forEach((t) => t.remove()); // the OTP is spent; don't leave it on screen
      try {
        flow.receipt = onSuccess();
        flow.step = 'done';
        save();
      } catch (err) {
        flow.step = 'details';
        flow.error = err.message;
      }
      render();
    });
  }

  // ---------- views ----------
  const VIEWS = {};

  VIEWS.dashboard = {
    title: 'Dashboard',
    html() {
      const nw = B.netWorth(state);
      const since = new Date(Date.now() - 30 * 864e5).toISOString();
      const spend = B.spendingByCategory(state.transactions, since).slice(0, 6);
      const max = spend.length ? spend[0].total : 1;
      const totalSpend = spend.reduce((s, x) => s + x.total, 0);
      const fd = state.deposits.filter((d) => d.status === 'Active').sort((a, b) => a.maturesAt.localeCompare(b.maturesAt))[0];
      const hour = new Date().getHours();
      const greet = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
      return '<div class="page-head"><div><div class="muted">' + greet + ',</div><h2 style="font-size:22px">' + esc(state.user.name.split(' ')[0]) + ' 👋</h2></div></div>' +
        '<div class="grid g3"><div class="card hero"><div class="muted">Total relationship value</div><div class="big num">' + esc(B.formatINR(nw.total)) + '</div>' +
        '<div class="small muted">Accounts ' + esc(B.formatINR(nw.cash)) + ' · Deposits ' + esc(B.formatINR(nw.fds)) + '</div></div>' +
        state.accounts.map((a) => '<a class="card acct" href="#/accounts?id=' + a.id + '" style="text-decoration:none;color:inherit"><div style="display:flex;justify-content:space-between"><h3>' + esc(a.name) + '</h3><span class="pill">' + esc(a.type) + '</span></div>' +
          '<div class="bal num">' + esc(B.formatINR(a.balance)) + '</div><div class="meta"><span class="num">' + B.maskAccount(a.number) + '</span><span>Available ' + esc(B.formatINR(Math.max(0, B.available(a)))) + '</span></div></a>').join('') +
        '</div><div class="card" style="margin-top:16px"><div class="quick">' +
        '<a href="#/transfer"><span class="ico">↗️</span>Send money</a><a href="#/bills"><span class="ico">🧾</span>Pay bills</a><a href="#/deposits"><span class="ico">🏦</span>Open FD</a><a href="#/accounts"><span class="ico">📄</span>Statement</a></div></div>' +
        '<div class="grid g3" style="margin-top:16px"><div class="card span2"><div class="card-head"><h2>Recent transactions</h2><a href="#/accounts">View all</a></div>' + txnRows(state.transactions.slice(0, 6), true) + '</div>' +
        '<div class="stack"><div class="card"><div class="card-head"><h2>Spending · 30 days</h2></div><div class="num" style="font-size:22px;font-weight:700;margin-bottom:12px">' + esc(B.formatINR(totalSpend)) + '</div><div class="bars">' +
        (spend.length ? spend.map((s) => '<div class="bar-row"><span>' + esc(s.category) + '</span><div class="bar" role="img" aria-label="' + esc(s.category + ' ' + B.formatINR(s.total)) + '"><i style="width:' + Math.max(4, Math.round(s.total / max * 100)) + '%"></i></div><span class="num r" style="text-align:right">' + esc(B.formatINR(s.total)) + '</span></div>').join('') : '<div class="muted">No spending yet.</div>') +
        '</div></div>' + (fd ? '<div class="card"><h3>Next FD maturity</h3><div class="num" style="font-size:20px;font-weight:700;margin:6px 0">' + esc(B.formatINR(fd.maturityAmount)) + '</div><div class="small muted">' + esc(fd.id) + ' · matures ' + fmtDate(fd.maturesAt) + '</div></div>' : '') +
        '</div></div>';
    },
  };

  VIEWS.accounts = {
    title: 'Accounts & statements',
    html(p) {
      const a = accById(p.get('id')) || state.accounts[0];
      const cats = [...new Set(state.transactions.map((t) => t.category))].sort();
      return '<div class="seg" role="group" aria-label="Account" style="margin-bottom:16px">' + state.accounts.map((x) => '<button data-acc="' + x.id + '" aria-pressed="' + (x.id === a.id) + '">' + esc(accLabel(x)) + '</button>').join('') + '</div>' +
        '<div class="grid g2"><div class="card"><div class="card-head"><h2>' + esc(a.name) + '</h2><span class="pill green">Active</span></div>' +
        '<div class="num" style="font-size:30px;font-weight:700">' + esc(B.formatINR(a.balance)) + '</div><div class="muted small">Available balance ' + esc(B.formatINR(Math.max(0, B.available(a)))) + (a.type === 'Savings' ? ' (₹1,000 minimum balance)' : '') + '</div></div>' +
        '<div class="card"><dl class="summary-list"><dt>Account number</dt><dd class="num">' + esc(a.number) + '</dd><dt>IFSC</dt><dd>' + esc(a.ifsc) + '</dd><dt>Branch</dt><dd>' + esc(a.branch) + '</dd><dt>Account holder</dt><dd>' + esc(state.user.name) + '</dd></dl></div></div>' +
        '<div class="card" style="margin-top:16px"><div class="card-head"><h2>Statement</h2><div class="no-print" style="display:flex;gap:8px"><button class="btn ghost sm" id="csv">⬇ Download CSV</button><button class="btn ghost sm" onclick="window.print()">🖨 Print</button></div></div>' +
        '<form class="filters no-print" id="filters"><input name="query" placeholder="Search description or reference" aria-label="Search"><select name="type" aria-label="Type"><option value="">All types</option><option value="debit">Debits</option><option value="credit">Credits</option></select>' +
        '<select name="category" aria-label="Category"><option value="">All categories</option>' + cats.map((c) => '<option>' + esc(c) + '</option>').join('') + '</select>' +
        '<input type="date" name="from" aria-label="From date"><input type="date" name="to" aria-label="To date"><button class="btn ghost" type="reset">Clear</button></form>' +
        '<div id="stmt-summary" class="small muted" style="margin-bottom:8px"></div><div id="stmt"></div></div>';
    },
    bind(root, p) {
      const a = accById(p.get('id')) || state.accounts[0];
      $$('[data-acc]', root).forEach((b) => b.addEventListener('click', () => { location.hash = '#/accounts?id=' + b.dataset.acc; }));
      const form = $('#filters', root);
      let current = [];
      const update = () => {
        const f = Object.fromEntries(new FormData(form));
        current = B.filterTransactions(state.transactions, { accountId: a.id, ...f });
        const cr = current.filter((t) => t.amount > 0).reduce((s, t) => s + t.amount, 0);
        const dr = current.filter((t) => t.amount < 0).reduce((s, t) => s - t.amount, 0);
        $('#stmt-summary', root).innerHTML = current.length + ' transactions · Credits <span class="credit num">' + esc(B.formatINR(cr)) + '</span> · Debits <span class="debit num">' + esc(B.formatINR(dr)) + '</span>';
        $('#stmt', root).innerHTML = txnRows(current, false);
      };
      form.addEventListener('input', update);
      form.addEventListener('reset', () => setTimeout(update));
      $('#csv', root).addEventListener('click', () => {
        const blob = new Blob(['﻿' + B.toCSV(current)], { type: 'text/csv;charset=utf-8' });
        const link = document.createElement('a');
        link.href = URL.createObjectURL(blob);
        link.download = 'NovaBank-' + a.type + '-' + B.maskAccount(a.number) + '-statement.csv';
        link.click();
        setTimeout(() => URL.revokeObjectURL(link.href), 1000);
        toast('Statement downloaded (' + current.length + ' rows).');
      });
      update();
    },
  };

  VIEWS.transfer = {
    title: 'Transfer money',
    html(p) {
      if (!flow || flow.kind !== 'transfer') flow = { kind: 'transfer', step: 'details', to: p.get('to') || '', fromId: 'SAV' };
      const steps = ['details', 'review', 'otp', 'done'];
      const head = '<div class="steps no-print">' + ['Details', 'Review', 'Authorise', 'Done'].map((s, i) => '<span class="' + (steps.indexOf(flow.step) >= i ? 'on' : '') + '">' + (i + 1) + '. ' + s + '</span>').join('') + '</div>';
      if (flow.step === 'done') { const r = flow.receipt; flow = null; return head + receipt(r, 'Transfer successful'); }
      if (flow.step === 'otp') return head + otpHtml();
      if (flow.step === 'review') {
        const to = flow.to.startsWith('own:') ? accLabel(accById(flow.to.slice(4))) : (state.payees.find((x) => x.id === flow.to) || {}).name;
        return head + '<div class="card" style="max-width:520px"><h2>Review transfer</h2><div class="num" style="font-size:30px;font-weight:700;margin:14px 0">' + esc(B.formatINR(flow.amount)) + '</div>' +
          '<dl class="summary-list"><dt>From</dt><dd>' + esc(accLabel(accById(flow.fromId))) + '</dd><dt>To</dt><dd>' + esc(to) + '</dd><dt>Mode</dt><dd>' + esc(flow.to.startsWith('own:') ? 'Own account (instant)' : flow.mode) + '</dd>' +
          (flow.note ? '<dt>Remarks</dt><dd>' + esc(flow.note) + '</dd>' : '') + '<dt>Charges</dt><dd>₹0.00</dd></dl>' +
          '<div style="display:flex;gap:10px;margin-top:18px"><button class="btn" id="confirm">Confirm & get OTP</button><button class="btn ghost" id="edit">Edit</button></div></div>';
      }
      const payees = state.payees;
      return head + '<div class="grid g3"><form class="card span2" id="tx" novalidate>' + (flow.error ? '<div class="alert error">' + esc(flow.error) + '</div>' : '') +
        '<div class="grid g2"><div class="field"><label for="fromId">From account</label><select id="fromId" name="fromId">' + accountOptions(flow.fromId) + '</select><div class="err" data-err="fromId"></div></div>' +
        '<div class="field"><label for="to">To</label><select id="to" name="to"><option value="">Select beneficiary or account</option><optgroup label="My accounts">' +
        state.accounts.map((a) => '<option value="own:' + a.id + '"' + (flow.to === 'own:' + a.id ? ' selected' : '') + '>' + esc(accLabel(a)) + '</option>').join('') + '</optgroup><optgroup label="Beneficiaries">' +
        payees.map((x) => '<option value="' + x.id + '"' + (flow.to === x.id ? ' selected' : '') + '>' + esc(x.name) + ' · ' + esc(x.bank) + ' ' + B.maskAccount(x.accountNumber) + '</option>').join('') +
        '</optgroup></select><div class="err" data-err="to"></div></div></div>' +
        '<div class="field"><label for="amount">Amount</label><div class="amount-input"><span>₹</span><input id="amount" name="amount" inputmode="decimal" placeholder="0.00" value="' + (flow.amount ? (flow.amount / 100).toFixed(2) : '') + '"></div><div class="hint" id="avail"></div><div class="err" data-err="amount"></div></div>' +
        '<div class="field" id="mode-field"><label>Transfer mode</label><div class="seg" role="group" aria-label="Mode">' + ['IMPS', 'NEFT'].map((m) => '<button type="button" data-mode="' + m + '" aria-pressed="' + ((flow.mode || 'IMPS') === m) + '">' + m + '</button>').join('') + '</div><div class="hint">IMPS: instant, 24×7 · NEFT: settles in half-hourly batches (simulated as instant)</div></div>' +
        '<div class="field"><label for="note">Remarks (optional)</label><input id="note" name="note" maxlength="40" value="' + esc(flow.note || '') + '"></div>' +
        '<button class="btn" type="submit">Continue</button></form>' +
        '<div class="card"><h3>Transfer limits</h3><dl class="summary-list small" style="margin-top:12px"><dt>Per transfer</dt><dd>' + inr(B.LIMITS.perTransfer) + '</dd><dt>Daily (beneficiaries)</dt><dd>' + inr(B.LIMITS.dailyExternal) + '</dd><dt>New beneficiary, first 24 h</dt><dd>' + inr(B.LIMITS.newPayeeCooling) + '</dd><dt>Savings min. balance</dt><dd>' + inr(B.LIMITS.minBalanceSavings) + '</dd></dl>' +
        '<p class="small muted" style="margin-top:14px">Need someone new? <a href="#/payees">Add a beneficiary</a>.</p></div></div>';
    },
    bind(root) {
      if (!flow) return;
      if (flow.step === 'otp') return bindOtp(root, () => flow.to.startsWith('own:')
        ? B.transferOwn(state, { fromId: flow.fromId, toId: flow.to.slice(4), amount: flow.amount, note: flow.note })
        : B.transferToPayee(state, { fromId: flow.fromId, payeeId: flow.to, amount: flow.amount, note: flow.note, mode: flow.mode || 'IMPS' }));
      if (flow.step === 'review') {
        $('#confirm', root).addEventListener('click', () => { flow.step = 'otp'; startOtp(); render(); });
        $('#edit', root).addEventListener('click', () => { flow.step = 'details'; render(); });
        return;
      }
      const form = $('#tx', root);
      const sync = () => {
        const a = accById(form.fromId.value);
        $('#avail', root).textContent = 'Available: ' + B.formatINR(Math.max(0, B.available(a)));
        $('#mode-field', root).style.display = form.to.value.startsWith('own:') || !form.to.value ? 'none' : '';
      };
      form.addEventListener('change', sync);
      sync();
      $$('[data-mode]', root).forEach((b) => b.addEventListener('click', () => {
        flow.mode = b.dataset.mode;
        $$('[data-mode]', root).forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
      }));
      form.addEventListener('submit', (e) => {
        e.preventDefault();
        clearErrs(form);
        flow.error = null;
        const amount = B.parseAmount(form.amount.value);
        let ok = true;
        if (!form.to.value) { fieldErr(form, 'to', 'Choose who to send money to'); ok = false; }
        if (form.to.value === 'own:' + form.fromId.value) { fieldErr(form, 'to', 'Choose a different account'); ok = false; }
        if (amount == null) { fieldErr(form, 'amount', 'Enter a valid amount, e.g. 2500 or 2500.50'); ok = false; }
        else if (amount === 0) { fieldErr(form, 'amount', 'Amount must be more than ₹0'); ok = false; }
        if (!ok) return;
        Object.assign(flow, { fromId: form.fromId.value, to: form.to.value, amount, note: form.note.value.trim(), mode: flow.mode || 'IMPS' });
        // Dry-run the business rules on a copy so the user sees limit/balance errors before the OTP step.
        try {
          const copy = JSON.parse(JSON.stringify(state));
          if (flow.to.startsWith('own:')) B.transferOwn(copy, { fromId: flow.fromId, toId: flow.to.slice(4), amount });
          else B.transferToPayee(copy, { fromId: flow.fromId, payeeId: flow.to, amount, mode: flow.mode });
        } catch (err) { return fieldErr(form, err.field === 'to' ? 'to' : 'amount', err.message); }
        flow.step = 'review';
        render();
      });
    },
  };

  VIEWS.payees = {
    title: 'Beneficiaries',
    html() {
      const list = state.payees.length ? state.payees.map((x) => {
        const fresh = Date.now() - new Date(x.addedAt).getTime() < 864e5;
        return '<div class="list-item"><div class="initials">' + esc(initials(x.name)) + '</div><div class="grow"><div style="font-weight:600">' + esc(x.name) +
          (x.nickname ? ' <span class="muted small">(' + esc(x.nickname) + ')</span>' : '') + (fresh ? ' <span class="pill amber">New · ₹50,000 cap for 24 h</span>' : '') + '</div>' +
          '<div class="small muted num">' + esc(x.bank) + ' · A/c ' + esc(B.maskAccount(x.accountNumber)) + ' · ' + esc(x.ifsc) + '</div></div>' +
          '<a class="btn sm" href="#/transfer?to=' + x.id + '">Pay</a><button class="btn ghost sm" data-del="' + x.id + '" aria-label="Delete ' + esc(x.name) + '">Delete</button></div>';
      }).join('') : '<div class="empty"><span class="ico">👥</span>No beneficiaries yet. Add one to start sending money.</div>';
      return '<div class="grid g3"><div class="card span2"><div class="card-head"><h2>Saved beneficiaries</h2><span class="muted small">' + state.payees.length + ' saved</span></div>' + list + '</div>' +
        '<form class="card" id="add" novalidate><h2 style="margin-bottom:14px">Add beneficiary</h2>' +
        '<div class="field"><label for="name">Beneficiary name</label><input id="name" name="name" autocomplete="off"><div class="err" data-err="name"></div></div>' +
        '<div class="field"><label for="accountNumber">Account number</label><input id="accountNumber" name="accountNumber" inputmode="numeric" autocomplete="off"><div class="err" data-err="accountNumber"></div></div>' +
        '<div class="field"><label for="confirmAccountNumber">Re-enter account number</label><input id="confirmAccountNumber" name="confirmAccountNumber" inputmode="numeric" autocomplete="off"><div class="err" data-err="confirmAccountNumber"></div></div>' +
        '<div class="field"><label for="ifsc">IFSC</label><input id="ifsc" name="ifsc" style="text-transform:uppercase" maxlength="11" placeholder="e.g. HDFC0001234"><div class="hint" id="bank-hint"></div><div class="err" data-err="ifsc"></div></div>' +
        '<div class="field"><label for="nickname">Nickname (optional)</label><input id="nickname" name="nickname" maxlength="20"><div class="err" data-err="nickname"></div></div>' +
        '<button class="btn block" type="submit">Add beneficiary</button></form></div>';
    },
    bind(root) {
      const form = $('#add', root);
      form.ifsc.addEventListener('input', () => {
        const v = form.ifsc.value.toUpperCase();
        $('#bank-hint', root).textContent = B.IFSC_RE.test(v) ? '🏦 ' + B.bankFromIfsc(v) : '';
      });
      form.addEventListener('submit', (e) => {
        e.preventDefault();
        clearErrs(form);
        const input = Object.fromEntries(new FormData(form));
        const errors = B.validatePayee(input, state.payees);
        if (Object.keys(errors).length) {
          Object.entries(errors).forEach(([k, v]) => fieldErr(form, k, v));
          form.elements[Object.keys(errors)[0]].focus();
          return;
        }
        modal({
          title: 'Add ' + input.name.trim() + '?',
          body: 'A/c ' + esc(input.accountNumber) + ' · ' + esc(input.ifsc.toUpperCase()) + ' (' + esc(B.bankFromIfsc(input.ifsc)) + ').<br><br>For your security you can send up to ₹50,000 to a new beneficiary in the first 24 hours.',
          confirm: 'Add beneficiary',
          onConfirm() {
            const added = B.addPayee(state, input);
            save();
            toast('✓ ' + esc(added.name) + ' added as a beneficiary.');
            render();
          },
        });
      });
      $$('[data-del]', root).forEach((b) => b.addEventListener('click', () => {
        const x = state.payees.find((p) => p.id === b.dataset.del);
        modal({
          title: 'Delete beneficiary?', body: esc(x.name) + ' will be removed. Past transactions are not affected.', confirm: 'Delete', danger: true,
          onConfirm() { B.removePayee(state, x.id); save(); toast('Beneficiary deleted.'); render(); },
        });
      }));
    },
  };

  VIEWS.bills = {
    title: 'Pay bills',
    html() {
      if (flow && flow.kind === 'bill' && flow.step === 'done') { const r = flow.receipt; flow = null; return receipt(r, 'Bill paid'); }
      if (flow && flow.kind === 'bill' && flow.step === 'otp') return otpHtml();
      const sel = flow && flow.kind === 'bill' ? flow.billerId : '';
      const recent = state.transactions.filter((t) => t.category === 'Bills').slice(0, 5);
      return '<div class="grid g3"><div class="card span2"><h2 style="margin-bottom:14px">Choose a biller</h2><div class="quick" style="grid-template-columns:repeat(3,1fr)">' +
        B.BILLERS.map((b) => '<a href="#/bills" data-biller="' + b.id + '" style="' + (sel === b.id ? 'outline:2px solid var(--brand)' : '') + '"><span class="ico">' + b.icon + '</span>' + esc(b.name) + '<span class="small muted" style="font-weight:400">' + esc(b.provider) + '</span></a>').join('') +
        '</div>' + (sel ? billForm(B.BILLERS.find((b) => b.id === sel)) : '<p class="muted" style="margin-top:16px">Select a biller to continue.</p>') + '</div>' +
        '<div class="card"><h2 style="margin-bottom:8px">Recent bill payments</h2>' + (recent.length ? recent.map((t) => '<div class="list-item"><div class="grow"><div style="font-weight:600">' + esc(t.desc.split(' · ')[0]) + '</div><div class="small muted">' + fmtDate(t.date) + '</div></div><span class="debit num">' + esc(B.formatINR(-t.amount)) + '</span></div>').join('') : '<div class="empty">None yet</div>') + '</div></div>';
    },
    bind(root) {
      if (flow && flow.kind === 'bill' && flow.step === 'otp') {
        return bindOtp(root, () => B.payBill(state, { fromId: flow.fromId, billerId: flow.billerId, consumerNo: flow.consumerNo, amount: flow.amount }));
      }
      $$('[data-biller]', root).forEach((a) => a.addEventListener('click', (e) => {
        e.preventDefault();
        flow = { kind: 'bill', step: 'details', billerId: a.dataset.biller };
        render();
      }));
      const form = $('#bill', root);
      if (!form) return;
      form.addEventListener('submit', (e) => {
        e.preventDefault();
        clearErrs(form);
        const amount = B.parseAmount(form.amount.value);
        const consumerNo = form.consumerNo.value.trim();
        if (!/^[A-Za-z0-9]{6,16}$/.test(consumerNo)) return fieldErr(form, 'consumerNo', 'Consumer number must be 6–16 letters or digits');
        if (!amount) return fieldErr(form, 'amount', 'Enter a valid amount');
        try {
          B.payBill(JSON.parse(JSON.stringify(state)), { fromId: form.fromId.value, billerId: flow.billerId, consumerNo, amount });
        } catch (err) { return fieldErr(form, err.field || 'amount', err.message); }
        Object.assign(flow, { fromId: form.fromId.value, consumerNo, amount, step: 'otp' });
        startOtp();
        render();
      });
    },
  };

  function billForm(b) {
    return '<form id="bill" novalidate style="margin-top:20px;max-width:440px"><h3 style="margin-bottom:12px">' + b.icon + ' ' + esc(b.name) + ' · ' + esc(b.provider) + '</h3>' +
      '<div class="field"><label for="consumerNo">Consumer / account number</label><input id="consumerNo" name="consumerNo" autocomplete="off" placeholder="e.g. CP10442871"><div class="err" data-err="consumerNo"></div></div>' +
      '<div class="field"><label for="amount">Amount</label><div class="amount-input"><span>₹</span><input id="amount" name="amount" inputmode="decimal"></div><div class="err" data-err="amount"></div></div>' +
      '<div class="field"><label for="fromId">Pay from</label><select id="fromId" name="fromId">' + accountOptions('SAV') + '</select></div>' +
      '<button class="btn" type="submit">Pay bill</button></form>';
  }

  VIEWS.deposits = {
    title: 'Fixed deposits',
    html() {
      const active = state.deposits.filter((d) => d.status === 'Active');
      const closed = state.deposits.filter((d) => d.status !== 'Active');
      const rates = [[3, 5], [6, 11], [12, 23], [24, 59], [60, 120]];
      return '<div class="grid g3"><div class="card span2"><div class="card-head"><h2>Your deposits</h2><span class="muted small">' + active.length + ' active</span></div>' +
        (active.length ? '<div class="table-wrap"><table><thead><tr><th>Deposit</th><th class="r">Principal</th><th class="r">Rate</th><th class="r">Maturity value</th><th>Matures</th><th></th></tr></thead><tbody>' +
          active.map((d) => '<tr><td><b>' + esc(d.id) + '</b><div class="small muted">' + d.months + ' months' + (d.note ? ' · ' + esc(d.note) : '') + '</div></td><td class="r">' + inr(d.principal) + '</td><td class="r num">' + (d.rateBps / 100).toFixed(2) + '%</td><td class="r credit">' + inr(d.maturityAmount) + '</td><td class="small">' + fmtDate(d.maturesAt) + '</td><td class="r"><button class="btn ghost sm" data-close="' + d.id + '">Close</button></td></tr>').join('') +
          '</tbody></table></div>' : '<div class="empty"><span class="ico">🏦</span>No active deposits.</div>') +
        (closed.length ? '<h3 style="margin:18px 0 6px">Closed</h3>' + closed.map((d) => '<div class="list-item small"><div class="grow">' + esc(d.id) + ' · closed ' + fmtDate(d.closedAt) + '</div><span class="num">Paid out ' + esc(B.formatINR(d.payout)) + '</span></div>').join('') : '') + '</div>' +
        '<form class="card" id="fd" novalidate><h2 style="margin-bottom:14px">Open a deposit</h2>' +
        '<div class="field"><label for="amount">Amount</label><div class="amount-input"><span>₹</span><input id="amount" name="amount" inputmode="decimal" value="50000"></div><div class="hint">Minimum ₹5,000</div><div class="err" data-err="amount"></div></div>' +
        '<div class="field"><label for="months">Tenure (months)</label><input id="months" name="months" type="number" min="3" max="120" value="12"><div class="err" data-err="months"></div></div>' +
        '<div class="field"><label for="fromId">Fund from</label><select id="fromId" name="fromId">' + accountOptions('SAV') + '</select></div>' +
        '<div class="alert info" id="fd-preview"></div><button class="btn block" type="submit">Open deposit</button>' +
        '<table class="small" style="margin-top:16px"><thead><tr><th>Tenure</th><th class="r">Rate p.a.</th></tr></thead><tbody>' +
        rates.map(([a, b]) => '<tr><td>' + a + '–' + b + ' months</td><td class="r">' + (B.fdRate(a) / 100).toFixed(2) + '%</td></tr>').join('') + '</tbody></table></form></div>';
    },
    bind(root) {
      const form = $('#fd', root);
      const preview = () => {
        const amount = B.parseAmount(form.amount.value);
        const months = Number(form.months.value);
        const box = $('#fd-preview', root);
        if (!amount || !Number.isInteger(months) || months < 3 || months > 120) { box.textContent = 'Enter an amount and a tenure of 3–120 months.'; return; }
        const rate = B.fdRate(months);
        const m = B.fdMaturity(amount, rate, months);
        box.innerHTML = 'At <b>' + (rate / 100).toFixed(2) + '%</b> p.a. (compounded quarterly) you get <b class="num">' + esc(B.formatINR(m)) + '</b> — interest <b class="num">' + esc(B.formatINR(m - amount)) + '</b>.';
      };
      form.addEventListener('input', preview);
      preview();
      form.addEventListener('submit', (e) => {
        e.preventDefault();
        clearErrs(form);
        const amount = B.parseAmount(form.amount.value);
        const months = Number(form.months.value);
        if (!amount) return fieldErr(form, 'amount', 'Enter a valid amount');
        try {
          const fd = B.openFD(state, { fromId: form.fromId.value, amount, months });
          save();
          toast('✓ Deposit ' + esc(fd.id) + ' opened. Maturity ' + esc(B.formatINR(fd.maturityAmount)) + ' on ' + fmtDate(fd.maturesAt) + '.');
          render();
        } catch (err) { fieldErr(form, err.field === 'months' ? 'months' : 'amount', err.message); }
      });
      $$('[data-close]', root).forEach((b) => b.addEventListener('click', () => {
        const d = state.deposits.find((x) => x.id === b.dataset.close);
        modal({
          title: 'Close ' + d.id + ' early?',
          body: 'Premature closure pays interest at 1% below the rate for the period actually held. The payout goes to ' + esc(accLabel(accById(d.fromId))) + '.',
          confirm: 'Close deposit', danger: true,
          onConfirm() { const r = B.closeFD(state, d.id); save(); toast('Deposit closed. ' + esc(B.formatINR(r.payout)) + ' credited.'); render(); },
        });
      }));
    },
  };

  VIEWS.loans = {
    title: 'Loan EMI calculator',
    html() {
      return '<div class="grid g3"><form class="card" id="emi" novalidate><h2 style="margin-bottom:14px">Loan details</h2>' +
        '<div class="field"><label for="type">Loan type</label><select id="type" name="type"><option value="850|240|2500000">Home loan</option><option value="925|60|800000">Car loan</option><option value="1099|36|300000" selected>Personal loan</option><option value="950|84|1000000">Education loan</option></select></div>' +
        '<div class="field"><label for="amount">Loan amount</label><div class="amount-input"><span>₹</span><input id="amount" name="amount" inputmode="decimal" value="300000"></div><div class="err" data-err="amount"></div></div>' +
        '<div class="field"><label for="rate">Interest rate (% p.a.)</label><input id="rate" name="rate" inputmode="decimal" value="10.99"><div class="err" data-err="rate"></div></div>' +
        '<div class="field"><label for="months">Tenure (months)</label><input id="months" name="months" type="range" min="6" max="360" step="6" value="36"><div class="hint" id="months-out"></div></div></form>' +
        '<div class="span2 stack"><div class="card"><div class="grid g3" id="emi-out"></div><div class="bar" style="height:14px;margin-top:16px"><i id="emi-split"></i></div><div class="small muted" style="margin-top:6px" id="emi-legend"></div></div>' +
        '<div class="card"><h2 style="margin-bottom:10px">Repayment schedule (yearly)</h2><div id="schedule"></div></div></div></div>';
    },
    bind(root) {
      const form = $('#emi', root);
      form.type.addEventListener('change', () => {
        const [rate, months, amount] = form.type.value.split('|');
        form.rate.value = (rate / 100).toFixed(2);
        form.months.value = months;
        form.amount.value = amount;
        calc();
      });
      const calc = () => {
        clearErrs(form);
        const months = Number(form.months.value);
        $('#months-out', root).textContent = months + ' months (' + (months / 12).toFixed(1).replace('.0', '') + ' years)';
        const amount = B.parseAmount(form.amount.value);
        const rateNum = B.parseAmount(form.rate.value); // "10.99" -> 1099 = basis points
        if (!amount || amount < 1000000) { fieldErr(form, 'amount', 'Enter at least ₹10,000'); return; }
        if (rateNum == null || rateNum > 3600) { fieldErr(form, 'rate', 'Enter a rate between 0 and 36%'); return; }
        const plan = B.amortization(amount, rateNum, months);
        $('#emi-out', root).innerHTML = '<div><div class="muted small">Monthly EMI</div><div class="num" style="font-size:26px;font-weight:700">' + esc(B.formatINR(plan.emi)) + '</div></div>' +
          '<div><div class="muted small">Total interest</div><div class="num debit" style="font-size:20px;font-weight:700">' + esc(B.formatINR(plan.totalInterest)) + '</div></div>' +
          '<div><div class="muted small">Total payable</div><div class="num" style="font-size:20px;font-weight:700">' + esc(B.formatINR(plan.totalPayment)) + '</div></div>';
        const pct = Math.round(amount / plan.totalPayment * 100);
        $('#emi-split', root).style.width = pct + '%';
        $('#emi-legend', root).textContent = 'Principal ' + pct + '% · Interest ' + (100 - pct) + '%';
        const years = [];
        plan.rows.forEach((r) => {
          const y = Math.ceil(r.month / 12) - 1;
          years[y] = years[y] || { year: y + 1, principal: 0, interest: 0, balance: 0 };
          years[y].principal += r.principal;
          years[y].interest += r.interest;
          years[y].balance = r.balance;
        });
        $('#schedule', root).innerHTML = '<div class="table-wrap"><table><thead><tr><th>Year</th><th class="r">Principal paid</th><th class="r">Interest paid</th><th class="r">Balance</th></tr></thead><tbody>' +
          years.map((y) => '<tr><td>Year ' + y.year + '</td><td class="r">' + inr(y.principal) + '</td><td class="r">' + inr(y.interest) + '</td><td class="r">' + inr(y.balance) + '</td></tr>').join('') + '</tbody></table></div>';
      };
      form.addEventListener('input', calc);
      calc();
    },
  };

  VIEWS.cards = {
    title: 'Cards',
    html() {
      return '<div class="grid g2">' + state.cards.map((c) => {
        const linked = c.accountId ? accLabel(accById(c.accountId)) : 'Credit limit ' + B.formatINR(c.creditLimit);
        return '<div class="stack"><div class="bank-card ' + (c.kind === 'Debit' ? 'debit-card' : 'credit-card') + (c.frozen ? ' frozen' : '') + '">' +
          '<div class="row"><b>NovaBank ' + esc(c.kind) + '</b><span>' + esc(c.network) + '</span></div><div class="chip"></div><div class="pan">•••• •••• •••• ' + esc(c.last4) + '</div>' +
          '<div class="row"><span>' + esc(c.holder) + '</span><span>VALID THRU ' + esc(c.expiry) + '</span></div>' + (c.frozen ? '<div class="frost">❄ TEMPORARILY BLOCKED</div>' : '') + '</div>' +
          '<div class="card"><div class="small muted" style="margin-bottom:4px">' + esc(linked) + '</div>' +
          (c.kind === 'Credit' ? '<div style="margin-bottom:8px">Outstanding <b class="num">' + esc(B.formatINR(c.outstanding)) + '</b> · Available <b class="num">' + esc(B.formatINR(c.creditLimit - c.outstanding)) + '</b></div>' : '') +
          '<div class="switch"><div><b>Block card temporarily</b><div class="small muted">Stops all transactions until you unblock it</div></div><input type="checkbox" role="switch" data-freeze="' + c.id + '"' + (c.frozen ? ' checked' : '') + ' aria-label="Block card ending ' + c.last4 + '"></div>' +
          '<div class="switch"><div><b>Online payments</b></div><input type="checkbox" role="switch" data-flag="online" data-card="' + c.id + '"' + (c.online ? ' checked' : '') + ' aria-label="Online payments"></div>' +
          '<div class="switch"><div><b>International usage</b></div><input type="checkbox" role="switch" data-flag="international" data-card="' + c.id + '"' + (c.international ? ' checked' : '') + ' aria-label="International usage"></div>' +
          '<form class="switch" data-limit="' + c.id + '" novalidate><div><b>Daily spend limit</b><div class="small muted">Up to ' + esc(B.formatINR(c.maxLimit)) + '</div><div class="err small debit" data-err="limit"></div></div>' +
          '<div style="display:flex;gap:8px;align-items:center"><div class="amount-input" style="width:150px"><span>₹</span><input name="limit" inputmode="decimal" value="' + (c.dailyLimit / 100) + '" style="font-size:15px" aria-label="Daily limit"></div><button class="btn sm">Save</button></div></form></div></div>';
      }).join('') + '</div>';
    },
    bind(root) {
      $$('[data-freeze]', root).forEach((i) => i.addEventListener('change', () => {
        B.setCardFrozen(state, i.dataset.freeze, i.checked);
        save();
        toast(i.checked ? '❄ Card blocked temporarily.' : '✓ Card unblocked.');
        render();
      }));
      $$('[data-flag]', root).forEach((i) => i.addEventListener('change', () => {
        state.cards.find((c) => c.id === i.dataset.card)[i.dataset.flag] = i.checked;
        save();
        toast((i.dataset.flag === 'online' ? 'Online payments ' : 'International usage ') + (i.checked ? 'enabled.' : 'disabled.'));
      }));
      $$('[data-limit]', root).forEach((f) => f.addEventListener('submit', (e) => {
        e.preventDefault();
        fieldErr(f, 'limit', '');
        const v = B.parseAmount(f.limit.value);
        try {
          if (v == null) throw new B.BankError('Enter a valid amount');
          B.setCardLimit(state, f.dataset.limit, v);
          save();
          toast('✓ Daily limit set to ' + esc(B.formatINR(v)) + '.');
        } catch (err) { fieldErr(f, 'limit', err.message); }
      }));
    },
  };

  VIEWS.profile = {
    title: 'Profile & settings',
    html() {
      const u = state.user;
      return '<div class="grid g2"><div class="card"><div style="display:flex;gap:14px;align-items:center;margin-bottom:16px"><div class="avatar" style="width:56px;height:56px;font-size:20px">' + initials(u.name) + '</div><div><h2>' + esc(u.name) + '</h2><div class="muted">Customer ID ' + esc(u.customerId) + '</div></div></div>' +
        '<dl class="summary-list"><dt>Email</dt><dd>' + esc(u.email) + '</dd><dt>Mobile</dt><dd>' + esc(u.phone) + '</dd><dt>This login</dt><dd>' + (u.lastLogin ? fmtDate(u.lastLogin, true) : '—') + '</dd><dt>Previous login</dt><dd>' + (u.previousLogin ? fmtDate(u.previousLogin, true) : '—') + '</dd></dl></div>' +
        '<div class="card"><h2 style="margin-bottom:10px">Security</h2><ul class="small muted" style="padding-left:18px;margin:0 0 16px"><li>Sessions end automatically after 5 minutes of inactivity.</li><li>Every payment needs a one-time password.</li><li>Login is locked for 30 s after 3 wrong passwords.</li><li>New beneficiaries have a ₹50,000 cap for 24 hours.</li></ul>' +
        '<h2 style="margin:18px 0 10px">Demo data</h2><p class="small muted">All data is stored only in this browser (localStorage).</p><button class="btn danger" id="reset">Reset demo data</button></div></div>';
    },
    bind(root) {
      $('#reset', root).addEventListener('click', () => modal({
        title: 'Reset demo data?', body: 'All transfers, beneficiaries and deposits you created will be replaced with the original sample data.', confirm: 'Reset', danger: true,
        onConfirm() {
          const keepLogin = state.user.lastLogin;
          state = B.seed();
          state.user.lastLogin = keepLogin;
          save();
          toast('Demo data reset.');
          render();
        },
      }));
    },
  };

  window.addEventListener('hashchange', () => {
    const { route } = parseHash();
    // Leaving a payment flow discards it, so a half-finished payment never resumes unexpectedly.
    if (flow && !((flow.kind === 'transfer' && route === 'transfer') || (flow.kind === 'bill' && route === 'bills'))) flow = null;
    render();
  });
  if (session) bumpIdle();
  render();
})();
