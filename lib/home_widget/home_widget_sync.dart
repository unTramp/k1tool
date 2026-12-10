import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:home_widget/home_widget.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/home_widget/home_widget_snapshot.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';

/// Where the snapshot for the home screen widget is written.
abstract class HomeWidgetWriter {
  Future<void> write(String json);
}

/// Writes via the `home_widget` package: App Group on iOS, SharedPreferences on
/// Android, then asks the system to redraw the widget.
class PlatformHomeWidgetWriter implements HomeWidgetWriter {
  /// Group shared with the WidgetKit extension (Runner.entitlements and
  /// K1ToolWidget.entitlements).
  static const appGroupId = 'group.com.untramp.f1anker.k1';

  /// Widget `kind` in Swift.
  static const iOSName = 'K1ToolWidget';

  /// Provider class in the app package `com.k1tool`.
  static const androidName = 'K1ToolWidgetProvider';

  bool _groupSet = false;

  @override
  Future<void> write(String json) async {
    if (!_groupSet) {
      await HomeWidget.setAppGroupId(appGroupId);
      _groupSet = true;
    }
    await HomeWidget.saveWidgetData<String>(HomeWidgetSnapshot.storageKey, json);
    await HomeWidget.updateWidget(iOSName: iOSName, androidName: androidName);
  }
}

/// Passes a portfolio snapshot to the widget on every change of data, currency
/// or language. Lives in `MaterialApp.builder`, where strings are available.
class HomeWidgetSync extends StatefulWidget {
  const HomeWidgetSync({super.key, required this.child});

  final Widget child;

  /// Replaced in tests.
  static HomeWidgetWriter writer = PlatformHomeWidgetWriter();

  @override
  State<HomeWidgetSync> createState() => _HomeWidgetSyncState();
}

class _HomeWidgetSyncState extends State<HomeWidgetSync> {
  /// Last written snapshot: identical ones aren't written again.
  String? _last;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Device language changed: the widget labels change too.
    _sync();
  }

  void _sync() {
    final portfolioState = context.read<PortfolioBloc>().state;
    final settings = context.read<SettingsCubit>().state;
    final loc = context.loc;
    final portfolio = portfolioState.portfolio;
    final Map<String, Object?> snapshot;
    if (portfolioState.status == PortfolioStatus.signedOut) {
      snapshot = HomeWidgetSnapshot.signedOut(loc: loc);
    } else if (portfolio != null && portfolio.coins.isNotEmpty) {
      snapshot = HomeWidgetSnapshot.fromPortfolio(
        portfolio,
        currency: settings.currency,
        loc: loc,
        demo: isDemoWallet(portfolioState.walletId),
      );
    } else {
      // Loading or error with no data: the widget keeps the previous snapshot.
      return;
    }
    final json = jsonEncode(snapshot);
    if (json == _last) return;
    _last = json;
    _write(json);
  }

  Future<void> _write(String json) async {
    try {
      await HomeWidgetSync.writer.write(json);
    } on MissingPluginException {
      // Tests and platforms without widgets.
    } catch (e, stack) {
      ErrorReporter.report(e, stack, area: 'widget');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PortfolioBloc, PortfolioState>(
          listenWhen: (previous, current) =>
              previous.status != current.status ||
              previous.portfolio != current.portfolio,
          listener: (_, __) => _sync(),
        ),
        BlocListener<SettingsCubit, SettingsState>(
          listener: (_, __) => _sync(),
        ),
      ],
      child: widget.child,
    );
  }
}
