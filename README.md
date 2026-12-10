<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo/k1tool-dark.png">
    <img alt="K1TOOL" src="assets/logo/k1tool-light.png" height="56">
  </picture>
</p>

<p align="center">
  <b>Mining monitor for the <a href="https://ru.k1pool.com">k1pool</a> mining pool.</b><br>
  Balances, earnings, workers and pool stats — for every coin you mine, in one place.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white">
  <img alt="iOS" src="https://img.shields.io/badge/iOS-15%2B-000000?logo=apple&logoColor=white">
  <img alt="Android" src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white">
  <img alt="Version" src="https://img.shields.io/badge/version-2.1.1-2DD4C5">
</p>

<p align="center">
  <a href="https://apps.apple.com/app/id6448659231">App Store</a> ·
  <a href="https://play.google.com/store/apps/details?id=com.k1tool">Google Play</a> ·
  <a href="https://andreydorofeev.com/k1tool/">Website</a>
</p>

---

## About

K1TOOL is my own app, designed and built solo from scratch and shipped to the
App Store and Google Play. It grew to **20K+ users** on iOS and Android, and
the k1pool mining pool used it as its partner app for its users.

This repository is a public snapshot of the production code (version 2.1.1),
published as a portfolio piece. Signing keys and store credentials are not
included.

Development happens in a private repository (90 commits since the Flutter
rewrite in September 2026); its history is not published because it contains
internal notes and test data. The first versions of the app date back to 2023.

**Highlights**

- Flutter · BLoC · go_router · Dio, clean split of formulas (`lib/model/`)
  and presentation-only widgets.
- Native home-screen and Lock Screen widgets: SwiftUI/WidgetKit on iOS,
  RemoteViews on Android, fed by a snapshot the app writes.
- 300+ tests: unit, widget, golden screenshots and a values snapshot that
  fails if any displayed number changes.
- Remote config from a public JSON: forced update, maintenance mode,
  promo banner, rating prompt rules.

## Features

- **Portfolio** — total balance across all coins in your currency, earnings for
  the last 24 hours and 30 days, workers online and a 30-day trend.
- **Coin details** — price and change, pending / immature / paid balances,
  estimated coins per day, earnings by period (1h … 30d), daily earnings chart.
- **Workers** — current, average and 24h hashrate, hashrate history, every rig
  with its last share time; offline rigs are listed first.
- **Rewards** — recent block rewards with luck.
- **Pool** — pool and network hashrate, miners online, fee and payout scheme,
  pool luck over the last 50…2000 blocks, recent blocks with explorer links.
- **140+ fiat currencies**, dark and light themes, English and Russian.
- **Demo mode** — explore the app with sample data before you start mining.
- Sign in with just a wallet address: no account, no password, no tracking.

## Screenshots

| Portfolio | Coin | Pool | Workers |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/01-portfolio.jpg" width="200"> | <img src="docs/screenshots/02-coin.jpg" width="200"> | <img src="docs/screenshots/03-pool.jpg" width="200"> | <img src="docs/screenshots/04-workers.jpg" width="200"> |

## Demo mode

**Try demo mode** on the sign-in screen opens a sample wallet: five coins,
several rigs (one of them offline), 30 days of earnings and recent rewards.

- Demo data is generated in the same format as k1pool API responses and parsed
  by the same models, so every number is formatted exactly like a real wallet.
- Prices and exchange rates are live when the API is reachable; built-in values
  are used offline. The Pool tab always shows real pool data.
- A **DEMO** badge marks the Portfolio screen; *Exit demo mode* is in Settings.

It is also the easiest way for App Review to see the app without a wallet.

## Architecture

```
lib/
├── main.dart            entry point, providers
├── config/              routes: tab shell (Portfolio · Workers · Pool · Settings) + /login
├── core/                API base URL, number & money formatting, links, extensions
├── data/                MiningRepository, K1PoolRepository (Dio), AppRepository (real or demo)
├── model/               MinerStats, Portfolio, PoolStats — parsing and formulas
├── demo/                demo wallet and DemoRepository
├── login/               sign-in screen, debug-only test accounts
├── portfolio/           Portfolio screen + PortfolioBloc (sign-in, refresh, sign-out)
├── coin/                coin details: earnings, workers, rewards
├── pool/                Pool tab + PoolCubit (per-pool cache)
├── settings/            Settings screen + SettingsCubit (currency, theme)
├── style/               design tokens: colors, spacing, radii, typography, motion
├── widgets/             presentation-only components and charts
└── workers/             Workers tab: device summary, problems-first list
```

```mermaid
flowchart LR
    UI[Screens] -->|events| B[PortfolioBloc / PoolCubit / SettingsCubit]
    B -->|state| UI
    B --> A[AppRepository]
    A -->|real wallet| K[K1PoolRepository]
    A -->|demo wallet| D[DemoRepository]
    D -->|live prices, pool data| K
    K -->|HTTPS| API[(k1pool public API)]
    K --> M[Models: MinerStats · PoolStats · Portfolio]
    D --> M
```

**Rules of the codebase**

- All formulas live in `lib/model/`. Widgets receive ready values and only
  display them.
- State management is `flutter_bloc`; navigation is `go_router`
  (`StatefulShellRoute` keeps each tab's scroll position).
- Styling goes through tokens in `lib/style/theme.dart` (`AppPalette`,
  `AppSpacing`, `AppRadii`, `AppText`, `AppMotion`).

## Documentation

| | |
|---|---|
| [Product](docs/product.md) | screens and behaviour |
| [Architecture](docs/architecture.md) | layers, state, navigation, conventions |
| [Data & formulas](docs/data-and-formulas.md) | where every number comes from |
| [Design system](docs/design-system.md) | tokens, components, charts |
| [Decisions](docs/decisions.md) | why things are the way they are |
| [Testing](docs/testing.md) | tests, values snapshot, API audit |
| [Release](docs/release.md) | App Store and Google Play checklist |

## Data & formulas

All data comes from the public API at `https://ru.k1pool.com/api`.

| Shown in the app | Source | Conversion |
|---|---|---|
| Balance (pending) | `miner.pendingBalance` | already in coins |
| Immature / Total paid | `miner.immatureBalance` / `miner.paidBalance` | already in coins |
| Est. per day | `miner.coinsPerDay` (pool estimate) | already in coins |
| Earnings by period | `miner.sumrewards[]` | `÷ pool.coinMul` |
| Daily earnings | `miner.rewardsChart` | `÷ pool.coinMul` |
| Recent rewards | `miner.rewards[]` | `÷ pool.coinMul` |
| Pool block rewards | `/blocks/{pool}` → `reward` | `÷ stats.coinMulR` (e.g. wei for ETC) |
| Pool luck | `/blocks/{pool}` → `luck` | `× 100 %`, green when `lucky` |
| Fiat values | `coinPriceUsd`, `/pools` → `rates` | USD × rate |

Endpoints: `/pools`, `/miner/{pool}/{wallet}`, `/stats/{pool}`,
`/blocks/{pool}`, `/dashboard/{pool}`.

## Getting started

```bash
flutter pub get
flutter run
```

Localizations (`lib/l10n/*.arb`) are generated on build; run
`flutter gen-l10n` to regenerate manually.

```bash
dart run flutter_launcher_icons         # app icon from assets/icon/icon.png
dart run flutter_native_splash:create   # splash from assets/splash/
```

## Testing

```bash
flutter analyze
flutter test
```

- **Values snapshot** — `test/regression/values_snapshot_test.dart` renders
  every screen on fixtures and checks that no displayed number changed. After
  an intentional formula change, delete `test/regression/values_before.json`
  and run the test again to record a new baseline.
- **Screenshots** (macOS, real SF fonts):
  `flutter test --tags golden --run-skipped --update-goldens test/golden`
  → `test/golden/goldens/`.
- **Live API audit** — `python3 tool/audit_api.py [wallet …]` recomputes every
  value with the app's formulas and cross-checks it against independent API
  data. Exit code 1 on mismatch.

## Release checklist

- Bump `version` in `pubspec.yaml`.
- Test wallets on the sign-in screen appear in debug builds only.
- Mention **demo mode** in the App Review notes.
- The iOS app supports iPad — App Store Connect needs iPad screenshots too.
- Android release signing reads `android/key.properties` (not in git).

## Notes

- The app depends on the public k1pool API; if it changes, run
  `tool/audit_api.py` first.
- The Dart package is named `wallet` for historical reasons.
