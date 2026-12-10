# Testing

```bash
flutter analyze   # must report "No issues found!"
flutter test      # unit + widget tests, no network
```

## What is covered

| File | Checks |
|---|---|
| `test/miner_stats_test.dart` | `/miner` parsing: `workers` as `[]` and as an object, `÷ coinMul`, daily chart order, activity detection, portfolio totals, the original app's formulas (balance = pending, per day = `coinsPerDay`) |
| `test/pool_stats_test.dart` | `/stats` + `/blocks` + `/dashboard` parsing, luck order, block rewards `÷ coinMulR` (ETC wei case), explorer links |
| `test/format_test.dart` | money in USD / RUB, `< $0.01`, coin decimals, hashrate units, percent, relative time, compact numbers; very large values: billions in USD / RUB, the 100 000 boundary, negatives, zeros, currency codes as symbols (VND, IDR), hashrate above EH/s, separators are no-break spaces |
| `test/charts_test.dart` | sparklines drop the current UTC day |
| `test/demo_mode_test.dart` | demo portfolio contents, live prices override, numbers stable within a day; sign in → demo → Settings → exit, offline |
| `test/screens_test.dart` | Portfolio, coin tabs, Pool, Settings at **320 / 375 / 390 / 430 pt** without overflow; sparkline never overlaps the balance; very long values; theme and currency bottom sheets |
| `test/extreme_values_test.dart` | every screen on extreme data at **320 / 375 / 430 pt**, USD and RUB, light and dark: Portfolio (both hero modes, status line, offline alert), every coin tab, a coin with zeros and `< $0.01`, Pool with sections open, Devices (10 000 rigs), Settings with theme and currency sheets, touch tooltips on all charts. Fails on overflow, text clipped without an ellipsis, numbers cut by an ellipsis or split across lines |
| `test/home_widget_test.dart` | widget snapshot: the balance card's values and labels (RU/EN), currency, top three coins, sparkline points, workers colour, signed out; extreme values: every string filled, no NaN / Infinity, finite trend; `HomeWidgetSync` rewrites it on currency change and sign out and skips duplicates |
| `test/regression/values_snapshot_test.dart` | see below |

## Extreme values

`test/support/extreme_values.dart` holds one set of worst cases for all tests:
balances in the billions and totals of 12+ digits in roubles, a coin priced
at $987k, negative immature, zeros and `< $0.01`, EH/s hashrates, 10 000
rigs with two offline, 60-character worker names, an 8-letter ticker and a
long coin name, a pool with 1.2e24 difficulty and 10-digit block heights.
`ExtremeRepository` serves it to `pumpApp(repository: …)`;
`extremePortfolio()` is used directly by unit tests.
`test/support/layout_checks.dart` has the checks (`expectCleanLayout`,
`scrollThrough`).

Layout rule: a number never loses digits. In `lib/widgets/metrics.dart`
`FitText` shrinks a one-line number instead of wrapping or clipping it, and
`WordWrapText` wraps narrow labels between words only.

The test font draws every glyph as a square, so it is wider than SF Pro —
a check that passes here passes on a device. To look at the real thing:

```bash
flutter test --tags golden --run-skipped --update-goldens test/golden/extreme_golden_test.dart
```

Home screen widgets are native, so they are checked by hand: build a Debug
app whose `HomeWidgetSync` writes `extremePortfolio()` instead of the real
portfolio (don't commit it), then look at the small and medium iOS widgets
(light, dark, tinted) and the 2×2 and 4×2 Android widgets in USD and RUB.

Widget tests run the real app (`MyApp`, router, blocs) on
`FakeRepository` from `test/support/fake_app.dart`, fed by saved API responses
in `test/fixtures/`. Coin logos are replaced with initials
(`CoinAvatar.loadNetworkImages = false`).

## Values snapshot

`test/regression/values_snapshot_test.dart` opens every screen and tab on the
fixtures, collects every number shown (`$0.24`, `0.026630`, `-4.33%`, …) and
compares them with `test/regression/values_before.json`. Labels, order and
layout may change freely — a missing number fails the test.

- **UI change:** the snapshot must pass untouched. That is the proof that a
  redesign didn't change business values.
- **Intentional formula change:** delete `values_before.json`, run the test once
  to record the new baseline, review the diff of the JSON, commit it with the
  formula change.

Relative times (“5 min ago”) are excluded because they depend on the clock.

## Screenshots (golden)

```bash
flutter test --tags golden --run-skipped --update-goldens test/golden
```

Renders Portfolio, Coin, Pool and Settings in dark and light at iPhone 15 size
with real SF fonts (loaded from macOS — this only works on a Mac). Output goes
to `test/golden/goldens/` (not in git). Useful for before/after design reviews.
Skipped in the normal `flutter test` run via `dart_test.yaml`.

## Live API audit

```bash
python3 tool/audit_api.py [wallet …] [--pools etc kaspa …] [--no-active]
```

Recomputes the app's values from live API responses and cross-checks each
against an independent source: *today* vs the chart bar, *24 h* vs
`24hReward`, sum of individual rewards vs *1 h*, sum of worker hashrates vs
`curHashrate`, block rewards vs `avgReward`, luck vs the `lucky` flag.
Runs on the given wallets and a median active miner of seven coins.
Exit code 1 on mismatch; no dependencies beyond Python 3.

Run it whenever you touch `lib/model/` or the API changes.
