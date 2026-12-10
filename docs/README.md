# K1TOOL documentation

K1TOOL is a mobile monitor for miners of the [k1pool](https://ru.k1pool.com)
mining pool: balances, earnings, workers and pool statistics for every coin a
wallet mines. iOS and Android, built with Flutter.

| Document | Read it if you… |
|---|---|
| [Product](product.md) | want to know what each screen shows and how it behaves |
| [Architecture](architecture.md) | are going to change code |
| [Data & formulas](data-and-formulas.md) | need to know where a number comes from |
| [Design system](design-system.md) | build or change UI |
| [Decisions](decisions.md) | wonder *why* something is the way it is |
| [Testing](testing.md) | change anything and want to know it still works |
| [Release](release.md) | ship a build to the App Store or Google Play |
| [Roadmap](roadmap.md) | want to know what is planned next |

## Start here

1. `flutter pub get && flutter run` — then tap **Try demo mode** on the sign-in
   screen; no wallet needed.
2. Skim [Architecture](architecture.md): folders map one-to-one to screens, and
   all formulas live in `lib/model/`.
3. Before a pull request: `flutter analyze && flutter test`. If you touched
   anything numeric, also run `python3 tool/audit_api.py`.
