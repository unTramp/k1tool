import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/login/test_accounts.dart';
import 'package:wallet/core/links.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // The test wallet is prefilled only in debug builds.
  final _walletController =
      TextEditingController(text: kDebugMode ? defaultWalletId : null);

  @override
  void dispose() {
    _walletController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context
        .read<PortfolioBloc>()
        .add(PortfolioLoginRequested(_walletController.text));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocConsumer<PortfolioBloc, PortfolioState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == PortfolioStatus.loaded,
      listener: (context, state) => context.go('/'),
      builder: (context, state) {
        final loading = state.status == PortfolioStatus.loading;
        final error = switch (state.status) {
          PortfolioStatus.empty => context.loc.no_activity,
          PortfolioStatus.error => context.loc.load_error,
          _ => null,
        };

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
              children: [
                const Center(child: AppIconMark(size: 64)),
                const SizedBox(height: 20),
                SizedBox(
                  height: 32,
                  child: Image.asset(
                    isDark
                        ? 'assets/logo/k1tool-dark.png'
                        : 'assets/logo/k1tool-light.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  context.loc.login_title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(color: palette.textSecondary),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _walletController,
                  enabled: !loading,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.go,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: context.loc.enter_wallet,
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: _walletController.clear,
                    ),
                    errorText: error,
                    errorMaxLines: 3,
                  ),
                ),
                if (kDebugMode) TestAccountsView(controller: _walletController),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: loading ? null : _submit,
                  child: loading
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(context.loc.submit),
                ),
                const SizedBox(height: AppSpacing.m),
                // Demo mode: explore the app without your own workers.
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: palette.textPrimary,
                    side: BorderSide(color: palette.hairline),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.button)),
                    textStyle: AppText.body.copyWith(fontWeight: FontWeight.w500),
                  ),
                  icon: Icon(Icons.play_circle_outline_rounded,
                      size: 20, color: palette.textSecondary),
                  label: Text(context.loc.try_demo),
                  onPressed: loading
                      ? null
                      : () {
                          FocusScope.of(context).unfocus();
                          context
                              .read<PortfolioBloc>()
                              .add(const PortfolioLoginRequested(demoWalletId));
                        },
                ),
                const SizedBox(height: AppSpacing.s),
                Text(
                  context.loc.demo_login_hint,
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                ),
                const SizedBox(height: 24),
                Text.rich(
                  textAlign: TextAlign.center,
                  TextSpan(
                    text: '${context.loc.privacy_message_first} ',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: palette.textSecondary),
                    children: [
                      TextSpan(
                        text: context.loc.terms_conditions_privacy,
                        style: const TextStyle(
                            decoration: TextDecoration.underline),
                        recognizer: TapGestureRecognizer()
                          ..onTap = AppLinks.showLegalDocument,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text.rich(
                  textAlign: TextAlign.center,
                  TextSpan(
                    text: context.loc.dont_have_account,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: palette.textSecondary),
                    children: [
                      TextSpan(
                        text: context.loc.sign_up_now,
                        style: TextStyle(
                          color: palette.accentText,
                          fontWeight: FontWeight.w600,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = AppLinks.registerAnAccount,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
