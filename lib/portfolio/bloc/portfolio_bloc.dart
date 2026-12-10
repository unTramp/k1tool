import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/data/mining_repository.dart';
import 'package:wallet/data/portfolio_cache.dart';
import 'package:wallet/demo/demo_portfolio.dart';

enum PortfolioStatus { signedOut, loading, loaded, empty, error }

sealed class PortfolioEvent {
  const PortfolioEvent();
}

/// Sign in with a wallet address.
class PortfolioLoginRequested extends PortfolioEvent {
  const PortfolioLoginRequested(this.walletId);

  final String walletId;
}

/// Refresh the current wallet's data (pull-to-refresh, returning to the app).
/// [full]: query all pools, not just the wallet's pools (see [PortfolioBloc]).
class PortfolioRefreshRequested extends PortfolioEvent {
  const PortfolioRefreshRequested({this.full = false});

  final bool full;
}

class PortfolioLogoutRequested extends PortfolioEvent {
  const PortfolioLogoutRequested();
}

/// The app came back to the foreground: refresh if the data isn't fresh.
class PortfolioResumed extends PortfolioEvent {
  const PortfolioResumed();
}

/// Foreground auto-refresh tick (see [PortfolioBloc.setForeground]).
class PortfolioAutoRefreshTicked extends PortfolioEvent {
  const PortfolioAutoRefreshTicked();
}

class PortfolioState extends Equatable {
  const PortfolioState({
    required this.status,
    this.walletId,
    this.portfolio,
    this.refreshing = false,
  });

  final PortfolioStatus status;
  final String? walletId;

  /// Last successfully loaded data; stays on screen during a refresh.
  final Portfolio? portfolio;

  /// Loading on top of the displayed data (progress bar under the header).
  final bool refreshing;

  PortfolioState copyWith({bool? refreshing}) => PortfolioState(
        status: status,
        walletId: walletId,
        portfolio: portfolio,
        refreshing: refreshing ?? this.refreshing,
      );

  @override
  List<Object?> get props => [status, walletId, portfolio, refreshing];
}

class PortfolioBloc extends Bloc<PortfolioEvent, PortfolioState> {
  PortfolioBloc({
    required MiningRepository repository,
    required SharedPreferences preferences,
    PortfolioCache? cache,
    DateTime Function()? clock,
  })  : _repository = repository,
        _preferences = preferences,
        _cache = cache,
        _now = clock ?? DateTime.now,
        super(_initialState(preferences)) {
    on<PortfolioLoginRequested>(_onLogin);
    on<PortfolioRefreshRequested>(_onRefresh);
    on<PortfolioResumed>(_onResumed);
    on<PortfolioLogoutRequested>(_onLogout);
    on<PortfolioAutoRefreshTicked>(_onAutoRefreshTicked);
  }

  static const _walletKey = 'id';
  static const _fullScanKey = 'lastFullScan';

  /// How often to query all pools to notice a new coin in the wallet.
  /// Between full scans only pools that already hold coins are queried:
  /// k1pool has no "all coins of a wallet" request, and there are ~35 pools.
  static const fullScanInterval = Duration(hours: 1);

  /// Returning to the app more often than this doesn't reload data.
  static const resumeThreshold = Duration(seconds: 60);

  /// How often to refresh data while the app is open: mining monitors
  /// poll APIs every 30–60 s, and k1pool data doesn't change faster.
  static const autoRefreshInterval = Duration(seconds: 60);

  final MiningRepository _repository;
  final SharedPreferences _preferences;

  Timer? _autoRefresh;
  final PortfolioCache? _cache;

  /// Clock; controllable in tests.
  final DateTime Function() _now;

  /// Changes on sign-in and sign-out: responses from old loads are dropped.
  int _generation = 0;

  /// Generation currently being loaded (-1 means nothing is loading).
  int _busyGeneration = -1;
  bool get _busy => _busyGeneration == _generation;

  DateTime? _lastAttempt;

  DateTime? get _lastFullScan {
    final ms = _preferences.getInt(_fullScanKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Pools to refresh: `null` means all. All on request (pull-to-refresh,
  /// Retry), when there are no coins yet, and at least every [fullScanInterval].
  Set<String>? _scopeFor(Portfolio? previous, {required bool full}) {
    final last = _lastFullScan;
    if (full ||
        previous == null ||
        previous.coins.isEmpty ||
        last == null ||
        DateTime.now().difference(last) >= fullScanInterval) {
      return null;
    }
    return {for (final coin in previous.coins) coin.poolId};
  }

  static PortfolioState _initialState(SharedPreferences preferences) {
    final walletId = preferences.getString(_walletKey);
    return walletId == null || walletId.isEmpty
        ? const PortfolioState(status: PortfolioStatus.signedOut)
        : PortfolioState(status: PortfolioStatus.loading, walletId: walletId);
  }

  /// App in the foreground: quietly refresh data every
  /// [autoRefreshInterval]; in the background the timer is stopped. Called by
  /// the screen on lifecycle events, synchronously so the timer can't outlive it.
  void setForeground(bool foreground) {
    _autoRefresh?.cancel();
    _autoRefresh = foreground && !isClosed
        ? Timer.periodic(autoRefreshInterval,
            (_) => add(const PortfolioAutoRefreshTicked()))
        : null;
  }

  @override
  Future<void> close() {
    _autoRefresh?.cancel();
    return super.close();
  }

  Future<void> _onAutoRefreshTicked(
      PortfolioAutoRefreshTicked event, Emitter<PortfolioState> emit) async {
    if (state.status == PortfolioStatus.signedOut ||
        state.status == PortfolioStatus.loading) {
      return;
    }
    // The user just refreshed manually; don't duplicate the request.
    final last = _lastAttempt;
    if (last != null &&
        _now().difference(last) <
            autoRefreshInterval - const Duration(seconds: 5)) {
      return;
    }
    await _onRefresh(const PortfolioRefreshRequested(), emit);
  }

  /// Refresh and wait for completion, for pull-to-refresh. If a refresh is
  /// already running, waits for it.
  Future<void> refresh({bool full = false}) async {
    add(PortfolioRefreshRequested(full: full));
    await stream
        .firstWhere((s) => !s.refreshing && s.status != PortfolioStatus.loading)
        .timeout(const Duration(seconds: 40), onTimeout: () => state);
  }

  Future<void> _onLogin(
      PortfolioLoginRequested event, Emitter<PortfolioState> emit) async {
    final walletId = event.walletId.trim();
    if (walletId.isEmpty) return;
    final generation = ++_generation;
    _busyGeneration = generation;
    emit(PortfolioState(status: PortfolioStatus.loading, walletId: walletId));
    try {
      await _load(walletId, emit,
          previous: null, generation: generation, onlyPools: null);
      if (generation == _generation &&
          state.status == PortfolioStatus.loaded) {
        await _preferences.setString(_walletKey, walletId);
      }
    } finally {
      if (_busyGeneration == generation) _busyGeneration = -1;
    }
  }

  Future<void> _onRefresh(
      PortfolioRefreshRequested event, Emitter<PortfolioState> emit) async {
    final walletId = state.walletId;
    if (walletId == null || _busy) return;
    final generation = _generation;
    _busyGeneration = generation;
    _lastAttempt = _now();
    try {
      final cached = state.portfolio == null && !isDemoWallet(walletId)
          ? await _cache?.read(walletId)
          : null;
      if (generation != _generation) return;
      emit(cached != null
          ? PortfolioState(
              status: PortfolioStatus.loaded,
              walletId: walletId,
              portfolio: cached,
              refreshing: true)
          : state.copyWith(refreshing: true));
      final previous = state.portfolio;
      await _load(walletId, emit,
          previous: previous,
          generation: generation,
          onlyPools: _scopeFor(previous, full: event.full));
    } finally {
      if (_busyGeneration == generation) _busyGeneration = -1;
    }
  }

  Future<void> _onResumed(
      PortfolioResumed event, Emitter<PortfolioState> emit) async {
    final last = _lastAttempt;
    if (last != null && _now().difference(last) < resumeThreshold) {
      return;
    }
    await _onRefresh(const PortfolioRefreshRequested(), emit);
  }

  Future<void> _onLogout(
      PortfolioLogoutRequested event, Emitter<PortfolioState> emit) async {
    _generation++;
    _lastAttempt = null;
    await _preferences.remove(_walletKey);
    await _preferences.remove(_fullScanKey);
    await _cache?.clear();
    emit(const PortfolioState(status: PortfolioStatus.signedOut));
  }

  Future<void> _load(String walletId, Emitter<PortfolioState> emit,
      {required Portfolio? previous,
      required int generation,
      required Set<String>? onlyPools}) async {
    PortfolioState result;
    try {
      // Coins whose request failed keep their previous data.
      final portfolio = (await _repository.loadPortfolio(walletId,
              onlyPools: onlyPools))
          .withStaleFrom(previous);
      if (onlyPools == null &&
          generation == _generation &&
          !portfolio.mostlyFailed) {
        await _preferences.setInt(
            _fullScanKey, DateTime.now().millisecondsSinceEpoch);
      }
      if (portfolio.coins.isEmpty && portfolio.mostlyFailed) {
        // Pools didn't respond: this is an outage, not "no activity".
        result = PortfolioState(
            status: PortfolioStatus.error,
            walletId: walletId,
            portfolio: previous);
      } else {
        result = PortfolioState(
          status: portfolio.coins.isEmpty
              ? PortfolioStatus.empty
              : PortfolioStatus.loaded,
          walletId: walletId,
          portfolio: portfolio,
        );
        if (portfolio.coins.isNotEmpty &&
            generation == _generation &&
            !isDemoWallet(walletId)) {
          unawaited(_cache?.write(portfolio));
        }
      }
    } catch (e, stack) {
      ErrorReporter.report(e, stack, area: 'portfolio');
      result = PortfolioState(
        status: PortfolioStatus.error,
        walletId: walletId,
        portfolio: previous,
      );
    }
    // While loading, the user signed out or switched to another wallet.
    if (generation == _generation) emit(result);
  }
}
