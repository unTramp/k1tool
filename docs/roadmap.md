# Roadmap

Planned after the 2.0.0 release. From the architecture & design audit of
2026-10-06; already done then: WCAG AA contrast, design tokens, payout
progress, stricter look, limited parallel requests.

## 2.1 — no value changes

- **Sign in.** A *Paste* button in the address field; validate the `Kr…`
  format before any request; *Submit* → *Continue*; field label
  *Wallet address* instead of *Enter your Kr_wallet*.

## 2.1 — need a decision (they change numbers on screen)

Run the values snapshot and `tool/audit_api.py`; compare with the original app.

- **Est. per day `0.00` while there are earnings.** The pool's `coinsPerDay`
  is 0 for some coins. Options: show `—`, or actual 24 h with a note.
- **Negative Immature** (`-0.000390 ETC`). Options: show 0, or keep as the
  pool reports it.

## Later — design

- Coin row: 24 h earnings instead of the price change badge (price stays on the
  coin screen) — less "trading app".
- Promo card below the coin list instead of above the balance.
- Collapse coins worth `$0.00` into *Small balances*.
- Even vertical rhythm on the coin screen (metrics grid → next payout →
  explorer link).
- Accessibility: semantic labels on charts and amounts; goldens at text scale
  1.3 and 2.0.
- Retake store screenshots (current ones show the old hero card).

## Later — code

- Analyzer: `strict-casts`, `strict-raw-types`, `strict-inference`.
- `SessionStore` instead of `PortfolioBloc` writing SharedPreferences directly.
- Split `portfolio_page.dart` and `coin_page.dart` into section widgets.
- Errors in release are invisible: at least a local log of recent errors and
  *Send diagnostics* in Settings.

## Not planned

- Custom tab bar icons — declined 2026-10-06. (The home-screen widget, first
  kept for Pro, ships free in 2.1.0.)
