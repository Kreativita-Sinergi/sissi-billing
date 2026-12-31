import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) => Pill(
    statusLabel(status),
    tone: statusTone(status),
    dot: status == 'running',
  );
}

class ConsoleChip extends StatelessWidget {
  const ConsoleChip(this.type, {super.key});
  final String type;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.charcoal,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      type.isEmpty ? '-' : type,
      style: const TextStyle(
        fontSize: 11,
        height: 1.25,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
  );
}

/// Hitung mundur sesi pada satu saat.
class LiveView {
  LiveView(PlaySession s, DateTime now, int warnSeconds)
    : ended = s.status == 'ended',
      paused = s.status == 'paused',
      package = s.isPackage,
      remaining = s.liveRemaining(now) ?? 0,
      played = s.livePlayed(now),
      ring = s.isPackage ? 1 - s.progress(now) : 1,
      total = s.liveTotal(now),
      low =
          s.status == 'running' &&
          s.remainingSeconds != null &&
          s.liveRemaining(now)! <= warnSeconds;
  final bool ended;
  final bool paused;
  final bool package;
  final bool low;
  final int remaining;
  final int played;

  /// 0..1 sisa waktu paket; argo selalu penuh.
  final double ring;
  final int total;

  int get timer => package ? remaining : played;
  Color get color => paused
      ? AppColors.warning
      : ended || low
      ? AppColors.danger
      : AppColors.success;

  /// [color] untuk tulisan di latar terang.
  Color get textColor => paused ? AppColors.warningText : color;
  String get caption => ended
      ? (package && remaining > 0 ? 'dihentikan' : 'waktu habis')
      : paused
      ? 'dijeda'
      : package
      ? 'sisa waktu'
      : 'waktu main';
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    required this.value,
    required this.size,
    required this.color,
    required this.child,
    this.stroke = 7,
    this.track,
    super.key,
  });
  final double value;
  final double size;
  final double stroke;
  final Color color;
  final Color? track;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: CircularProgressIndicator(
            value: value.clamp(0, 1),
            strokeWidth: stroke,
            strokeAlign: BorderSide.strokeAlignInside,
            strokeCap: StrokeCap.round,
            color: color,
            backgroundColor: track ?? color.withValues(alpha: .14),
          ),
        ),
        child,
      ],
    ),
  );
}

/// Kartu pilihan (paket / durasi / stasiun tujuan).
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.note,
    super.key,
  });
  final String title;
  final String subtitle;

  /// Keterangan biru, mis. jam berlaku paket.
  final String? note;
  final String? trailing;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    enabled: onTap != null,
    child: Opacity(
      opacity: onTap == null ? .55 : 1,
      child: Material(
        color: selected ? AppColors.primaryLight : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.line,
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppText.bold.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.sub.copyWith(fontSize: 12.5)),
                if (note != null)
                  Text(
                    note!,
                    style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.info,
                    ),
                  ),
                if (trailing != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    trailing!,
                    style: AppText.money.copyWith(
                      fontSize: 15,
                      color: selected ? AppColors.primaryDark : AppColors.ink,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Ikon perangkat: hijau online, merah offline, abu belum dipasangkan.
class DeviceBadge extends StatelessWidget {
  const DeviceBadge(this.station, {super.key});
  final Station station;

  @override
  Widget build(BuildContext context) {
    final d = station.device;
    final noun = deviceNoun(station.kind);
    return Tooltip(
      message: d == null
          ? 'Belum ada $noun yang dipasangkan'
          : '${d.name} ${d.online ? 'online' : 'offline'}',
      child: IconTile(
        d == null
            ? Icons.link_off_rounded
            : !d.online
            ? Icons.wifi_off_rounded
            : station.isPc
            ? Icons.computer_rounded
            : Icons.tv_rounded,
        size: 34,
        tone: d == null
            ? Tone.neutral
            : d.online
            ? Tone.success
            : Tone.danger,
      ),
    );
  }
}
