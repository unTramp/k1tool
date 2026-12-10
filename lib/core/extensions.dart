import 'package:flutter/material.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';

extension LocalizationExtension on BuildContext {
  AppLocalizations get loc {
    final localizations = AppLocalizations.of(this);
    if (localizations == null) {
      throw Exception('localizations not found');
    }
    return localizations;
  }

  /// «5 мин назад», «только что».
  String ago(DateTime time) {
    final ago = timeAgo(time);
    return switch (ago.unit) {
      AgoUnit.justNow => loc.ago_just_now,
      AgoUnit.minutes => loc.ago_minutes(ago.count),
      AgoUnit.hours => loc.ago_hours(ago.count),
      AgoUnit.days => loc.ago_days(ago.count),
    };
  }
}
