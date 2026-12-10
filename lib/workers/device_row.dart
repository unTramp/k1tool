import 'package:flutter/material.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';
import 'package:wallet/workers/devices.dart';

/// Device row on the «Аппараты» (Devices) tab: status color, name, coin and
/// note, with hashrate or «не в сети» (offline) on the right. For VoiceOver,
/// a single phrase including the status.
class DeviceRow extends StatelessWidget {
  const DeviceRow({super.key, required this.device, this.onTap});

  final Device device;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final worker = device.worker;
    final lastBeat = worker.lastBeat;
    final health = device.health;
    final hashrate = formatHashrate(worker.hashrate);

    final (Color dot, String detail, String status) = switch (health) {
      DeviceHealth.offline => (
          palette.negative,
          lastBeat != null
              ? context.loc.devices_last_share(context.ago(lastBeat))
              : context.loc.offline,
          lastBeat != null
              ? '${context.loc.offline}, '
                  '${context.loc.devices_last_share(context.ago(lastBeat))}'
              : context.loc.offline,
        ),
      DeviceHealth.degraded => (
          palette.warning,
          context.loc.devices_hashrate_drop(_signed(device.changePercent)),
          '${context.loc.devices_status_degraded}, $hashrate, '
              '${context.loc.devices_hashrate_drop(_signed(device.changePercent))}',
        ),
      DeviceHealth.healthy => (
          palette.positive,
          lastBeat != null ? context.ago(lastBeat) : '',
          '${context.loc.devices_status_online}, $hashrate',
        ),
    };
    final offline = health == DeviceHealth.offline;
    final subtitle =
        detail.isEmpty ? device.coinLabel : '${device.coinLabel} · $detail';

    final value = Text(
      offline ? context.loc.offline : hashrate,
      style: AppText.bodyStrong.copyWith(
          color: switch (health) {
        DeviceHealth.offline => palette.negative,
        DeviceHealth.degraded => palette.warning,
        DeviceHealth.healthy => palette.textPrimary,
      }),
    );
    // Large font (Dynamic Type from ~1.3×): the value moves to a third
    // line under the label, otherwise the name shrinks to nothing.
    final stacked = MediaQuery.textScalerOf(context).scale(10) >= 13;

    return Semantics(
      button: onTap != null,
      excludeSemantics: true,
      label: '${worker.name}, ${device.coinLabel}, $status',
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: offline ? palette.negative.withValues(alpha: 0.05) : null,
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.l, vertical: AppSpacing.m + 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: StatusDot(color: dot),
              ),
              const SizedBox(width: AppSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(worker.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: AppText.caption.copyWith(
                            color: health == DeviceHealth.degraded
                                ? palette.warning
                                : palette.textTertiary)),
                    if (stacked) ...[
                      const SizedBox(height: 2),
                      value,
                    ],
                  ],
                ),
              ),
              if (!stacked) ...[
                const SizedBox(width: AppSpacing.m),
                value,
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// "−35", "+12": a real minus sign, not a hyphen.
  static String _signed(int percent) =>
      percent < 0 ? '−${-percent}' : '+$percent';
}
