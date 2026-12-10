// Surfaces and section headers.
// Presentational components: display only; input is ready-made
// strings and numbers, no mining logic.

import 'package:flutter/material.dart';
import 'package:wallet/style/theme.dart';

/// Graphite surface, one of the few "boxes" on screen.
class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = AppRadii.card,
    this.highlight = false,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  /// Color instead of `surface`, e.g. an "inset" card inside a sheet.
  final Color? color;

  /// Main screen card: slightly lighter than regular surfaces
  /// (white in the light theme). No gradients or accent edge: it
  /// stands out by digit size and its place on screen.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (highlight ? palette.hero : palette.surface),
        borderRadius: BorderRadius.circular(radius),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Surface with rows separated by hairlines.
class SurfaceList extends StatelessWidget {
  const SurfaceList(
      {super.key,
      required this.children,
      this.dividerIndent = 16,
      this.color});

  final List<Widget> children;
  final double dividerIndent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      color: color,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: dividerIndent, height: 0.5),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Same as [SurfaceList], but rows are built lazily as you scroll,
/// for long lists (workers) inside a `CustomScrollView`.
class SurfaceSliverList extends StatelessWidget {
  const SurfaceSliverList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.dividerIndent = 16,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    const corner = Radius.circular(AppRadii.card);
    final color = AppPalette.of(context).surface;
    return SliverList.builder(
      itemCount: itemCount,
      itemBuilder: (context, i) => Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.vertical(
            top: i == 0 ? corner : Radius.zero,
            bottom: i == itemCount - 1 ? corner : Radius.zero,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (i > 0) Divider(indent: dividerIndent, height: 0.5),
            itemBuilder(context, i),
          ],
        ),
      ),
    );
  }
}

/// Section header in normal case; a secondary label on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, AppSpacing.xxl, 4, AppSpacing.m),
      // The right label takes at most 60%, the rest goes to the title; if tight,
      // both parts are truncated with an ellipsis instead of overflowing
      // («Updated at 28.09 12:00» at 320 pt).
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.section.copyWith(color: palette.textPrimary)),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.l),
              ConstrainedBox(
                constraints:
                    BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
                child: DefaultTextStyle.merge(
                  style: AppText.caption.copyWith(color: palette.textTertiary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: trailing!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
