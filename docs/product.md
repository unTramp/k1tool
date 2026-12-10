# Product

K1TOOL answers a miner's everyday questions in a few seconds:
*how much have I got, how much did I earn, are all my rigs working, how is the
pool doing.* It is read-only: it never moves funds and needs no account — only
a public wallet address.

Navigation: bottom tabs **Portfolio · Workers · Pool · Settings**. Coin
details open inside the Portfolio or Workers tab, so the tabs stay visible.
Each tab keeps its scroll position; tapping the active tab returns to its root.

Workers tab («Аппараты»): a summary card (online of total, an online/offline
bar, hashrate per coin — never summed across algorithms) and every device of
the wallet, problems first: offline (with the last share time), then degraded
(hashrate below 70% of its 24 h average), then healthy. A red badge on the tab
icon counts offline devices. Tapping a device opens its coin on the Workers
segment. Data comes from the portfolio load; there are no extra requests.

## Sign in

- The user enters a k1pool wallet address (starts with `Kr…`). The app scans
  every pool for activity; if nothing is found, it says so under the field.
- **Try demo mode** opens a sample wallet (see [Demo mode](#demo-mode)).
- Links: terms & privacy policy (PDF), sign up on k1pool.
- Debug builds additionally show a list of test wallets and prefill one of
  them. Release builds never do.
- The address is remembered; the next launch opens straight to Portfolio.

## Portfolio

**Status line** (under the title) answers "is everything working?" in one
quiet grey line: «● 11 of 12 online · updated 40 s ago». Only the dot is
coloured — green (all online), orange (some offline), red (all offline), grey
(*No devices*). Data older than 15 minutes turns the freshness part orange:
*data out of date · 3 h ago*. VoiceOver reads the line as one phrase. Hashrate
per coin is not repeated here: it lives on the Devices tab and the coin screen.

**Offline alert** — a row above the balance card, only while a device is
offline: «rig-07 offline for 23 min» (from the worker's last share), or
«3 devices offline». It is the only coloured block on top; tapping it opens
the Devices tab. The tab icon carries the offline count too, so the app bar
has no separate workers badge.

**Balance card**

| Element | Meaning |
|---|---|
| Total balance | Sum of *pending* balances of all coins, in the chosen currency. Cents are dimmed only from 1 000 up |
| Last 24 hours | Actual rewards over the last 24 h (green when positive), with the change vs yesterday («▲ 3.2% vs yesterday») |
| 30 days | Actual rewards over the last 30 days |
| Income · 30 d | Sparkline of daily earnings, labelled; ends with **yesterday** (today is incomplete) |

**Small wallet** — when the 24 h income shows as «< $0.01» or the balance is
less than 30 days of income, an *Upcoming payouts* block appears under the card:
up to three coins closest to the pool's payout threshold, «0.97 of 1 · in ≈ 4 d».
If the 7-day average income is visible in the chosen currency, the card's
headline also becomes *Daily income · 7-day average* («≈ $0.27») with a monthly
estimate and the balance in a secondary line.

**Promo** — an optional card **below** the balance card (image, title, text,
link, close button, «Ad / Реклама» label), switched on remotely for a period,
language or platform; closing hides that campaign for good. The one-line soft
update banner stays above the balance card.

**Live data** — while the app is in the foreground, Portfolio and the selected
pool refresh every 60 s; in the background the timer stops. Finishing a
pull-to-refresh gives a light haptic tap.

**Coins** — one row per coin with activity, sorted by value:
ticker, 24 h price change, coin name and online workers, value in currency and
amount in coins. *SOLO* pools are shown as separate coins. Tapping a row opens
coin details.

## Coin details

Header: coin logo and name. Summary: coin price with 24 h change, balance in
coins and currency, a small daily-earnings sparkline.

Metrics grid: **Pending**, **Est. per day** (the pool's estimate),
**Immature**, **Total paid** — each in coins and ≈ currency.

**Next payout** — a progress bar *pending of threshold* and when the threshold
is reached at the current rate: *in ≈ 5 h*, *in ≈ 3 d*, *in over a year*,
*With the next payout* (already reached), *No earnings in 24 h*. Hidden when the
pool reports no threshold. *View in explorer*
opens the wallet in the coin's block explorer when the pool provides one.

Three tabs:

- **Earnings** — actual rewards for 1 h, 12 h, 24 h, today, yesterday, 7 days,
  30 days; a bar chart of the last 30 days (tap a bar for the amount).
- **Workers** (label shows *online / total*) — current, average and 24 h
  hashrate, hashrate history, and every worker with its hashrate, 24 h
  hashrate and time since the last share. Offline workers are listed first,
  with a muted red dot and *Offline*.
- **Rewards** — recent block rewards: time, block height, luck, amount;
  *Show more* adds 10 rows at a time.

## Pool

A selector with the wallet's coins, then for the selected pool:
pool hashrate, miners online, fee, payout scheme, time since the last found
block, total blocks found; a 5-day pool hashrate chart; **pool luck** over the
last 50…2000 blocks (shown as effort, green when the pool was luckier than
expected); **network** hashrate, difficulty, block height, block time; recent
blocks with their status (confirmed / immature / orphan) — tapping one opens
the block explorer.

## Settings

- **Account** — wallet address (shortened; tap to see it in full, copy button).
  In demo mode: *Demo wallet*.
- **Preferences** — **Currency** (USD by default; 140+ currencies with search)
  and **Theme** (dark by default, light, system). Both open a bottom sheet.
- **Support** — community (Telegram, Russian or international by app
  language), **Rate the app** (opens the App Store / Google Play page),
  documents (privacy policy).
- **About the developer** — a short note from the developer and an
  **Instagram** row (gradient Instagram glyph, `@dorofeev.music` with a blue
  verified badge; the account is verified). Opens the Instagram app if
  installed, otherwise the browser. Text and handle are built in
  (`about_developer_text`, `AppLinks.instagramHandle`), not in the remote
  config. On narrow screens the handle is shortened with "…".
- **Log out** / **Exit demo mode**.
- Footer: one quiet line, *App version: 2.0.0 (201)*, from the build.

The **Settings** tab shows an accent dot until the user opens the tab once
(`settingsVisitedAboutDeveloper` in SharedPreferences), to point at the new
section. It does not come back after that, also not on new versions.

## Rating prompt

Sometimes, after the wallet has loaded without errors, the system *Enjoying
K1TOOL?* star dialog appears over Portfolio (iOS `SKStoreReviewController`,
Android in-app review). Never on the first launch, never in demo mode, not
more than once per app version and with a long pause between requests; the
OS may still decide not to show it. There is no custom pre-question and no
reward. It is switched on and tuned remotely (`review` in the remote config,
see [Release](release.md#rating-prompt)); without that block it never shows.

## Demo mode

For people who found the app before they started mining, and for App Review.
A sample wallet with five coins (KAS, ETC, ETHW, ERG, OCTA), rigs (one of them
offline), 30 days of earnings and recent rewards. Prices and exchange rates are
live when online; the Pool tab shows real pool data. A **DEMO** badge marks the
Portfolio screen. Numbers stay the same during a day so screenshots are
reproducible.

## Home-screen widget

Since 2.1.0, free. iOS 17+ (Home Screen:
small, medium; Lock Screen: inline, rectangular, circular; StandBy) and Android
(4×2 by default, resizable down to 2×2 — narrower than about 4 columns it shows
the small layout; a live preview in the widget picker on Android 12+).

- **Small:** total balance, *Last 24 hours* (green / red like the balance card,
  with an ↗ / ↘ arrow), workers `online/total` with a status symbol (✓ all
  online, ⚠ some offline, ⛔ none), update time. **Medium** adds *30 days* with
  the same sparkline as the balance card and the top three coins by value.
- **Lock Screen:** inline `$1.29 · 7/7`; rectangular — balance, 24 h, workers;
  circular — a ring of workers online.
- **Look:** both follow the device's light / dark theme, not the app theme.
  iOS also follows the Tinted / Clear Home Screen modes — there the system
  recolours everything, so status is carried by the symbols, not colour.
  Android uses the system corner radius on Android 12+. The update time turns
  yellow with a clock badge when data is older than 3 hours.
- Values, labels, currency and language are exactly the app's: the app
  writes them after every refresh. The widget never loads data itself, so it is
  as fresh as the last refresh in the app (the time is shown).
- Signed out: *Sign in to K1TOOL to see your balance*. Demo mode: the demo
  wallet with a DEMO badge. Tapping the widget opens the app.

## States

| State | Behaviour |
|---|---|
| First load | Skeletons shaped like the final layout |
| Refresh (pull down, or returning to the app) | Old data stays on screen until new data arrives |
| Refresh failed, data shown | A small banner *Couldn't refresh data · Last updated HH:MM · Retry* |
| Nothing loaded | *Unable to load mining statistics* with Retry |
| Wallet without activity | *No activity for this address* with *Change account* |
| No workers / no rewards | Calm empty state inside the tab |
| New version in the store | Dismissible banner *A new version is available · Update* on Portfolio |
| Build too old | Full-screen *Update required* with an *Update* button to the store; the app can't be used until updated |
| Maintenance switched on | Full-screen *Under maintenance* with *Retry* |

Update and maintenance are controlled remotely, see
[Release → Forcing an update](release.md#forcing-an-update--maintenance).

## Languages, currencies, themes

- English and Russian; every other device language falls back to English.
- Amounts in coins keep up to 6 decimals for small values; money uses the
  currency symbol and two decimals, `< $0.01` for tiny non-zero amounts.
- Dark theme is the default (and the splash screen is dark to match).

## Intentionally not in the app

Push notifications, a news feed, payout history, the ZIL PoW window and secret
code verification were removed together with the k1pool features that stopped
working. See [Decisions](decisions.md).
