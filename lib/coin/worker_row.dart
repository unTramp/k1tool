import 'package:flutter/material.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';

/// Worker row: status, name, last seen online, hashrate.
/// Coin screen (Workers tab) and the workers sheet on Portfolio.
class WorkerRow extends StatelessWidget {
  const WorkerRow({super.key, required this.worker});

  final WorkerStat worker;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final offline = worker.offline;
    final lastBeat = worker.lastBeat;

    return Container(
      color: offline ? palette.negative.withValues(alpha: 0.05) : null,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.l, vertical: AppSpacing.m + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: StatusDot(
              color: offline
                  ? palette.negative.withValues(alpha: 0.8)
                  : palette.positive,
            ),
          ),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(worker.name,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                        color: offline
                            ? palette.textSecondary
                            : palette.textPrimary)),
                if (lastBeat != null) ...[
                  const SizedBox(height: 2),
                  Text(context.ago(lastBeat),
                      style:
                          AppText.caption.copyWith(color: palette.textTertiary)),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                offline ? context.loc.offline : formatHashrate(worker.hashrate),
                style: AppText.bodyStrong.copyWith(
                    color: offline ? palette.negative : palette.textPrimary),
              ),
              const SizedBox(height: 2),
              Text('24h ${formatHashrate(worker.hashrate24h)}',
                  style:
                      AppText.caption.copyWith(color: palette.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}
