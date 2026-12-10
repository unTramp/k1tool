import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/data/mining_repository.dart';

enum PoolStatus { idle, loading, loaded, error }

class PoolState extends Equatable {
  const PoolState({
    this.poolId,
    this.status = PoolStatus.idle,
    this.stats,
    this.refreshing = false,
  });

  final String? poolId;
  final PoolStatus status;

  /// Data for the selected pool; stays on screen during a refresh.
  final PoolStats? stats;

  /// Loading on top of shown data or the error screen.
  final bool refreshing;

  @override
  List<Object?> get props => [poolId, status, stats, refreshing];
}

class PoolCubit extends Cubit<PoolState> {
  PoolCubit(this._repository) : super(const PoolState());

  /// How often to refresh the selected pool while the app is open.
  static const autoRefreshInterval = Duration(seconds: 60);

  final MiningRepository _repository;
  final _cache = <String, PoolStats>{};

  Timer? _autoRefresh;

  /// App in foreground — refresh the selected pool every [autoRefreshInterval];
  /// in background the timer is stopped. Synchronous, like PortfolioBloc.
  void setForeground(bool foreground) {
    _autoRefresh?.cancel();
    _autoRefresh = foreground && !isClosed
        ? Timer.periodic(autoRefreshInterval, (_) {
            // Only on top of shown data: the first load and
            // the full-screen error are handled by select and «Повторить» (Retry).
            if (!isClosed && state.stats != null) refresh();
          })
        : null;
  }

  @override
  Future<void> close() {
    _autoRefresh?.cancel();
    return super.close();
  }

  /// In-flight requests per pool: a repeated refresh awaits the one already started.
  final _inFlight = <String, Future<void>>{};

  /// Keeps the selection within the portfolio's coins: if no pool is selected yet
  /// or the selected coin is gone, selects the first one.
  void syncWithCoins(List<String> poolIds) {
    if (poolIds.isEmpty) return;
    final current = state.poolId;
    if (current == null || !poolIds.contains(current)) {
      select(poolIds.first);
    }
  }

  /// Select a pool: from cache immediately, then refresh from the network.
  Future<void> select(String poolId) async {
    final cached = _cache[poolId];
    emit(PoolState(
      poolId: poolId,
      status: cached == null ? PoolStatus.loading : PoolStatus.loaded,
      stats: cached,
    ));
    await refresh();
  }

  Future<void> refresh() {
    final poolId = state.poolId;
    if (poolId == null) return Future.value();
    return _inFlight[poolId] ??=
        _load(poolId).whenComplete(() {
      // No `=>`: remove would return this same future, and whenComplete would wait on itself.
      _inFlight.remove(poolId);
    });
  }

  Future<void> _load(String poolId) async {
    emit(PoolState(
      poolId: poolId,
      status: state.status,
      stats: state.stats,
      refreshing: true,
    ));
    try {
      final stats = await _repository.loadPool(poolId);
      _cache[poolId] = stats;
      // The user may have selected another pool while the request was in flight.
      if (state.poolId == poolId) {
        emit(PoolState(poolId: poolId, status: PoolStatus.loaded, stats: stats));
      }
    } catch (e, stack) {
      ErrorReporter.report(e, stack, area: 'pool', tags: {'pool': poolId});
      if (state.poolId == poolId) {
        emit(PoolState(
            poolId: poolId, status: PoolStatus.error, stats: state.stats));
      }
    }
  }
}
