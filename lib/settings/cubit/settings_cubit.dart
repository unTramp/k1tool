import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.currency = 'usd',
    this.themeMode = ThemeMode.dark,
    this.settingsVisited = false,
  });

  final String currency;
  final ThemeMode themeMode;

  /// Whether the «Настройки» (Settings) tab was opened since the section
  /// «О разработчике» (About the developer) appeared. Until then it shows a dot.
  final bool settingsVisited;

  SettingsState copyWith(
          {String? currency, ThemeMode? themeMode, bool? settingsVisited}) =>
      SettingsState(
        currency: currency ?? this.currency,
        themeMode: themeMode ?? this.themeMode,
        settingsVisited: settingsVisited ?? this.settingsVisited,
      );

  @override
  List<Object?> get props => [currency, themeMode, settingsVisited];
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._preferences)
      : super(SettingsState(
          currency: _preferences.getString(_currencyKey) ?? 'usd',
          themeMode: ThemeMode.values.firstWhere(
            (mode) => mode.name == _preferences.getString(_themeKey),
            orElse: () => ThemeMode.dark,
          ),
          settingsVisited: _preferences.getBool(_settingsVisitedKey) ?? false,
        ));

  static const _currencyKey = 'currency';
  static const _themeKey = 'themeModeName';
  static const _settingsVisitedKey = 'settingsVisitedAboutDeveloper';

  final SharedPreferences _preferences;

  void setCurrency(String currency) {
    _preferences.setString(_currencyKey, currency);
    emit(state.copyWith(currency: currency));
  }

  /// The «Настройки» (Settings) tab was opened: the dot goes away for good.
  void markSettingsVisited() {
    if (state.settingsVisited) return;
    _preferences.setBool(_settingsVisitedKey, true);
    emit(state.copyWith(settingsVisited: true));
  }

  void setThemeMode(ThemeMode mode) {
    _preferences.setString(_themeKey, mode.name);
    emit(state.copyWith(themeMode: mode));
  }
}
