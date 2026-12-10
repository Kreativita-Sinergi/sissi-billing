import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_controller.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/shared/motion.dart';

/// Pesan sementara: peringatan waktu, pesan kasir, hasil panggilan.
/// Klik untuk menutup.
class NoticeCard extends ConsumerWidget {
  const NoticeCard({required this.notice, this.scale = 1, super.key});
  final PcNotice notice;
  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = notice.urgent ? AppColors.ended : AppColors.orange;
    Widget card = Material(
      color: AppColors.surfaceHigh,
      borderRadius: BorderRadius.circular(14 * scale),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ref.read(pcControllerProvider.notifier).clearNotice(),
        child: Container(
          padding: EdgeInsets.all(14 * scale),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: color, width: 4 * scale),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                notice.urgent
                    ? Icons.warning_amber_rounded
                    : Icons.notifications_active_rounded,
                color: color,
                size: 22 * scale,
              ),
              SizedBox(width: 10 * scale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      notice.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15 * scale,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (notice.body.isNotEmpty) ...[
                      SizedBox(height: 3 * scale),
                      Text(
                        notice.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13 * scale,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!Motion.reduced(context)) {
      card = card
          .animate(key: ValueKey(notice))
          .fadeIn(duration: Motion.fast)
          .slideY(begin: -0.2, curve: Motion.ease);
      if (notice.urgent) {
        card = card
            .animate(onPlay: (c) => c.repeat(reverse: true))
            .shimmer(duration: 1400.ms, color: color.withValues(alpha: 0.35));
      }
    }
    return card;
  }
}
