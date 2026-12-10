# Design system

**Formula:** near-black canvas + graphite surfaces + strong clean numbers +
restrained K1 turquoise + minimal borders + few containers + calm charts.
The app should feel like a serious mining companion, not a trading app or a
dashboard template.

All tokens live in [`lib/style/theme.dart`](../lib/style/theme.dart); read them
with `AppPalette.of(context)` and the static classes below.

## Colors — `AppPalette`

| Token | Dark | Light | Use for |
|---|---|---|---|
| `background` | `#0A0D12` | `#F4F5F7` | page canvas, tab bar |
| `surface` | `#17191D` | `#FFFFFF` | main surfaces (cards, lists) |
| `surface2` | `#1D2025` | `#F0F1F3` | skeletons, search field |
| `elevated` | `#24282E` | `#E8EAED` | selected pool chip, tooltips, snackbars |
| `hairline` | white 7 % | black 8 % | dividers, tab underline track |
| `textPrimary` | `#F4F5F7` | `#0E1116` | values, titles |
| `textSecondary` | `#979DA8` | `#4A5059` | labels, secondary values |
| `textTertiary` | `#818791` | `#686E78` | captions, inactive tabs |
| `accent` | `#2DD4C5` | `#14B8A9` | charts, icons, fills, buttons (dark text on it in both themes) — **sparingly** |
| `accentText` | `#2DD4C5` | `#0E7D73` | accent as **text**: links, text buttons, active tab |
| `positive` | `#2ECC71` | `#1A7F37` | growth, online, lucky |
| `negative` | `#FF5A5F` | `#D42A30` | decline, offline |
| `warning` | `#F3B64C` | `#9A6700` | refresh error banner, immature blocks |
| `raised` | `#24282E` | `#FFFFFF` | segmented thumb |
| `hero` | `#1E2126` | `#FFFFFF` | hero card and workers sheet — half a step above `surface` |
| `track` | `#17191D` | `#E8EAED` | segmented track |
| `shadow` | none | black 8 % | shadow of raised elements (light theme only) |

`palette.change(value)` returns positive / negative / secondary by sign.

Every text colour passes WCAG AA (4.5:1) on `background` and `surface` in both
themes. Widgets never check `Brightness` for colours — theme differences live in
the palette (the only exception is choosing the dark/light logo asset).

Log out is a calm row, not red: it is reversible (the address is entered again).

**Accent appears in five places only:** active tab, chart lines, progress bar,
primary button, links (plus selection checkmarks). Icons are neutral
(`textSecondary`). Green/red only for amounts that are visible — `< $0.01` stays
neutral. Percent changes are coloured text, not tinted pills.

## Spacing, radii, motion

| `AppSpacing` | 4 · 8 · 12 · 16 · 20 · 24 · 32; screen padding **20** |
|---|---|
| `AppRadii` | large 18 (hero) · card 16 · button 12 · badge 6 |
| `AppMotion` | standard **200 ms**, no bounce |

## Typography — `AppText`

System font (SF Pro on iOS, Roboto on Android). Numbers use tabular figures so
columns don't jump.

| Role | Size / weight | Example |
|---|---|---|
| `screenTitle` | 22 / 600 | “Portfolio” |
| `hero` | 44 / 600 | total balance |
| `display` | 34 / 500 | coin price in the coin header |
| `primary` | 30 / 500 | large values |
| `metric` | 20 / 500 | metric grid values, 24 h earnings |
| `title` | 17 / 600 | coin name in the coin header |
| `section` | 16 / 600 | “Coins”, “Pool luck” |
| `body` / `bodyStrong` | 15 / 400 · 600 | row labels / row values |
| `label` | 14 / 400 | metric labels |
| `table` | 13.5 / 400 | dense table cells (rewards) |
| `caption` | 12.5 / 400 | secondary lines, timestamps |
| `micro` | 11 / 500 | tab bar labels, change badges, ad label |

No literal `fontSize` outside `theme.dart` — add a role instead.

Sentence case everywhere; no ALL CAPS labels (the DEMO badge is the only
exception).

## Components — `lib/widgets/`

Import everything with `import 'package:wallet/widgets/widgets.dart';`.
Components are presentation-only: they take ready strings and numbers.

| File | Components | When to use |
|---|---|---|
| `surfaces.dart` | `AppSurface`, `SurfaceList`, `SurfaceSliverList`, `SectionHeader` | one graphite surface (`highlight: true` — the one hero card per screen: flat `hero` tone, no gradient or accent edge); a grouped list with hairlines (and its lazy sliver version for long lists such as workers); a section title with an optional right caption |
| `metrics.dart` | `MetricRow`, `MetricGrid` + `MetricTileData`, `MetricTile`, `ChangeBadge`, `StatusDot` | label/value rows; 2×N grid in one surface; percent change; online/offline dot; `MoneyText` — fraction in the secondary colour; `AnimatedMoney` — hero total counts to a new value (600 ms, not on first show or currency change) |
| `brand.dart` | `AppIconMark` | the app icon with iOS-like rounding — login, maintenance, settings footer; ties the home-screen icon to the app |
| `controls.dart` | `SegmentedTabs`, `SettingsRow` | calm segmented switcher for views of the same data (track + sliding neutral thumb, no accent fill, haptics); settings-style rows |
| `states.dart` | `ShimmerBox`, `EmptyState`, `InlineError`, `RefreshBar`, `Reveal` | skeletons; empty screens/sections; failed refresh with data kept (`busy` turns the action into a same-size spinner); 2 px progress line under the app bar while refreshing; animated show/hide of banners so content slides instead of jumping |
| `coin_avatar.dart` | `CoinAvatar` | coin logo with an initial-letter fallback |
| `charts.dart` | `Sparkline`, `DailyBarChart`, `HashrateChart`, `completedDays()` | see below |
| `app_shell.dart` | `AppShell` | bottom navigation (page background, hairline, accent only on active) |

## Charts

- Line 2 px in `accent`; no area fill, no glow.
- At most three faint horizontal grid lines; no axes on sparklines.
- Hashrate charts scale to their real range (not from zero), otherwise a
  steady pool looks like a flat line under the ceiling.
- Sparklines use completed days only; bar charts include today's partial bar.
- Charts are real data only — never decorative.

## Principles

1. **Fewer containers.** Spacing and typography first; a surface only where it
   groups related data.
2. **Numbers dominate.** Primary value bright and large, labels quiet.
3. **Accent is a signal**, not decoration.
4. **Calm states.** Offline is a muted red dot, not a red card; errors keep the
   last known data.
5. **No decoration.** No gradients, glows or tinted fills; hierarchy comes
   from size, weight and tone.
6. **Works at 320 pt.** Long values scale down (`FittedBox`) rather than push
   other content out; tests render every screen at 320, 375, 390 and 430 pt.

## Charts and brand details

- **Sparklines** are drawn from a 3-point moving average (`smoothed`) with a dot
  on the last value — daily income is spiky and the raw line looks like a
  cardiogram. Detailed charts and all numbers stay unsmoothed.
- **Launch screen:** the app icon centred on `#0A0D12` (iOS and Android; on
  Android 12+ the icon is inscribed in the system circle). No full-screen art:
  Android 12+ can't show it, and it would flash for a split second.
- Red from the icon is not used in the UI — red means price down / errors.
- **Farm state on Portfolio** is one grey status line with a coloured dot
  (`WorkersBadge.dotColor`) plus, only while something is offline, one alert
  row. The alert row opens the Devices tab (`/workers`): problems first, a row
  opens the coin on its Workers tab (`/workers/coin/:pool?tab=workers`). The
  app bar has no workers badge — the Devices tab icon carries the count.
