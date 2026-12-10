import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:sissi_billing_pc/core/utils/formatters.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_controller.dart';
import 'package:sissi_billing_pc/features/ui/controllers/ui_state.dart';
import 'package:sissi_billing_pc/features/ui/views/notice_card.dart';
import 'package:sissi_billing_pc/features/ui/views/session_view_model.dart';
import 'package:sissi_billing_pc/shared/motion.dart';
import 'package:sissi_billing_pc/shared/widgets/pc_widgets.dart';
import 'package:window_manager/window_manager.dart';

/// Jendela kecil di pojok saat sesi berjalan. Bisa digeser; klik untuk
/// membuka panel.
class MiniTimer extends ConsumerWidget {
  const MiniTimer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(pcControllerProvider);
    final now = ref.watch(nowProvider);
    final notice = ref.watch(activeNoticeProvider);
    final f = SessionFigures.of(view, now);
    final station = view.station;

    Widget timer = Text(
      f.timerText,
      style: TextStyle(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        height: 1.05,
        color: f.critical ? AppColors.ended : AppColors.text,
        fontFeatures: tabular,
      ),
    );
    if (f.critical && !Motion.reduced(context)) {
      timer = timer
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .fadeOut(begin: 1, duration: 600.ms);
    }

    final subtitle = f.offlineLockIn != null
        ? 'Offline · kunci ${formatCountdown(f.offlineLockIn!)}'
        : f.timerLabel;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: f.accent.withValues(alpha: 0.6),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 93,
              child: DragToMoveArea(
                child: InkWell(
                  onTap: () =>
                      ref.read(panelOpenProvider.notifier).set(open: true),
                  child: Row(
                    children: [
                      Container(width: 5, color: f.accent),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                LinkDot(link: view.link, size: 7),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${station?.name ?? ''} · $subtitle',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: f.offlineLockIn != null
                                          ? AppColors.paused
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            timer,
                            if (f.progress != null) ...[
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: f.progress,
                                  minHeight: 3,
                                  color: f.accent,
                                  backgroundColor: AppColors.surfaceHigh,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Tagihan',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textFaint,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatRupiah(f.total),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.orangeSoft,
                              fontFeatures: tabular,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.expand_more_rounded,
                        color: AppColors.textFaint,
                      ),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
            ),
            if (notice != null)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: NoticeCard(notice: notice),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
