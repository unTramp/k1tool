import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/config/app_router.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:wallet/core/startup_step.dart';
import 'package:wallet/home_widget/home_widget_sync.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/remote_config/remote_config_cubit.dart';
import 'package:wallet/remote_config/update_gate.dart';
import 'package:wallet/data/app_config_repository.dart';
import 'package:wallet/data/app_repository.dart';
import 'package:wallet/data/k1pool_repository.dart';
import 'package:wallet/data/portfolio_cache.dart';
import 'package:wallet/demo/demo_repository.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/review/review_prompt.dart';
import 'package:wallet/review/review_service.dart';

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  SharedPreferences sharedPreferences = await SharedPreferences.getInstance();

  // Screens work with a single repository; it picks k1pool or demo itself.
  final live = K1PoolRepository.instance;
  final repository = AppRepository(live: live, demo: DemoRepository(live));

  final portfolioBloc = PortfolioBloc(
    repository: repository,
    preferences: sharedPreferences,
    // Last portfolio stored on the device: data is visible right at launch.
    cache: FilePortfolioCache(),
  );
  // Remote config: forced update and maintenance. The cache applies
  // immediately, a fresh config loads in the background.
  // Until the first frame the Android window isn't drawn and has no focus: a
  // stuck or failed step would hold the splash and cause an ANR (startupStep).
  final packageInfo = await startupStep<PackageInfo?>(
    PackageInfo.fromPlatform,
    fallback: null,
    name: 'packageInfo',
  );
  final build = int.tryParse(packageInfo?.buildNumber ?? '');
  final remoteConfigCubit = RemoteConfigCubit(
    repository: AppConfigRepository(
      source: RemoteAppConfigSource(),
      preferences: sharedPreferences,
      platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
    ),
    preferences: sharedPreferences,
    // Unknown build: don't show the forced update by mistake.
    currentBuild: build ?? unknownBuild,
  )..check();

  final signedIn = portfolioBloc.state.status != PortfolioStatus.signedOut;

  // Rate-the-app prompt: launch and load counters.
  final reviewService = ReviewService(
    preferences: sharedPreferences,
    appVersion: packageInfo?.version ?? '',
    build: build ?? 0,
  );
  await startupStep<void>(
    () => reviewService.recordLaunch(
        walletSaved: signedIn && !isDemoWallet(portfolioBloc.state.walletId)),
    fallback: null,
    name: 'recordLaunch',
  );
  if (signedIn) {
    portfolioBloc.add(const PortfolioRefreshRequested());
  }

  await ErrorReporter.run(
    appRunner: () => runApp(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: portfolioBloc),
          BlocProvider.value(value: remoteConfigCubit),
          BlocProvider(create: (_) => SettingsCubit(sharedPreferences)),
          BlocProvider(create: (_) => PoolCubit(repository)),
        ],
        child: MyApp(
          router: createRouter(signedIn ? '/' : '/login'),
          reviewService: reviewService,
        ),
      ),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.router, this.reviewService});

  final GoRouter router;

  /// Rate-the-app prompt; `null` means don't ask (screen tests).
  final ReviewService? reviewService;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    FlutterNativeSplash.remove();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select((SettingsCubit c) => c.state.themeMode);
    return MaterialApp.router(
      themeMode: themeMode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // English comes first: it's also used for all other device languages.
      supportedLocales: const <Locale>[
        Locale('en', 'US'),
        Locale('ru', 'RU'),
      ],
      debugShowCheckedModeBanner: false,
      routerConfig: widget.router,
      builder: (context, child) {
        final app = HomeWidgetSync(child: UpdateGate(child: child!));
        final review = widget.reviewService;
        return review == null ? app : ReviewPrompt(service: review, child: app);
      },
    );
  }
}
