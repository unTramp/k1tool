import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/model/promo.dart';
import 'package:wallet/remote_config/remote_config_cubit.dart';
import 'package:wallet/style/theme.dart';

/// Portfolio promo banner, below the balance card so it doesn't push the HUD
/// off the first screen. Content, dates, language and platforms
/// are set in the remote config (`promo` in config.json).
class PromoBanner extends StatelessWidget {
  const PromoBanner({super.key});

  /// Disabled in tests: there's no network or image file cache there.
  static bool loadNetworkImages = true;

  @override
  Widget build(BuildContext context) {
    // State subscription: the banner rebuilds on a new config and on dismissal.
    context.watch<RemoteConfigCubit>();
    final lang = Localizations.localeOf(context).languageCode;
    final promo = context.read<RemoteConfigCubit>().promoFor(lang);

    return AnimatedSize(
      duration: AppMotion.standard,
      alignment: Alignment.topCenter,
      child: promo == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.l),
              child: _PromoCard(promo: promo),
            ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.promo});

  final LocalizedPromo promo;

  void _open() =>
      launchUrl(Uri.parse(promo.url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final image = promo.imageUrl;

    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(AppRadii.card),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.l, AppSpacing.m, AppSpacing.xs, AppSpacing.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (image != null && PromoBanner.loadNetworkImages) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.button),
                  child: CachedNetworkImage(
                    imageUrl: image,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    // 48 pt image: decoded at screen size, not source size.
                    memCacheWidth: 144,
                    memCacheHeight: 144,
                    fadeInDuration: AppMotion.standard,
                    fadeOutDuration: AppMotion.standard,
                    placeholder: (_, __) =>
                        Container(width: 48, height: 48, color: palette.surface2),
                    // Image failed to load — an empty placeholder of the same
                    // size, so the text doesn't shift.
                    errorWidget: (_, __, ___) =>
                        Container(width: 48, height: 48, color: palette.surface2),
                  ),
                ),
                const SizedBox(width: AppSpacing.m),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      promo.label ?? context.loc.promo_default_label,
                      style:
                          AppText.micro.copyWith(color: palette.textTertiary),
                    ),
                    const SizedBox(height: 2),
                    Text(promo.title,
                        style: AppText.bodyStrong
                            .copyWith(color: palette.textPrimary)),
                    if (promo.text != null) ...[
                      const SizedBox(height: 2),
                      Text(promo.text!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption
                              .copyWith(color: palette.textSecondary)),
                    ],
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      '${promo.cta ?? context.loc.promo_default_cta} ›',
                      style: AppText.label.copyWith(
                          color: palette.accentText,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (promo.dismissible)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded,
                      size: 18, color: palette.textTertiary),
                  onPressed: () =>
                      context.read<RemoteConfigCubit>().dismissPromo(promo.id),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
