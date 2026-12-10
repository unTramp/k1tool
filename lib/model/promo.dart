// Promo banner from the remote config (`promo` in config.json).
// All "whether and what to show" logic is here; the widget gets ready strings.

/// A banner ready to display: strings are already in the right language.
class LocalizedPromo {
  const LocalizedPromo({
    required this.id,
    required this.title,
    required this.text,
    required this.cta,
    required this.label,
    required this.url,
    required this.imageUrl,
    required this.dismissible,
  });

  final String id;
  final String title;
  final String? text;

  /// Button text; `null` means use the built-in one («Подробнее», Learn more).
  final String? cta;

  /// Ad disclosure label, e.g. «Реклама · erid: 2Vtzq…»;
  /// `null` means the built-in label without erid.
  final String? label;
  final String url;
  final String? imageUrl;
  final bool dismissible;
}

class Promo {
  const Promo({
    required this.id,
    required this.enabled,
    required this.platforms,
    required this.languages,
    required this.startsAt,
    required this.endsAt,
    required this.title,
    required this.text,
    required this.cta,
    required this.label,
    required this.erid,
    required this.url,
    required this.imageUrl,
    required this.dismissible,
  });

  final String id;
  final bool enabled;

  /// Empty means all platforms.
  final Set<String> platforms;

  /// Empty means all languages.
  final Set<String> languages;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final Map<String, String> title;
  final Map<String, String> text;
  final Map<String, String> cta;
  final Map<String, String> label;
  final String erid;
  final String url;
  final String imageUrl;
  final bool dismissible;

  static Map<String, String> _texts(dynamic raw) => {
        if (raw is Map)
          for (final entry in raw.entries)
            if (entry.value is String && (entry.value as String).trim().isNotEmpty)
              entry.key as String: (entry.value as String).trim(),
      };

  static Set<String> _list(dynamic raw) => {
        if (raw is List)
          for (final item in raw)
            if (item is String) item.toLowerCase(),
      };

  static DateTime? _date(dynamic raw) =>
      raw is String ? DateTime.tryParse(raw) : null;

  /// `null` if this isn't an object or has no `id`.
  static Promo? fromJson(dynamic json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    return Promo(
      id: id,
      enabled: json['enabled'] == true,
      platforms: _list(json['platforms']),
      languages: _list(json['languages']),
      startsAt: _date(json['starts_at']),
      endsAt: _date(json['ends_at']),
      title: _texts(json['title']),
      text: _texts(json['text']),
      cta: _texts(json['cta']),
      label: _texts(json['label']),
      erid: (json['erid'] as String? ?? '').trim(),
      url: json['url'] as String? ?? '',
      imageUrl: json['image_url'] as String? ?? '',
      dismissible: json['dismissible'] != false,
    );
  }

  /// The banner for this user, or `null` if it shouldn't be shown:
  /// disabled, wrong platform or language, outside dates, dismissed, no title,
  /// non-https link.
  LocalizedPromo? forUser({
    required String platform,
    required String lang,
    required DateTime now,
    required Set<String> dismissedIds,
  }) {
    if (!enabled || dismissedIds.contains(id)) return null;
    if (platforms.isNotEmpty && !platforms.contains(platform)) return null;
    if (languages.isNotEmpty && !languages.contains(lang)) return null;
    if (startsAt != null && now.isBefore(startsAt!)) return null;
    if (endsAt != null && now.isAfter(endsAt!)) return null;
    if (!url.startsWith('https://')) return null;

    String? pick(Map<String, String> texts) => texts[lang] ?? texts['en'];
    final heading = pick(title);
    if (heading == null) return null;

    final baseLabel = pick(label);
    return LocalizedPromo(
      id: id,
      title: heading,
      text: pick(text),
      cta: pick(cta),
      label: erid.isEmpty
          ? baseLabel
          : '${baseLabel ?? _defaultLabel(lang)} · erid: $erid',
      url: url,
      imageUrl: imageUrl.startsWith('https://') ? imageUrl : null,
      dismissible: dismissible,
    );
  }

  // With an erid the label is built here so the disclosure stays on one line.
  static String _defaultLabel(String lang) => lang == 'ru' ? 'Реклама' : 'Ad';
}
