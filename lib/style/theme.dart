import 'package:flutter/material.dart';

/// Spacing scale. No other values are used in layouts.
class AppSpacing {
  AppSpacing._();

  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;

  /// Horizontal screen padding.
  static const screen = 20.0;
}

/// UI animation duration: no "springs" or long transitions.
class AppMotion {
  AppMotion._();

  static const standard = Duration(milliseconds: 200);
}

class AppRadii {
  AppRadii._();

  static const large = 18.0;
  static const card = 16.0;
  static const button = 12.0;
  static const badge = 6.0;
}

/// Theme colors. Graphite and near-black background; K1 teal accent, sparingly.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surface2,
    required this.elevated,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentText,
    required this.positive,
    required this.negative,
    required this.warning,
    required this.raised,
    required this.hero,
    required this.track,
    required this.shadow,
    required this.chartLine,
  });

  final Color background;
  final Color surface;
  final Color surface2;
  final Color elevated;
  final Color hairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;

  /// Accent for text and links: darker than the brand in the light theme so
  /// it reads on a light background (WCAG AA 4.5:1).
  final Color accentText;
  final Color positive;
  final Color negative;
  final Color warning;

  /// Surface "above" cards: top of the main card and sheet, the switcher
  /// thumb. Lighter than surface in the dark theme, white in the light one.
  final Color raised;

  /// Main screen card and the workers sheet: half a tone lighter than surface,
  /// darker than [raised]. White in the light theme.
  final Color hero;

  /// Switcher track under [raised].
  final Color track;

  /// Shadow for raised elements; invisible and unnecessary in the dark theme.
  final Color shadow;

  /// Chart lines, bars and fills, progress bars. Brand #14B8A9
  /// on white gives 2.5:1, while graphics need at least 3:1 (WCAG 1.4.11),
  /// so the light theme uses a darker tone. Dark theme matches [accent].
  final Color chartLine;

  static const dark = AppPalette(
    background: Color(0xFF0A0D12),
    surface: Color(0xFF17191D),
    surface2: Color(0xFF1D2025),
    elevated: Color(0xFF24282E),
    hairline: Color(0x12FFFFFF),
    textPrimary: Color(0xFFF4F5F7),
    textSecondary: Color(0xFF979DA8),
    textTertiary: Color(0xFF818791),
    accent: Color(0xFF2DD4C5),
    accentText: Color(0xFF2DD4C5),
    positive: Color(0xFF2ECC71),
    negative: Color(0xFFFF5A5F),
    warning: Color(0xFFF3B64C),
    raised: Color(0xFF24282E),
    hero: Color(0xFF1E2126),
    track: Color(0xFF17191D),
    shadow: Color(0x00000000),
    chartLine: Color(0xFF2DD4C5),
  );

  static const light = AppPalette(
    background: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF0F1F3),
    elevated: Color(0xFFE8EAED),
    hairline: Color(0x14000000),
    textPrimary: Color(0xFF0E1116),
    textSecondary: Color(0xFF4A5059),
    textTertiary: Color(0xFF686E78),
    accent: Color(0xFF14B8A9),
    accentText: Color(0xFF0E7D73),
    positive: Color(0xFF1A7F37),
    negative: Color(0xFFD42A30),
    warning: Color(0xFF9A6700),
    raised: Color(0xFFFFFFFF),
    hero: Color(0xFFFFFFFF),
    track: Color(0xFFE8EAED),
    shadow: Color(0x14000000),
    chartLine: Color(0xFF0F9488),
  );

  Color change(double value) =>
      value > 0 ? positive : (value < 0 ? negative : textSecondary);

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>()!;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      elevated: l(elevated, other.elevated),
      hairline: l(hairline, other.hairline),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      accent: l(accent, other.accent),
      accentText: l(accentText, other.accentText),
      positive: l(positive, other.positive),
      negative: l(negative, other.negative),
      warning: l(warning, other.warning),
      raised: l(raised, other.raised),
      hero: l(hero, other.hero),
      track: l(track, other.track),
      shadow: l(shadow, other.shadow),
      chartLine: l(chartLine, other.chartLine),
    );
  }
}

/// Tabular figures, so value columns don't "jump".
const tabularFigures = [FontFeature.tabularFigures()];

/// Type scale. Color is set at the use site.
class AppText {
  AppText._();

  static const screenTitle =
      TextStyle(fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: -0.3);
  static const hero = TextStyle(
    fontSize: 44,
    fontWeight: FontWeight.w600,
    letterSpacing: -1.2,
    height: 1.05,
    fontFeatures: tabularFigures,
  );
  /// Price in the coin screen header.
  static const display = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.6,
    fontFeatures: tabularFigures,
  );
  static const primary = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.6,
    fontFeatures: tabularFigures,
  );
  static const metric = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.3,
    fontFeatures: tabularFigures,
  );
  /// Title in the screen header (coin name next to the logo).
  static const title =
      TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.2);
  static const section =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.2);
  static const body = TextStyle(fontSize: 15, fontWeight: FontWeight.w400);
  static const bodyStrong = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    fontFeatures: tabularFigures,
  );
  static const label = TextStyle(fontSize: 14, fontWeight: FontWeight.w400);
  /// Dense table cells (rewards).
  static const table = TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    fontFeatures: tabularFigures,
  );
  static const caption = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    fontFeatures: tabularFigures,
  );

  /// Smallest labels: nav tabs, badges, the «Реклама» label.
  static const micro = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    fontFeatures: tabularFigures,
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ThemeData get light => _build(Brightness.light, AppPalette.light);

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      // Dark text on teal in both themes: white doesn't read on it.
      onPrimary: brightness == Brightness.dark ? p.background : p.textPrimary,
      secondary: p.accent,
      onSecondary: p.background,
      error: p.negative,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      outline: p.hairline,
      outlineVariant: p.hairline,
      surfaceContainerHighest: p.surface2,
      inverseSurface: p.textPrimary,
      onInverseSurface: p.background,
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.surface2,
    );
    final textTheme = base.textTheme.apply(
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    );
    // AppText styles set no font family and inherit the system one from the
    // theme; otherwise the font is lost wherever a style is replaced entirely.
    final systemFont = textTheme.bodyMedium!;
    TextStyle font(TextStyle style) => systemFont.merge(style);

    return base.copyWith(
      textTheme: textTheme,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: font(AppText.screenTitle).copyWith(color: p.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.hairline, space: 1, thickness: 0.5),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.textTertiary,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadii.large)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.elevated,
        contentTextStyle: font(AppText.label).copyWith(color: p.textPrimary),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        labelStyle: AppText.label.copyWith(color: p.textSecondary),
        hintStyle: AppText.label.copyWith(color: p.textTertiary),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textTertiary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: p.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: p.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.button),
          borderSide: BorderSide(color: p.accent),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: p.accent,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: p.elevated,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.button)),
          textStyle: font(AppText.bodyStrong),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accentText,
          textStyle: font(AppText.label).copyWith(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
