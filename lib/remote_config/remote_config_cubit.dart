import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/data/app_config_repository.dart';
import 'package:wallet/model/app_config.dart';
import 'package:wallet/model/promo.dart';

class RemoteConfigState extends Equatable {
  const RemoteConfigState({
    this.status = UpdateStatus.ok,
    this.config = AppConfig.empty,
    this.dismissedBuild = 0,
    this.dismissedPromoIds = const {},
  });

  final UpdateStatus status;
  final AppConfig config;

  /// Up to which `latest_build` the user dismissed the update banner.
  final int dismissedBuild;

  /// Campaigns (`promo.id`) the user dismissed.
  final Set<String> dismissedPromoIds;

  /// Whether to show the «Доступна новая версия» banner.
  bool get showSoftBanner =>
      status == UpdateStatus.softUpdate && dismissedBuild < config.latestBuild;

  RemoteConfigState copyWith({
    int? dismissedBuild,
    Set<String>? dismissedPromoIds,
  }) =>
      RemoteConfigState(
        status: status,
        config: config,
        dismissedBuild: dismissedBuild ?? this.dismissedBuild,
        dismissedPromoIds: dismissedPromoIds ?? this.dismissedPromoIds,
      );

  // Configs are compared by reference: each load is a new state.
  @override
  List<Object?> get props => [status, config, dismissedBuild, dismissedPromoIds];
}

class RemoteConfigCubit extends Cubit<RemoteConfigState> {
  RemoteConfigCubit({
    required AppConfigRepository repository,
    required SharedPreferences preferences,
    required this.currentBuild,
  })  : _repository = repository,
        _preferences = preferences,
        super(_initial(repository, preferences, currentBuild));

  static const _dismissedBuildKey = 'dismissedUpdateBuild';
  static const _dismissedPromosKey = 'dismissedPromoIds';

  final AppConfigRepository _repository;
  final SharedPreferences _preferences;

  /// This build's number (the part after `+` in pubspec.yaml).
  final int currentBuild;

  /// `ios` or `android`, for filtering promos by platform.
  String get platform => _repository.platform;

  /// Before loading, use the cache: a forced update applies right at launch.
  static RemoteConfigState _initial(
      AppConfigRepository repository, SharedPreferences prefs, int build) {
    final config = repository.cached();
    return RemoteConfigState(
      status: config.decide(build),
      config: config,
      dismissedBuild: prefs.getInt(_dismissedBuildKey) ?? 0,
      dismissedPromoIds:
          (prefs.getStringList(_dismissedPromosKey) ?? const []).toSet(),
    );
  }

  /// Load the config at launch and when the app returns from the background.
  Future<void>? _checking;

  /// Load a fresh config. A repeated call during loading awaits the same load.
  Future<void> check() =>
      _checking ??= _check().whenComplete(() => _checking = null);

  Future<void> _check() async {
    final config = await _repository.fetch();
    emit(RemoteConfigState(
      status: config.decide(currentBuild),
      config: config,
      dismissedBuild: state.dismissedBuild,
      dismissedPromoIds: state.dismissedPromoIds,
    ));
  }

  /// Promo to show in [lang] now, or `null`.
  LocalizedPromo? promoFor(String lang) => state.config.promo?.forUser(
        platform: platform,
        lang: lang,
        now: DateTime.now(),
        dismissedIds: state.dismissedPromoIds,
      );

  /// Dismiss the banner until the next version is released.
  void dismissSoftUpdate() {
    final build = state.config.latestBuild;
    _preferences.setInt(_dismissedBuildKey, build);
    emit(state.copyWith(dismissedBuild: build));
  }

  /// Dismiss promo campaign [id]; a new campaign (different id) shows again.
  void dismissPromo(String id) {
    final ids = {...state.dismissedPromoIds, id};
    _preferences.setStringList(_dismissedPromosKey, ids.toList());
    emit(state.copyWith(dismissedPromoIds: ids));
  }
}
