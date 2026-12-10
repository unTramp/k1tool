/// Base URL of the k1pool public API.
const String basePoolUrl = 'https://ru.k1pool.com/api';

/// Remote update config: public repository unTramp/k1tool-config,
/// served via GitHub Pages, so the cache is reset on every commit.
/// (raw.githubusercontent.com caches the file longer and can't be purged.)
/// To test a local config (e.g. a promo banner), the URL can be
/// overridden: `--dart-define=K1_CONFIG_URL=http://localhost:8765/config.json`.
/// Without the flag, production is used.
const String appConfigUrl = String.fromEnvironment(
  'K1_CONFIG_URL',
  defaultValue: 'https://untramp.github.io/k1tool-config/config.json',
);

