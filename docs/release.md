# Release

Current version: **2.1.0 (202)** — `version: 2.1.0+202` in `pubspec.yaml`
(`name+buildNumber`). Bump the build number for every upload, the name for
user-visible releases.

`pubspec.yaml` is the single source: iOS `Info.plist` reads
`$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)`, Android reads
`flutter.versionName` / `flutter.versionCode`. The *Version* / *Build* fields on
Xcode's General tab (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`) don't
affect the build — keep them equal to `pubspec.yaml` to avoid confusion.

## Before every release

- [ ] `flutter analyze` — no issues; `flutter test` — green.
- [ ] `python3 tool/audit_api.py` — no mismatches.
- [ ] Try a real wallet and **demo mode** on a device (release build).
- [ ] Version bumped in `pubspec.yaml`.
- [ ] After the build is live: update `latest_build` (and, if needed, `min_build`)
      in [k1tool-config](https://github.com/unTramp/k1tool-config).
- [ ] Test wallets must not be visible: they are shown only when `kDebugMode`
      (`lib/login/test_accounts.dart`).

## iOS

```bash
flutter build ipa --release
```

- Bundle id `com.untramp.f1anker.k1`, team `B599Q8KG5V`, automatic signing.
- Minimum iOS 15. The app supports **iPhone and iPad** — App Store Connect
  requires iPad 13″ screenshots in addition to iPhone 6.9″.
- App Review notes: *“No account needed — tap **Try demo mode** on the first
  screen to see the app with sample data.”*
- Export compliance: the app only uses HTTPS. `ITSAppUsesNonExemptEncryption`
  is not set in `Info.plist`, so the question is asked on each upload.
- If Xcode builds from a wrong path, check
  `ios/Runner.xcworkspace/contents.xcworkspacedata` — it must reference only
  `Runner.xcodeproj` and `Pods/Pods.xcodeproj`.

## Android

```bash
flutter build appbundle --release
```

- Application id `com.k1tool`, minSdk 24 (Android 7.0), target SDK from Flutter.
- Signing reads `android/key.properties` (not in git): `storeFile`,
  `storePassword`, `keyAlias`, `keyPassword`.
- The `INTERNET` permission is declared in `android/app/src/main/AndroidManifest.xml`.
  Debug builds get it automatically, **release builds don't** — never remove it.
- Toolchain: Gradle 8.14.3, AGP 8.11.1, Kotlin 2.2.20, Java 17.

## Forcing an update / maintenance

The app reads a remote config on start and whenever it returns to the
foreground: `config.json` in the **public** repository
[unTramp/k1tool-config](https://github.com/unTramp/k1tool-config). Edit and
commit it — no app release needed. It is served by GitHub Pages
(`https://untramp.github.io/k1tool-config/config.json`); changes reach apps
within 1–2 minutes of the commit.

| To… | Set in `config.json` |
|---|---|
| Show a dismissible *New version available* banner | `ios/android.latest_build` = new build number |
| Block old builds with *Update required* | `ios/android.min_build` = oldest supported build |
| Show *Under maintenance* to everyone (e.g. the pool API is down) | `maintenance.enabled: true` (+ optional `message`) |
| Custom text | `update_message` / `maintenance.message` (`en`, `ru`; empty = built-in) |

Rules:
1. Raise `min_build` only **after** the new build is live in that store.
2. iOS and Android have separate numbers — releases rarely go live the same day.
3. The last good config is cached on the device, so a forced update also holds
   offline. With no config and no cache nothing is blocked (fail open).
4. Only builds **2.0.0 (200) and newer** contain this check.

## Promo banner

A promo card at the top of Portfolio (under the update banner), controlled by
`promo` in the same `config.json`:

```json
"promo": {
  "id": "ks5-sale-2026-10",
  "enabled": true,
  "platforms": ["ios", "android"],
  "languages": ["ru", "en"],
  "starts_at": "2026-10-01T00:00:00Z",
  "ends_at": "2026-10-31T23:59:59Z",
  "title": { "ru": "…", "en": "…" },
  "text": { "ru": "…", "en": "…" },
  "cta": { "ru": "Подробнее", "en": "Learn more" },
  "url": "https://…",
  "image_url": "https://…/square.png",
  "dismissible": true,
  "label": { "ru": "Реклама", "en": "Ad" },
  "erid": ""
}
```

- Required: `id`, `enabled`, `title`, `url` (https). Everything else is optional;
  no `platforms` / `languages` / dates = everyone, always.
- Text uses the device language, then `en`; with `languages` set, other
  languages don't see it.
- Closing is remembered **per `id`** — a new campaign needs a new `id`.
- `image_url`: square, https, ≥ 144×144 px; shown at 48×48 pt. If it fails to
  load, the card stays text-only.
- Ads in Russia must be marked «Реклама» with an **erid** token (Federal law on
  advertising): put the token into `erid`, it is appended to the label.
- Links open in the browser. Don't sell the app's own digital features this way
  (App Store 3.1.1) — physical goods and services are fine.

## Rating prompt

The system rating dialog after a clean wallet load (see
[Architecture](architecture.md#rating-prompt)), controlled by `review` in the
same `config.json`. **No block = off** (fail closed):

```json
"review": {
  "enabled": true,
  "min_build": 202,
  "rollout": 20,
  "min_successful_loads": 5,
  "min_days": 7,
  "cooldown_days": 120
}
```

| Field | Meaning | Default |
|---|---|---|
| `enabled` | must be `true` | off |
| `min_build` | builds below don't ask | `0` |
| `rollout` | % of devices, by a stable hash of a random install id; raising it only adds devices | `100` |
| `min_successful_loads` | clean wallet loads (≤ 1 per hour) before the first request | `5` |
| `min_days` | days since the first launch of a build with this feature | `7` |
| `cooldown_days` | days between requests | `120` |

- Always: not on the first launch, not in demo, at most once per app
  **version** (`2.1.0`), at most once per session. Users who already had a
  wallet saved before updating skip `min_days` and need one load.
- To stop it at once: `"enabled": false` (or delete the block).
- iOS shows the dialog at most 3 times a year and **never in TestFlight**; in
  Debug and on the simulator it always appears (without a working Submit).
  Android shows it only for installs from Google Play (internal testing
  track works) and has its own quota.
- Effect is seen only in the store consoles (ratings and reviews per version);
  the app has no analytics.

## Home-screen widget (before the first release with it)

- iOS: the extension `com.untramp.f1anker.k1.K1ToolWidget` and the App Group
  `group.com.untramp.f1anker.k1` must exist on team `B599Q8KG5V`. With
  automatic signing, open `ios/Runner.xcworkspace` once while signed in to that
  team and let Xcode register them (Runner and K1ToolWidget → Signing &
  Capabilities). Simulator builds don't need this.
- The extension's version comes from `pubspec.yaml` via
  `ios/K1ToolWidget/K1ToolWidget.xcconfig` (`Generated.xcconfig`) — App Store
  rejects an extension whose version differs from the app's.
- The extension's minimum is iOS 17 (the app's is 15) — App Store accepts
  that; on iOS 15–16 the widget simply isn't offered.
- *Embed Foundation Extensions* must stay before *Thin Binary* in Runner's build
  phases, otherwise Xcode reports `Cycle inside Runner`.
- App Store / Play screenshots: add one with the widget when it ships.

## Icon and splash

```bash
dart run flutter_launcher_icons         # from assets/icon/icon.png
dart run flutter_native_splash:create   # from assets/splash/splash-dark.png
```

The splash is always dark (`#0A0D12`) to match the default theme. Logos for
the sign-in screen: `assets/logo/k1tool-dark.png` (for dark theme) and
`k1tool-light.png`.

## Store listing

- *What's New* texts: [release-notes.md](release-notes.md).
- Marketing screenshots live in `docs/screenshots/` (also used by the README).
- Privacy policy: the PDF linked from the app
  (`AppLinks.showLegalDocument`, hosted on Firebase Storage).
- The app has no accounts, analytics or tracking. The wallet address is sent
  only to the k1pool API (it is part of the request URL); the address and
  settings are stored on the device only.

### Privacy labels

The app collects nothing: answer *Data Not Collected* in App Store Connect
(App Privacy) and "no data collected or shared" in Google Play (Data safety).

If error reporting is ever enabled (see `ErrorReporter`), declare
*Diagnostics → Crash Data / Other Diagnostic Data* (App Store: not linked, not
used for tracking; Play: *Crash logs* and *Diagnostics*, not shared) and
mention it in the privacy policy PDF.
