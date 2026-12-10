import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/model/app_config.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/remote_config/remote_config_cubit.dart';
import 'package:wallet/widgets/widgets.dart';

/// On top of all screens: during a mandatory update or maintenance
/// the app is covered by a full-screen blocker. Re-checks the config when
/// the app returns from the background.
class UpdateGate extends StatefulWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  var _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await context.read<RemoteConfigCubit>().check();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<RemoteConfigCubit>().check();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RemoteConfigCubit>().state;
    final lang = Localizations.localeOf(context).languageCode;
    return switch (state.status) {
      UpdateStatus.forceUpdate => _BlockingScreen(
          icon: Icons.system_update_rounded,
          title: context.loc.update_required_title,
          message: AppConfig.localized(state.config.updateMessage, lang) ??
              context.loc.update_required_text,
          actionLabel: context.loc.update_button,
          onAction: state.config.storeUrl.startsWith('http')
              ? () => openStore(state.config.storeUrl)
              : null,
        ),
      UpdateStatus.maintenance => _BlockingScreen(
          icon: Icons.construction_rounded,
          title: context.loc.maintenance_title,
          message: AppConfig.localized(state.config.maintenanceMessage, lang) ??
              context.loc.maintenance_text,
          actionLabel: context.loc.retry,
          onAction: _retry,
          busy: _retrying,
        ),
      _ => widget.child,
    };
  }
}

Future<void> openStore(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class _BlockingScreen extends StatelessWidget {
  const _BlockingScreen({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.busy = false,
  });

  final bool busy;
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // The system Back button doesn't leave the screen — only updating does.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxxl),
            child: Column(
              children: [
                const Spacer(),
                const AppIconMark(size: 56),
                const SizedBox(height: AppSpacing.l),
                SizedBox(
                  height: 24,
                  child: Image.asset(
                    isDark
                        ? 'assets/logo/k1tool-dark.png'
                        : 'assets/logo/k1tool-light.png',
                  ),
                ),
                const SizedBox(height: AppSpacing.xxxl + AppSpacing.l),
                Icon(icon, size: 40, color: palette.accent),
                const SizedBox(height: AppSpacing.xl),
                Text(title,
                    textAlign: TextAlign.center,
                    style: AppText.screenTitle.copyWith(color: palette.textPrimary)),
                const SizedBox(height: AppSpacing.m),
                Text(message,
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: palette.textSecondary)),
                const Spacer(),
                FilledButton(
                  onPressed: busy ? null : onAction,
                  child: busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(actionLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «Доступна новая версия» banner at the top of Portfolio, dismissible.
class SoftUpdateBanner extends StatelessWidget {
  const SoftUpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RemoteConfigCubit>().state;
    final palette = AppPalette.of(context);
    return Reveal(
      visible: state.showSoftBanner,
      child: Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.l),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.l, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
        decoration: BoxDecoration(
          color: palette.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Row(
          children: [
            Icon(Icons.system_update_rounded, size: 18, color: palette.accent),
            const SizedBox(width: AppSpacing.m),
            Expanded(
              child: Text(context.loc.update_available,
                  style: AppText.label.copyWith(
                      color: palette.textPrimary, fontWeight: FontWeight.w500)),
            ),
            if (state.config.storeUrl.startsWith('http'))
              TextButton(
                onPressed: () => openStore(state.config.storeUrl),
                child: Text(context.loc.update_button),
              ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 18, color: palette.textTertiary),
              onPressed: context.read<RemoteConfigCubit>().dismissSoftUpdate,
            ),
          ],
        ),
      ),
    ),
    );
  }
}
