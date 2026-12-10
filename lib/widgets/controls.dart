// Interactive elements: tabs and settings rows.
// Presentational components: display only, input is ready-made
// strings and numbers, no mining logic.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wallet/style/theme.dart';

/// A calm segmented control for views of the same data: a track and a
/// sliding thumb without an accent fill.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  static const _height = 40.0;
  static const _inset = 3.0;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // Dark theme: the thumb is lighter than the track; light: white thumb on gray.
    final base = DefaultTextStyle.of(context).style.merge(AppText.label);

    return Container(
      height: _height,
      padding: const EdgeInsets.all(_inset),
      decoration: BoxDecoration(
        color: palette.track,
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: AppMotion.standard,
            curve: Curves.easeOutCubic,
            alignment: Alignment(
                labels.length < 2 ? 0 : -1 + 2 * index / (labels.length - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.raised,
                  borderRadius:
                      BorderRadius.circular(AppRadii.button - _inset),
                  boxShadow: [
                    BoxShadow(
                        color: palette.shadow,
                        blurRadius: 3,
                        offset: const Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: i == index
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              onChanged(i);
                            },
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: AnimatedDefaultTextStyle(
                              duration: AppMotion.standard,
                              style: base.copyWith(
                                fontWeight: i == index
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: i == index
                                    ? palette.textPrimary
                                    : palette.textSecondary,
                              ),
                              child: Text(labels[i], maxLines: 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Settings row: icon, title, value and chevron.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.value,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.showChevron = true,
  });

  final String title;
  final IconData? icon;

  /// Custom 20×20 glyph instead of [icon], e.g. a drawn social network logo.
  final Widget? leading;
  final String? value;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = destructive ? palette.negative : palette.textPrimary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.l, vertical: AppSpacing.m + 2),
        child: Row(
          children: [
            if (leading != null) ...[
              SizedBox.square(dimension: 20, child: leading),
              const SizedBox(width: AppSpacing.m),
            ] else if (icon != null) ...[
              Icon(icon,
                  size: 20, color: destructive ? color : palette.textSecondary),
              const SizedBox(width: AppSpacing.m),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body.copyWith(color: color)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption
                            .copyWith(color: palette.textSecondary)),
                  ],
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: AppSpacing.s),
              Text(value!,
                  style: AppText.body.copyWith(color: palette.textSecondary)),
            ],
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.s),
              trailing!,
            ],
            if (onTap != null && showChevron && !destructive) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: palette.textTertiary),
            ],
          ],
        ),
      ),
    );
  }
}
