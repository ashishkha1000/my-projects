# NovaBank — Internet Banking Web App

A complete retail-banking web app in **vanilla JavaScript**, with no frameworks and no build step. Open `index.html` and it runs. All data is a local mock (localStorage), so it is safe to demo.

**Demo login:** Customer ID `NB20481937` · Password `Nova@1234`. The OTP is shown as an on-screen "SMS".

## Features
| Area | What it does |
|---|---|
| Login & security | Locks out after 3 failed attempts, logs out after 5 min idle, OTP on every payment |
| Dashboard | Net worth, accounts, recent activity, spending by category |
| Statements | Filter by date, type and text, then export CSV |
| Transfers | Between own accounts or to payees: details → review → OTP → receipt |
| Limits | ₹5L per transfer, ₹10L per day, ₹50k to a new payee in its first 24 h, ₹1,000 minimum savings balance |
| Payees | IFSC validation and bank lookup, account-number confirmation |
| Bill pay | Electricity, mobile, DTH and more |
| Fixed deposits | Quarterly compounding, maturity preview, premature closure with penalty |
| Loans | EMI calculator with full amortization schedule |
| Cards | Freeze or unfreeze, set spend limits |

Money is held as **integer paise** everywhere, so there are no floating-point rounding bugs.

## Run
```bash
python -m http.server 8765   # or just open index.html
node --test tests/           # 13 unit tests for the banking logic
```

## Structure
`js/bank.js` holds the pure domain logic (UMD, unit-tested) · `js/app.js` the hash-router UI · `css/styles.css` the responsive styles

## Screenshots
<p>
<img src="screenshots/02_dashboard.png" width="400"/> <img src="screenshots/04_transfer_review.png" width="400"/>
<img src="screenshots/03_statement.png" width="400"/> <img src="screenshots/10_loan_emi.png" width="400"/>
<img src="screenshots/11_cards.png" width="400"/> <img src="screenshots/12_mobile.png" width="200"/>
</p>
