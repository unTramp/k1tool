import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/core/links.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/review/review_service.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/settings/currency_names.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';

/// "KrTestWa11…XXXXX": start and end of the address.
String _shortAddress(String address) => address.length <= 18
    ? address
    : '${address.substring(0, 10)}…${address.substring(address.length - 5)}';

/// Opens the store page from the «Оценить приложение» (Rate the app) item;
/// replaced in tests.
ReviewRequester rateAppRequester = const PlatformReviewRequester();

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  String _themeLabel(BuildContext context, ThemeMode mode) => switch (mode) {
        ThemeMode.dark => context.loc.theme_dark,
        ThemeMode.light => context.loc.theme_light,
        ThemeMode.system => context.loc.theme_system,
      };

  /// The «Тема» (Theme) row icon mirrors the choice: sun, moon or "auto".
  IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.dark => CupertinoIcons.moon,
        ThemeMode.light => CupertinoIcons.sun_max,
        ThemeMode.system => CupertinoIcons.circle_lefthalf_fill,
      };

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final walletId = context.select((PortfolioBloc b) => b.state.walletId);
    final palette = AppPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(context.loc.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xxxl),
        children: [
          if (isDemoWallet(walletId)) ...[
            SectionHeader(title: context.loc.account),
            SurfaceList(
              children: [
                SettingsRow(
                  icon: Icons.play_circle_outline_rounded,
                  title: context.loc.demo_wallet,
                  subtitle: context.loc.demo_hint,
                  showChevron: false,
                ),
              ],
            ),
          ] else if (walletId != null) ...[
            SectionHeader(title: context.loc.account),
            SurfaceList(
              children: [
                SettingsRow(
                  icon: CupertinoIcons.person_crop_circle,
                  title: context.loc.wallet_address,
                  subtitle: _shortAddress(walletId),
                  showChevron: false,
                  trailing: IconButton(
                    visualDensity: VisualDensity.compact,
                    // The tooltip gives the icon button a VoiceOver label.
                    tooltip: context.loc.copy_address,
                    icon: Icon(CupertinoIcons.doc_on_doc,
                        size: 18, color: palette.textSecondary),
                    onPressed: () => _copyAddress(context, walletId),
                  ),
                  onTap: () => _showAddress(context, walletId),
                ),
              ],
            ),
          ],
          SectionHeader(title: context.loc.preferences),
          SurfaceList(
            dividerIndent: 48,
            children: [
              SettingsRow(
                icon: CupertinoIcons.money_dollar_circle,
                title: context.loc.currency,
                value: settings.currency.toUpperCase(),
                onTap: () => _pickCurrency(context),
              ),
              SettingsRow(
                icon: _themeIcon(settings.themeMode),
                title: context.loc.theme,
                value: _themeLabel(context, settings.themeMode),
                onTap: () => _pickTheme(context),
              ),
            ],
          ),
          SectionHeader(title: context.loc.support),
          SurfaceList(
            dividerIndent: 48,
            children: [
              SettingsRow(
                icon: CupertinoIcons.chat_bubble_2,
                title: context.loc.join_the_community,
                onTap: () => AppLinks.openTelegram(
                    Localizations.localeOf(context).languageCode),
              ),
              SettingsRow(
                icon: CupertinoIcons.star,
                title: context.loc.rate_app,
                onTap: () => _rateApp(context),
              ),
              SettingsRow(
                icon: CupertinoIcons.doc_text,
                title: context.loc.documents,
                onTap: AppLinks.showLegalDocument,
              ),
            ],
          ),
          SectionHeader(title: context.loc.about_developer),
          SurfaceList(
            dividerIndent: 48,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.l,
                    AppSpacing.m + 2, AppSpacing.l, AppSpacing.m + 2),
                child: Text(
                  context.loc.about_developer_text,
                  style: AppText.body
                      .copyWith(color: palette.textSecondary, height: 1.4),
                ),
              ),
              SettingsRow(
                leading: const InstagramGlyph(),
                title: 'Instagram',
                // Handle with a blue check mark: verified Instagram account.
                // The handle's width is capped by screen width: on iPhone SE
                // it's truncated with "…" instead of pushing the row off-edge.
                trailing: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width - 208),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text('@${AppLinks.instagramHandle}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body
                                .copyWith(color: palette.textSecondary)),
                      ),
                      const SizedBox(width: 4),
                      const VerifiedBadge(),
                    ],
                  ),
                ),
                onTap: AppLinks.openInstagram,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxxl),
          SurfaceList(
            children: [
              SettingsRow(
                icon: CupertinoIcons.square_arrow_left,
                title: isDemoWallet(walletId)
                    ? context.loc.exit_demo
                    : context.loc.logout,
                // Signing out is reversible (the address is re-entered), so
                // no alarming red, just a calm row.
                showChevron: false,
                onTap: () => _logout(context, demo: isDemoWallet(walletId)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxxl + AppSpacing.l),
          const _AboutFooter(),
        ],
      ),
    );
  }

  /// App page in the App Store / Google Play: people leave a rating and
  /// review there on their own, without our prompts.
  Future<void> _rateApp(BuildContext context) async {
    try {
      await rateAppRequester.openStoreListing();
    } catch (e, stack) {
      ErrorReporter.report(e, stack, area: 'review');
    }
  }

  /// Sign out after confirmation: the address will have to be re-entered.
  /// Demo mode closes right away; it can be re-entered with one tap.
  Future<void> _logout(BuildContext context, {required bool demo}) async {
    if (!demo && !await _confirmLogout(context)) return;
    if (!context.mounted) return;
    context.read<PortfolioBloc>().add(const PortfolioLogoutRequested());
    context.go('/login');
  }

  /// Confirmation dialog: a native Cupertino alert with a red button on
  /// iOS, a Material dialog on Android.
  Future<bool> _confirmLogout(BuildContext context) async {
    final palette = AppPalette.of(context);
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (dialogContext) {
        final cupertino = switch (Theme.of(dialogContext).platform) {
          TargetPlatform.iOS || TargetPlatform.macOS => true,
          _ => false,
        };
        Widget action(String label,
            {required bool result, bool destructive = false}) {
          void onPressed() => Navigator.of(dialogContext).pop(result);
          if (cupertino) {
            return CupertinoDialogAction(
              isDefaultAction: !destructive,
              isDestructiveAction: destructive,
              onPressed: onPressed,
              child: Text(label),
            );
          }
          return TextButton(
            style: destructive
                ? TextButton.styleFrom(foregroundColor: palette.negative)
                : null,
            onPressed: onPressed,
            child: Text(label),
          );
        }

        return AlertDialog.adaptive(
          title: Text(context.loc.logout_confirm_title),
          content: Text(context.loc.logout_confirm_message),
          actions: [
            action(context.loc.cancel, result: false),
            action(context.loc.logout, result: true, destructive: true),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  void _copyAddress(BuildContext context, String address) {
    Clipboard.setData(ClipboardData(text: address));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.loc.copied)));
  }

  void _showAddress(BuildContext context, String address) {
    final palette = AppPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl, 0, AppSpacing.xxl, AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.loc.wallet_address,
                  style: AppText.section.copyWith(color: palette.textPrimary)),
              const SizedBox(height: AppSpacing.m),
              SelectableText(address,
                  style: AppText.body.copyWith(
                      color: palette.textSecondary,
                      fontFeatures: tabularFigures)),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                icon: const Icon(CupertinoIcons.doc_on_doc, size: 18),
                label: Text(MaterialLocalizations.of(context).copyButtonLabel),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _copyAddress(context, address);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _pickTheme(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    _showChoiceSheet<ThemeMode>(
      context,
      // Same word as in the settings row.
      title: context.loc.theme,
      options: [
        for (final mode in [ThemeMode.dark, ThemeMode.light, ThemeMode.system])
          (mode, _themeLabel(context, mode), null),
      ],
      selected: cubit.state.themeMode,
      onSelected: cubit.setThemeMode,
    );
  }

  void _pickCurrency(BuildContext context) {
    final rates = context.read<PortfolioBloc>().state.portfolio?.rates;
    final cubit = context.read<SettingsCubit>();
    final all = {...popularCurrencies, ...?rates?.keys}.toList();

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _CurrencySheet(
        currencies: all,
        selected: cubit.state.currency,
        onSelected: (currency) {
          HapticFeedback.selectionClick();
          cubit.setCurrency(currency);
          Navigator.of(sheetContext).pop();
        },
      ),
    );
  }
}

/// Bottom sheet with a list of options and a check mark on the selected one.
void _showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T, String, String?)> options,
  required T selected,
  required ValueChanged<T> onSelected,
}) {
  final palette = AppPalette.of(context);
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.m),
              child: Text(title,
                  style: AppText.section.copyWith(color: palette.textPrimary)),
            ),
            SurfaceList(
              children: [
                for (final (value, label, symbol) in options)
                  SettingsRow(
                    title: label,
                    value: symbol,
                    showChevron: false,
                    trailing: value == selected
                        ? Icon(Icons.check_rounded,
                            size: 20, color: palette.accent)
                        : const SizedBox(width: 20),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onSelected(value);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _CurrencySheet extends StatefulWidget {
  const _CurrencySheet({
    required this.currencies,
    required this.selected,
    required this.onSelected,
  });

  final List<String> currencies;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  State<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<_CurrencySheet> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final query = _query.toLowerCase();
    // Search by both code and name: "руб" finds RUB.
    final filtered = widget.currencies
        .where((c) =>
            c.contains(query) ||
            (currencyName(c, language)?.toLowerCase().contains(query) ?? false))
        .toList();

    // sizeOf/viewInsetsOf: the sheet doesn't rebuild on every frame of the
    // keyboard animation, and the list doesn't slide under the keyboard.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen + 4, 0, AppSpacing.screen, AppSpacing.m),
              child: Text(context.loc.currency,
                  style: AppText.section.copyWith(color: palette.textPrimary)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.m),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(CupertinoIcons.search, size: 18),
                  hintText: context.loc.search,
                  isDense: true,
                  fillColor: palette.surface2,
                ),
                onChanged: (value) => setState(() => _query = value.trim()),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final currency = filtered[index];
                  final code = currency.toUpperCase();
                  final symbol = Money.symbol(currency);
                  return SettingsRow(
                    title: code,
                    subtitle: currencyName(currency, language),
                    // No symbol: don't repeat the code (AUD, CAD, CHF).
                    value: symbol == code ? null : symbol,
                    showChevron: false,
                    trailing: currency == widget.selected
                        ? Icon(Icons.check_rounded,
                            size: 20, color: palette.accent)
                        : const SizedBox(width: 20),
                    onTap: () => widget.onSelected(currency),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Settings footer: a single quiet row with the version, no logo,
/// so it doesn't compete for attention with the sections above.
class _AboutFooter extends StatelessWidget {
  const _AboutFooter();

  static final _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return FutureBuilder<PackageInfo>(
      future: _info,
      builder: (context, snapshot) {
        final info = snapshot.data;
        return Text(
          info == null
              ? ''
              : context.loc
                  .app_version('${info.version} (${info.buildNumber})'),
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(color: palette.textTertiary),
        );
      },
    );
  }
}
