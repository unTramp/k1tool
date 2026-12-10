# Architecture

A small Flutter app organised **by feature**, with three layers:
screens → state (Bloc / Cubit) → data (repositories + models).

## Folders

```
lib/
├── main.dart            wiring: repositories, blocs, router, theme
├── config/app_router.dart
├── core/
│   ├── api.dart         basePoolUrl
│   ├── format.dart      Money, formatCoins/Hashrate/Percent/Compact, timeAgo
│   ├── links.dart       AppLinks: privacy policy, sign up, Telegram
│   └── extensions.dart  context.loc (strings), context.ago (relative time)
├── data/
│   ├── mining_repository.dart   interface
│   ├── k1pool_repository.dart   real data (Dio)
│   ├── app_repository.dart      picks real or demo by wallet id
│   └── app_config_repository.dart  remote config (updates, maintenance) + cache
├── model/               MinerStats, Portfolio/CoinStats/MarketData, PoolStats, AppConfig, Promo, ReviewConfig
├── demo/                demo_portfolio.dart (sample wallet), demo_repository.dart
├── login/               sign-in screen, debug-only test accounts
├── portfolio/           screen + PortfolioBloc
├── coin/                coin details screen
├── pool/                screen + PoolCubit
├── settings/            screen + SettingsCubit
├── home_widget/         HomeWidgetSnapshot (JSON for the home-screen widget),
│                        HomeWidgetSync (writes it on every change)
├── remote_config/       RemoteConfigCubit, UpdateGate (force update / maintenance),
│                        update banner, PromoBanner
├── review/              ReviewService (rules for the system rating prompt),
│                        ReviewPrompt (asks it after a clean wallet load)
├── style/theme.dart     design tokens and ThemeData
├── widgets/             presentation-only components, charts, tab shell
└── l10n/                intl_en.arb, intl_ru.arb (+ generated gen/)
```

## Data flow

```mermaid
flowchart LR
    subgraph UI
      L[LoginPage] & P[PortfolioPage] & C[CoinPage] & PL[PoolPage] & S[SettingsPage]
    end
    L & P & C -->|events / read state| PB[PortfolioBloc]
    PL --> PC[PoolCubit]
    S --> SC[SettingsCubit]
    PB & PC --> AR[AppRepository]
    AR -->|real wallet| K[K1PoolRepository]
    AR -->|demo wallet| D[DemoRepository]
    D -->|live prices, pool data| K
    K -->|HTTPS| API[(k1pool API)]
    K & D --> M[Models]
    PB & SC -.-> SP[(SharedPreferences)]
```

- **Screens** only display ready values. They never compute money, units or
  percentages.
- **Models** (`lib/model/`) parse API JSON and own every formula (unit
  conversion, fiat values, totals). See [Data & formulas](data-and-formulas.md).
- **Repositories** fetch and assemble models. `AppRepository` is the only one
  screens and blocs know about; it routes the demo wallet to `DemoRepository`,
  so no other code checks for demo mode except the few labels that must
  differ (DEMO badge, Settings rows).

## State

| Owner | State | Notes |
|---|---|---|
| `PortfolioBloc` | `status` (`signedOut` · `loading` · `loaded` · `empty` · `error`), `walletId`, `portfolio`, `refreshing` | Sign in, refresh, sign out. On a failed refresh the previous `portfolio` is kept. Persists the wallet id; the last portfolio is cached on disk (`PortfolioCache`). |
| `PoolCubit` | `poolId`, `status` (`idle` · `loading` · `loaded` · `error`), `stats`, `refreshing` | In-memory cache per pool: switching back is instant, then refreshed. One request per pool at a time (a second `refresh()` awaits the running one). `syncWithCoins` keeps the selection within the wallet's coins. |
| `SettingsCubit` | `currency`, `themeMode` | Persisted; dark theme by default. |
| `RemoteConfigCubit` | `status` (`ok` · `softUpdate` · `forceUpdate` · `maintenance`), `config`, `dismissedBuild`, `dismissedPromoIds` | Starts from the cached config, then `check()` on launch and on resume. `UpdateGate` (in `MaterialApp.builder`) covers every route with a blocking screen for force update / maintenance; `SoftUpdateBanner` sits above the Portfolio balance card, `PromoBanner` below it; promo visibility (dates, language, platform, dismissed) is decided by `Promo.forUser`. |

Events of `PortfolioBloc`: `PortfolioLoginRequested(walletId)`,
`PortfolioRefreshRequested`, `PortfolioResumed`, `PortfolioLogoutRequested`,
`PortfolioAutoRefreshTicked`.

- **One refresh at a time.** A refresh while another one runs is ignored;
  `bloc.refresh()` (used by pull-to-refresh) adds the event and waits for the
  running load to finish (40 s safety timeout).
- **`refreshing`** is `true` while data is loading on top of what is shown —
  screens show `RefreshBar` and busy Retry buttons. Every refresh emits
  `refreshing: true` → final state, so a repeated failure is still a new state.
- **Generations.** Login and logout bump a generation counter; results of loads
  started before are dropped (no jumping back into a signed-out wallet).
- **Which pools.** k1pool has no "all coins of a wallet" request, so a
  full scan asks `/miner` on every pool from `/pools` (~35). A normal refresh
  asks `/pools` (prices, rates) + only the pools where the wallet already has
  coins (`onlyPools`, e.g. 3 requests instead of 36). A full scan runs on
  login, pull-to-refresh and Retry (`full: true`), when there are no coins
  yet, and at least every `fullScanInterval` (1 h, `lastFullScan` in
  SharedPreferences, cleared on logout) — so a newly mined coin shows up.
- **Network.** At most 8 `/miner` requests run at once (`mapLimited` in
  `core/async.dart`); a dropped connection or 5xx is retried once after 0.5 s,
  timeouts are not (they are already 20–30 s).
- **Resume** (`PortfolioResumed`) reloads only if the last attempt is older
  than 60 s — coming back from the browser or Control Center doesn't refetch.
- **Foreground auto-refresh.** `PortfolioBloc.setForeground(bool)` and
  `PoolCubit.setForeground(bool)` run a 60 s periodic timer. `PortfolioPage`
  (alive for the whole session as a shell tab) drives both from app lifecycle:
  on in `resumed`, off in `hidden`/`paused`/`detached` and on dispose. The calls
  are synchronous so no timer outlives the screen (widget tests). A tick is
  skipped while loading/signed out or if a refresh happened < 55 s ago; the pool
  tick only refreshes over already shown data.
- **Instant cold start.** `FilePortfolioCache` stores the last non-empty
  portfolio as raw `/miner` responses (`PortfolioCodec`, versioned) in
  `applicationSupportDirectory/portfolio.json`; models are rebuilt with the
  same `fromJson`, so no formulas are duplicated. On launch the cached portfolio
  shows at once with `refreshing: true`, then fresh data replaces it. Demo is
  never cached; logout clears the file.

### Persistence (SharedPreferences)

| Key | Written by | Value |
|---|---|---|
| `id` | `PortfolioBloc` | wallet address, or `demo` |
| `currency` | `SettingsCubit` | lowercase code, e.g. `usd`, `rub` |
| `themeModeName` | `SettingsCubit` | `dark` / `light` / `system` |
| `appConfigJson` | `AppConfigRepository` | last good remote config (JSON) |
| `dismissedUpdateBuild` | `RemoteConfigCubit` | `latest_build` the user dismissed the banner for |
| `dismissedPromoIds` | `RemoteConfigCubit` | promo campaign ids the user closed |
| `reviewInstallId` | `ReviewService` | random id of this install (hex); its hash is the `review.rollout` bucket |
| `reviewFirstLaunchAt` | `ReviewService` | first launch of a build with the rating prompt (ms since epoch) |
| `reviewExistingUser` | `ReviewService` | `true` if a real wallet was already saved at that first launch |
| `reviewLaunches` | `ReviewService` | app launches counted since then |
| `reviewSuccessfulLoads` | `ReviewService` | clean wallet loads, at most one per hour |
| `reviewLastCountedLoadAt` | `ReviewService` | time of the last counted load (ms) |
| `reviewLastRequestAt` | `ReviewService` | when the system rating prompt was last requested (ms) |
| `reviewLastRequestVersion` | `ReviewService` | app version (`2.1.0`) it was requested in |

The last portfolio is a file, not a preference (it can be hundreds of KB):
`portfolio.json` in the app support directory, see above.

## Rating prompt

Only the system dialog (`in_app_review`), never our own "Do you like the
app?" — App Store guideline 5.6.1 and Google Play policy forbid custom review
prompts, gating by opinion and rewards.

- `ReviewPrompt` sits in `MaterialApp.builder` (only when `MyApp.reviewService`
  is set — screen tests leave it out) and listens to `PortfolioBloc`. A load
  counts when it ends in `loaded`, not `refreshing` (the disk cache emits
  `refreshing: true`), with no failed pools and not in demo mode. 2 s later,
  unless a force-update / maintenance screen is up, it calls
  `ReviewService.onSuccessfulLoad(config.review)`.
- `ReviewService` counts the load (one per `loadSpacing` = 1 h, so the 60 s
  auto-refresh doesn't inflate it) and decides (`ReviewVerdict`), in order:
  block present, `enabled`, `build >= min_build`, rollout bucket < `rollout`;
  not the first launch (`reviewLaunches >= 2`); not asked in this app version;
  `cooldown_days` since the last request; `min_days` since the first launch;
  `min_successful_loads`. Existing users (a wallet saved before the first
  launch of this feature) skip `min_days` and need one load. At most one
  request per app session; an unavailable API doesn't count as asked.
- The request is remembered before `requestReview()` is called. Whether the
  dialog actually appears is up to the OS (Apple: ≤ 3 times a year, never in
  TestFlight; Google: its own quota); the app can't know.
- Settings → *Rate the app* calls `openStoreListing(appStoreId: 6448659231)`
  (Google Play finds `com.k1tool` by package name). It is always shown and
  never counts as a request.

## Home-screen widget

The widgets are native: `ios/K1ToolWidget/` (WidgetKit extension, SwiftUI) and
`android/app/src/main/kotlin/com/example/wallet/K1ToolWidgetProvider.kt` with
`res/layout/widget_k1tool.xml`. Neither loads data or computes anything.

- `HomeWidgetSync` sits in `MaterialApp.builder` and listens to
  `PortfolioBloc` and `SettingsCubit` (and the locale). On a change it builds
  `HomeWidgetSnapshot` — formatted strings from the same `Money` / `format`
  helpers and `AppLocalizations` as the screens — and writes it only if it
  differs from the last one.
- Signed out → a `signedOut` snapshot; loading or an error without data → the
  previous snapshot stays.
- Storage: key `snapshot` (JSON, `v: 1`) in the App Group
  `group.com.untramp.f1anker.k1` on iOS, `HomeWidgetPreferences` on Android.
  The widgets ignore an unknown `v`.
- Then `HomeWidget.updateWidget` reloads the iOS timeline (`kind`
  `K1ToolWidget`) and broadcasts an update to `com.k1tool.K1ToolWidgetProvider`.
- `trend` — the balance card's sparkline points (completed days, smoothed).
- Colours are copied from `AppPalette`; there is no theme in the snapshot —
  both widgets follow the device. iOS: the iPhone's appearance and rendering
  mode (full colour / tinted / clear / Lock Screen). Android: `@color/widget_*`
  in `values` / `values-night`; status colours are passed as colour resources
  on Android 12+ (`setColorStateList`), so the launcher recolours them on a
  theme switch without the app.
- Android 12+ gets both layouts at once (`RemoteViews(Map<SizeF, …>)`) and
  the launcher picks one by size; older versions pick it in
  `onAppWidgetOptionsChanged`. The sparkline is a bitmap drawn in white and
  tinted. `updatePeriodMillis` = 1 h only redraws (stale time), no network.
- The iOS extension needs iOS 17 (`containerBackground`, rendering modes); the
  app itself still supports iOS 15 — older systems just don't offer the widget.

## Navigation

`go_router` with a `StatefulShellRoute.indexedStack` (each tab keeps its state):

| Path | Screen | Tab |
|---|---|---|
| `/` | Portfolio | Portfolio |
| `/coin/:pool` | Coin details (e.g. `/coin/kaspa`) | Portfolio |
| `/pool` | Pool | Pool |
| `/settings` | Settings | Settings |
| `/login` | Sign in | — (outside the tab shell) |

The start location is `/` when a wallet id is saved, otherwise `/login`.
Signing out navigates to `/login`.

## Errors and loading

- Network errors never reach the user as text: blocks map them to `error`
  status, screens show `InlineError` (data kept) or `EmptyState` (nothing yet).
- **Per-coin failures.** `K1PoolRepository` tells apart *active*, *inactive* and
  *failed* pools (`Portfolio.failedPools`). `Portfolio.withStaleFrom(previous)`
  keeps a coin that failed this time with its previous data (`staleCoins`), and
  Portfolio shows *Some coins didn't refresh · Retry*. A coin never silently
  disappears from the total.
- Failures of pools where the wallet has nothing don't count — `btc` answers
  HTTP 500 to every `Kr…` address. If **most** pools fail
  (`Portfolio.mostlyFailed`) and nothing loaded, the status is `error`, not
  *No activity*.
- Timeouts: connect 20 s, receive 30 s (API); 5 s for the remote config.
- **Loading is always visible:** skeletons before the first data, `RefreshBar`
  (2 px line under the app bar) while refreshing shown data, a spinner inside
  Retry buttons (`busy`), the Pool tab shows its skeleton while the portfolio is
  still loading. *Updated* shows the date when the data is not from today.

### Error reporting

`lib/core/error_reporter.dart` is the single entry point:
`ErrorReporter.report(error, stack, area: 'portfolio' | 'miner' | 'pool' | 'config' | 'demo' | 'widget', tags: …)`.

- **Nothing is sent** — no error-reporting SDK ships in the app (see
  [decisions](decisions.md)). `report` filters and `debugPrint`s the error.
- The filter is ready for a future backend: network-offline errors are skipped,
  per-coin HTTP errors are skipped (`btc` answers 500 for every `Kr…` address),
  the same error is reported once per launch, wallet addresses are replaced
  with `<wallet>` (`ErrorReporter.scrub`).
- To enable Sentry: follow the checklist in the `ErrorReporter` doc comment
  (dependency, `SentryFlutter.init` in `run`, `captureException` in `report`,
  privacy options) and update the store privacy labels.

## Dependencies

| Package | Why |
|---|---|
| `flutter_bloc`, `equatable` | state management |
| `go_router` | navigation with a stateful tab shell |
| `dio` | HTTP |
| `shared_preferences` | wallet id and settings |
| `intl`, `flutter_localizations` | number formats, EN/RU strings |
| `fl_chart` | sparklines, bar and line charts |
| `cached_network_image` | coin logos from k1pool |
| `url_launcher` | explorer, Telegram, documents |
| `flutter_native_splash` | splash screen (kept while the app starts) |
| `cupertino_icons` | icon set |
| `package_info_plus` | current build number (update check) |
| `in_app_review` | system rating dialog, App Store / Google Play page |
| `home_widget` | hands the widget snapshot to iOS (App Group) and Android (SharedPreferences) and asks the system to redraw |
| dev: `flutter_launcher_icons`, `flutter_lints` | icons generation, lints |

## Conventions

- New number on screen → add a getter to a model, test it in
  `test/miner_stats_test.dart` or `test/pool_stats_test.dart`.
- New UI → compose from `lib/widgets/` and tokens from `lib/style/theme.dart`.
  Colors always come from `AppPalette`; text starts from an `AppText` role
  (a size tweak via `copyWith`, as in the coin header, is fine — a new ad-hoc
  style is not).
- New string → add to both `lib/l10n/intl_en.arb` and `intl_ru.arb`
  (`intl_ru.arb` is the template).
- Comments in code are in Russian; docs and commit messages in English.
- The Dart package is called `wallet` for historical reasons; imports look like
  `package:wallet/...`.
