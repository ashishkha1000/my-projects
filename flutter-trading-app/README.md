# Flutter Trading App

A watchlist → live market → buy/sell → holdings flow for 10 NSE stocks, driven by a
mock real-time market feed. Built for the **021 Trading App Flutter assignment**.

- 📦 **APK:** [TradingApp-v1.0.0.apk](https://github.com/ashishkha1000/my-projects/releases/download/flutter-trading-app-v1.0.0/TradingApp-v1.0.0.apk)
- 🎬 **Walkthrough video:** [TradingApp-Walkthrough.mp4](https://github.com/ashishkha1000/my-projects/releases/download/flutter-trading-app-v1.0.0/TradingApp-Walkthrough.mp4)

<p>
  <img src="screenshots/01_watchlist.png" width="200"/>
  <img src="screenshots/03_picker.png" width="200"/>
  <img src="screenshots/05_ticket_error.png" width="200"/>
  <img src="screenshots/08_holdings.png" width="200"/>
</p>

## Run it

Requires Flutter **stable** (built and tested on 3.24.3, Dart 3.5). No backend, keys or extra setup:

```bash
cd flutter-trading-app
flutter pub get && flutter run
```

Tests and static analysis:

```bash
flutter test      # 14 tests: money maths, validation, portfolio, feed, watchlists, end-to-end widget flow
flutter analyze   # no issues
```

## Features

| Area | What's there |
|---|---|
| **Watchlists** | Create / rename / delete multiple lists (names validated: non-empty, ≤ 24 chars, unique). Add stocks through a picker with live prices. Drag handle to reorder; swipe to remove, with Undo. Each row shows symbol, LTP, change and change % live. Empty states for "no lists" and "empty list". Persisted across restarts. HDFCBANK is in both default lists to show that the same stock shows identical prices everywhere. |
| **Live market** | Every row flashes green or red on its own ticks. Tick rate is configurable in *Feed settings* (0.5 to 20 ticks/s per stock = 5 to 200 ticks/s overall), with a live "measured ticks/s" readout and pause/resume. A Markets tab shows all 10 stocks with day low/high. |
| **Buy / Sell ticket** | Opens pre-filled from any row. Stock picker, BUY/SELL toggle, live LTP, quantity. Live order value, balance (buy) or shares held (sell) with inline errors. Rejects empty, negative, fractional, zero, non-numeric and absurdly large quantities. Submit is disabled while invalid. Fills at the LTP **at the instant of submit**, then shows a confirmation screen. Wallet balance (starts at ₹10,00,000) and order history persist. |
| **Holdings** | Each row shows quantity, average cost, LTP, current value and P&L in ₹ and %, all live. Sort by P&L (default, high to low), symbol, or current value; the list re-sorts live as prices move. A summary card shows invested, current value and total P&L, and always equals the sum of the rows. Tap a row to sell. Empty state. Persisted. |
| **Orders** | History with fill price, value and realised P&L on sells, plus the wallet balance. |

## Architecture

```
lib/
  core/        money.dart (integer-paise Money), stocks.dart, storage.dart (KeyValueStore)
  market/      market_feed.dart (mock feed), quote.dart
  features/
    watchlist/ model, repository (JSON), controller (ChangeNotifier), screen, picker sheet
    trading/   models, order_validation, portfolio (wallet+holdings+orders), ticket, confirmation, orders
    holdings/  screen + pure sort/total helpers
    market/    all-stocks screen
    settings/  tick-rate setting + feed settings screen
  widgets/     live_quote.dart (per-symbol listener + flash), throttled_semantics.dart, common.dart
  app/         AppScope (DI), theme, home shell
```

There's no state-management package. `ChangeNotifier`/`ValueNotifier` plus a small `InheritedWidget` (`AppScope`) are enough here, and they make rebuild boundaries explicit.

### Real-time updates without jank

- **One `ValueNotifier<Quote>` per symbol.** A row subscribes only to its own symbol through `LiveQuoteBuilder`, so a TCS tick rebuilds only the TCS price cell. Nothing above it rebuilds: not the list, the screen, or the other rows. Static parts of a row (symbol, name, drag handle) are outside the listener. Each row is in a `RepaintBoundary`.
- `AppScope.of` uses `getInheritedWidgetOfExactType`, so reading services never registers a rebuild dependency.
- **The feed is a single 16 ms pump loop.** It uses elapsed-time accounting with fractional carry, not one timer per tick. 200 ticks/s costs the same number of timer wakeups as 5 ticks/s. Catch-up after a stall is capped, so no tick bursts follow.
- **Holdings re-sorting** listens to the held symbols only, recomputes the order on each tick, and calls `setState` only when the order *changes*. Otherwise rows update themselves.
- Bottom tabs are an `IndexedStack` wrapped in `TickerMode`. Hidden tabs keep their state but stop animating. Because prices live in the feed and not in widgets, every screen is current the moment you return to it. The feed pauses when the app is backgrounded.
- Tabular figures stop ticking digits from shifting the layout.

### Accessibility at stress tick rates

On a device, I found that once an accessibility service is attached (TalkBack, Switch Access, or UI automation), every tick changes the semantics tree. At high rates that floods the Android UI thread and input stalls ("app isn't responding"), even though the app *looks* fine. `ThrottledSemantics` fixes this. It hides the raw ticking text from screen readers and exposes a spoken label instead ("1,452.30 rupees, up 0.85 percent"), refreshed at most every 2 s.

### Money

All money is an integer number of **paise** (`Money`), never a `double`:

- `order value = LTP × quantity` is exact integer multiplication.
- A holding stores its **total invested**, not an average. The average cost is derived as `invested ÷ qty`, rounded half away from zero, so repeated buys never accumulate rounding drift.
- A partial sell removes `invested × sold/held`, rounded. The remaining shares keep their average, and realised P&L is `proceeds − cost removed`.
- The holdings summary uses the same per-row maths as the rows, so total P&L always equals the sum of the rows. A test checks this after hundreds of random ticks.
- Prices move on the NSE tick size of ₹0.05, within a ±10% circuit band.

### Persistence

`shared_preferences` sits behind a small `KeyValueStore` interface; tests use an in-memory store. The wallet, holdings and order history are saved together as **one JSON document**, so balance and holdings can never be out of sync. Corrupt or unknown data (for example a symbol that no longer exists) is dropped, and the app falls back to defaults instead of crashing.

## Mock feed

`MarketFeed` runs a random walk per stock:

- Gaussian steps of about 0.03% per tick, snapped to ₹0.05.
- A gentle mean reversion toward the reference price.
- A ±10% circuit band.

It tracks LTP, previous close, day high and low, and tick direction. The default rate is 2 ticks/s per stock (20/s overall). Use **Feed settings (⚙ / sliders icon)** for stress levels up to 200 ticks/s overall.

## Design decisions & trade-offs

- **Market orders only, filled instantly at the LTP at submit.** This is what the brief describes. No limit orders, no partial fills.
- **Watchlist names are unique, ignoring case**, so users can't create two "Banking" lists by accident.
- **Buy and sell from anywhere.** Watchlist and market rows open the ticket as BUY; holdings rows open it as SELL. The side can be switched in the ticket.
- **The quantity field accepts `.` and `-` on purpose,** so invalid input gets an explanation ("must be a whole number") instead of keystrokes being silently ignored.
- **Max quantity is 1,00,000 per order,** as a sanity guard.
- **Settings has "Reset account"** for demos.

## Screenshots

<p>
  <img src="screenshots/02_empty_watchlist.png" width="160"/>
  <img src="screenshots/04_custom_watchlist.png" width="160"/>
  <img src="screenshots/06_ticket.png" width="160"/>
  <img src="screenshots/07_confirmation.png" width="160"/>
  <img src="screenshots/09_orders.png" width="160"/>
  <img src="screenshots/10_market.png" width="160"/>
  <img src="screenshots/11_settings.png" width="160"/>
  <img src="screenshots/13_sell_confirmation.png" width="160"/>
</p>
