# Decisions

Why the app is the way it is. Newest first. Each entry: context → decision →
consequences.

## Rating prompt: system dialog only, controlled by remote config
- **Context:** we want more ratings in the stores. A promo-banner style "Rate
  us" card was considered. App Store 5.6.1 allows only the system review API;
  Google Play forbids asking for an opinion before the dialog ("Do you like
  the app?" → only happy users get the dialog) and rewarding reviews.
- **Decision:** `in_app_review`: the system dialog after a clean wallet load,
  with rules in `ReviewService` (not on first launch, min loads / days,
  cooldown, once per version) and a `review` block in `config.json` that
  switches it on, sets thresholds and a rollout percentage; missing block =
  off. Plus a permanent *Rate the app* row in Settings → Support that opens
  the store page. No banner.
- **Consequences:** no custom UI to design or review; the OS may silently not
  show the dialog and we can't know. Effect is measured only by ratings per
  version in the store consoles (no analytics). Rollout can be stopped without
  a release.

## Stale coins instead of silently dropping them
- **Context:** when one `/miner` request failed, that coin vanished from
  Portfolio and the total dropped; if all failed, users saw "No activity".
- **Decision:** failed coins keep their previous data and are flagged
  (*Some coins didn't refresh*); "no activity" only when the pools answered.
  Pools that fail for every address (`btc`) are ignored.
- **Consequences:** totals don't jump down because of the network.

## Error reporting prepared, Sentry not shipped
- **Context:** errors were handled but invisible in release builds. Sentry was
  wired in (no PII, wallet addresses scrubbed), but the free plan is a 14-day
  trial, its SDK adds ~2–4 MB and its privacy manifest declares diagnostics.
- **Decision:** no error-reporting SDK. `ErrorReporter` stays as the single
  entry point with the filter and scrubbing, so a backend can be plugged in
  with a few lines.
- **Consequences:** store privacy answers stay *Data Not Collected*; release
  errors are not visible — rely on store crash reports (Play Console *Android
  vitals*, Xcode *Organizer → Crashes*).

## Remote config in a public GitHub repo
- **Context:** a forced update only works in builds that already contain the
  check; version 2.0.0 was about to ship.
- **Decision:** `config.json` in the public repo `unTramp/k1tool-config`,
  served by GitHub Pages (`raw.githubusercontent.com` turned out to keep stale
  copies for 5–10 minutes with no way to purge). Min / latest build per platform,
  maintenance switch, optional texts. Cached on device; fails open.
- **Consequences:** free, versioned by git, no SDK. 1–2 min propagation after a commit.
  The file is public — it must never contain secrets.

## Analytics: store consoles only
- **Context:** we want installs and active users per version. (No error
  reporting SDK either — see above.)
- **Decision:** use App Store Connect *App Analytics* and Google Play Console
  *Statistics*; no analytics SDK in the app.
- **Consequences:** "no tracking" stays true (App Store privacy label, Play Data
  safety). No custom funnels (e.g. demo → real wallet); revisit with a
  privacy-first tool (TelemetryDeck, Aptabase) if needed.

## Home-screen widget: a snapshot written by the app
- **Context:** groundwork for *Pro* (see Monetization). A widget can't run
  Flutter; computing values again in Swift and Kotlin would duplicate the
  formulas and let the widget disagree with the app.
- **Decision:** the app writes a ready-made JSON snapshot (formatted strings,
  `lib/home_widget/`) after every portfolio, currency, theme or language change;
  the iOS (WidgetKit) and Android (AppWidget) widgets only display it. No
  network in the widgets, no background refresh.
- **Consequences:** numbers always match the app; the widget is as fresh as the
  last time the app loaded data, so it shows the update time (highlighted after
  3 hours). Both widgets follow the device theme rather than the app theme
  (on iOS also Tinted, Clear and the Lock Screen); the iOS one needs iOS 17.
  Self-refresh can
  be added later (native fetch or server pushes). Ships free in 2.1.0 (not gated
  by Pro).

## Sparklines end with yesterday
- **Context:** the last point of `rewardsChart` is today's incomplete day, so
  every 30-day trend visibly "crashed" at the end.
- **Decision:** sparklines drop the current UTC day (`completedDays()`); the
  daily bar chart and the *Today* row still show it.
- **Consequences:** trends read honestly; no number changed.

## Demo is a separate repository
- **Context:** people install the app before they mine; App Review needs a way
  in without a wallet.
- **Decision:** *Try demo mode* signs in with the wallet id `demo`.
  `AppRepository` routes it to `DemoRepository`, which generates data in the
  API's own format and parses it with the same models. Prices, rates and pool
  data stay live when online.
- **Consequences:** demo numbers are formatted exactly like real ones; the
  network repository knows nothing about demo.

## Block rewards divide by `coinMulR`
- **Context:** ETC blocks showed `1 640 407 984 ETC`.
- **Decision:** `/blocks` rewards are in the smallest coin unit → `÷ coinMulR`;
  miner rewards keep `÷ coinMul`. Verified on five coins.
- **Consequences:** a test pins the ETC case; the audit script checks both.

## Keep the original app's formulas
- **Context:** a rewrite had changed two values: balance became
  pending + immature, and "coins per day" became actual 24 h rewards.
- **Decision:** balance = `pendingBalance`; *Est. per day* = `coinsPerDay`
  (the pool's estimate). Actual 24 h rewards stay in the earnings table.
- **Consequences:** `test/miner_stats_test.dart` pins both formulas; the values
  snapshot guards every number on screen.

## Premium redesign, same product
- **Context:** the first redesign was informative but looked like a Material
  template.
- **Decision:** Tangem-like *mood* (near-black, graphite, restraint) with the
  K1 turquoise accent and the existing structure; tabs Portfolio · Pool ·
  Settings; coin details split into Earnings / Workers / Rewards.
- **Consequences:** design tokens and components in `lib/style` and
  `lib/widgets`; the business values were proven unchanged by the snapshot.

## Sign in with a wallet address only
- **Context:** the pool's code check (`/k1tool/{wallet}/{code}`) accepts only
  numeric codes while k1pool now issues alphanumeric ones; `/allworkers` is
  gone.
- **Decision:** sign in with the address; active coins are found by querying
  `/miner` for every pool.
- **Consequences:** anyone can view any public address (the data is public on
  the pool's site anyway).

## Remove Firebase and dead features
- **Context:** k1pool stopped maintaining the API behind pushes, the news feed,
  ZIL and code verification; Firebase served only those.
- **Decision:** remove Firebase (Remote Config, Messaging, Firestore, Storage),
  pushes, the news feed, ZIL and payout history. The privacy policy PDF stays
  on its Firebase Storage URL.
- **Consequences:** a lighter app with no tracking. The Android `INTERNET`
  permission had been coming from Firebase plugins — it is now declared
  explicitly (release builds had no network without it).

## iOS and Android only
- **Context:** macOS and web targets were never shipped or tested.
- **Decision:** removed.
- **Consequences:** re-add with `flutter create --platforms=macos,web .` if needed.

## iPad stays supported
- **Context:** the published iOS app supports iPad, and App Store Connect
  rejects updates that support fewer devices than the version already live.
- **Decision:** keep `UIDeviceFamily` 1, 2.
- **Consequences:** App Store Connect needs iPad screenshots.

## English and Russian only
- **Context:** Chinese strings were missing for all new screens.
- **Decision:** remove Chinese; English is the fallback for every other language.
