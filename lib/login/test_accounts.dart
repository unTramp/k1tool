import 'package:flutter/material.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/style/theme.dart';

// Test wallets for development: shown only in debug builds.

/// Wallet prefilled in the login field by default (debug builds only).
///
/// Empty in the public repository: put a k1pool wallet address here locally
/// to skip typing it on every debug run.
const String defaultWalletId = '';

/// Wallets for quick sign-in on the login screen (debug builds only).
/// Add your own addresses locally; the list is empty in the public repository.
const List<String> testWalletIds = [];

/// List of test wallets: tapping fills the address into the input field.
class TestAccountsView extends StatelessWidget {
  const TestAccountsView({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = Theme.of(context).colorScheme.primary;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4, left: 4),
              child: Text(
                context.loc.test_accounts.toUpperCase(),
                style: textTheme.labelSmall?.copyWith(
                  color: palette.textSecondary,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final id in testWalletIds)
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => controller.text = id,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(
                    children: [
                      Icon(
                        value.text.trim() == id
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 18,
                        color: value.text.trim() == id ? accent : palette.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          id,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontFeatures: tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
