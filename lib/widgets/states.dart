// Screen states: loading, empty, error.
// Presentational components: display only; inputs are ready-made
// strings and numbers, no mining logic.

import 'package:flutter/material.dart';
import 'package:wallet/style/theme.dart';

/// Skeleton with a soft shimmer.
class ShimmerBox extends StatefulWidget {
  const ShimmerBox({super.key, this.height = 16, this.width, this.radius = 8});

  final double height;
  final double? width;
  final double radius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return FadeTransition(
      opacity: Tween(begin: 0.55, end: 1.0).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: palette.surface2,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Empty state: a calm title and explanation.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Inside a section rather than full-screen.
  final bool compact;

  /// Action in progress: an indicator replaces the button.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final content = Padding(
      padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.xxxl, vertical: compact ? AppSpacing.xxxl : 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 28 : 36, color: palette.textTertiary),
          const SizedBox(height: AppSpacing.l),
          Text(title,
              textAlign: TextAlign.center,
              style: AppText.section.copyWith(color: palette.textPrimary)),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(message!,
                textAlign: TextAlign.center,
                style: AppText.label.copyWith(color: palette.textSecondary)),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: AppSpacing.xl),
            _ActionButton(label: actionLabel!, onPressed: onAction, busy: busy),
          ],
        ],
      ),
    );
    return compact ? content : Center(child: content);
  }
}

/// Failed refresh while data is already shown.
class InlineError extends StatelessWidget {
  const InlineError({
    super.key,
    required this.message,
    this.detail,
    this.actionLabel,
    this.onAction,
    this.busy = false,
  });

  final String message;
  final String? detail;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.l, AppSpacing.m, AppSpacing.s, AppSpacing.m),
      decoration: BoxDecoration(
        color: palette.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 18, color: palette.warning),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message,
                    style: AppText.label.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w500)),
                if (detail != null)
                  Text(detail!,
                      style: AppText.caption
                          .copyWith(color: palette.textSecondary)),
              ],
            ),
          ),
          if (actionLabel != null)
            _ActionButton(label: actionLabel!, onPressed: onAction, busy: busy),
        ],
      ),
    );
  }
}

/// An action button that turns into an indicator of the same size while
/// working — nothing jumps.
class _ActionButton extends StatelessWidget {
  const _ActionButton(
      {required this.label, required this.onPressed, required this.busy});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return TextButton(
      onPressed: busy ? null : onPressed,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: busy ? 0 : 1, child: Text(label)),
          if (busy)
            SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: palette.textSecondary),
            ),
        ],
      ),
    );
  }
}

/// Thin loading bar under the screen title: data is already shown,
/// fresh data is loading. For `AppBar.bottom`.
class RefreshBar extends StatelessWidget implements PreferredSizeWidget {
  const RefreshBar({super.key, required this.active});

  final bool active;

  @override
  Size get preferredSize => const Size.fromHeight(2);

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return AnimatedOpacity(
      opacity: active ? 1 : 0,
      duration: AppMotion.standard,
      child: SizedBox(
        height: 2,
        // No animation at rest: an inactive bar doesn't tick frames.
        child: active
            ? LinearProgressIndicator(
                minHeight: 2,
                color: palette.accent,
                backgroundColor: Colors.transparent,
              )
            : null,
      ),
    );
  }
}

/// Smooth appearance and disappearance of a block in a list (banners, badges):
/// adjacent content shifts with an animation rather than a jump.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: AppMotion.standard,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: visible ? child : const SizedBox(width: double.infinity),
    );
  }
}
