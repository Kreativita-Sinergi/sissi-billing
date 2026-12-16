import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/contact.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/tenant_access.dart';
import 'package:sissi_billing_owner/features/shell/outage_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:url_launcher/url_launcher.dart';

final FutureProvider<List<Announcement>> announcementsProvider =
    FutureProvider.autoDispose<List<Announcement>>((ref) {
      final timer = Timer(const Duration(minutes: 10), ref.invalidateSelf);
      ref.onDispose(timer.cancel);
      return ref
          .watch(apiProvider)
          .list('/announcements', Announcement.fromJson);
    });

/// Pengumuman yang belum ditutup dan berada di jendela waktunya.
List<Announcement> visibleAnnouncements(
  List<Announcement> all,
  Set<String> dismissed,
  DateTime now,
) => all
    .where(
      (a) =>
          !dismissed.contains(a.id) &&
          !a.startsAt.isAfter(now) &&
          (a.endsAt == null || a.endsAt!.isAfter(now)),
    )
    .toList();

/// Pita di atas halaman: status langganan, mode pantau, server sempat mati,
/// dan pengumuman Sissi.
class ShellBanners extends ConsumerStatefulWidget {
  const ShellBanners({super.key});

  @override
  ConsumerState<ShellBanners> createState() => _ShellBannersState();
}

class _ShellBannersState extends ConsumerState<ShellBanners> {
  static const _announceKey = 'announcements_dismissed';
  String? _seenOutage;

  LocalStore get _store => ref.read(localStoreProvider);

  /// Bisa ditutup, lalu muncul lagi keesokan harinya.
  bool _dismissedToday(String key) =>
      _store.prefs.getString(key) == Fmt.isoDate(DateTime.now());

  Future<void> _dismissToday(String key) async {
    await _store.prefs.setString(key, Fmt.isoDate(DateTime.now()));
    if (mounted) setState(() {});
  }

  _Strip? _tenant(AuthState auth, Uri? contact) {
    final t = auth.tenant;
    if (t?.isPlatform ?? false) return null;
    if (t?.status == 'suspended' || auth.suspendedMessage != null) {
      return _Strip(
        icon: Icons.report_outlined,
        title: 'Akun rental ditangguhkan.',
        message:
            auth.suspendedMessage ??
            'Beberapa fitur tidak bisa dipakai sampai langganan diaktifkan.',
        style: _Style.danger,
        contact: contact,
      );
    }
    if (t == null) return null;
    final access = tenantAccess(t);
    final paid = access == 'active' ? daysUntil(t.paidUntil) : null;
    final expired =
        access == 'trial_expired' || access == 'subscription_expired';
    if (expired || (paid != null && paid <= 7)) {
      const key = 'access_banner_dismissed';
      if (_dismissedToday(key)) return null;
      return _Strip(
        icon: expired ? Icons.alarm_off_rounded : Icons.schedule_rounded,
        title: switch (access) {
          'trial_expired' => 'Masa coba gratis sudah berakhir.',
          'subscription_expired' =>
            'Langganan habis${t.paidUntil == null ? '' : ' sejak ${Fmt.date(t.paidUntil!)}'}.',
          _ =>
            paid == 0
                ? 'Langganan berakhir hari ini.'
                : 'Langganan berakhir $paid hari lagi.',
        },
        message: expired
            ? 'Hubungi kami untuk berlangganan supaya rental tetap berjalan tanpa jeda.'
            : 'Perpanjang sekarang supaya rental tetap berjalan tanpa jeda.',
        style: expired ? _Style.danger : _Style.warning,
        contact: contact,
        onDismiss: () => _dismissToday(key),
      );
    }
    const key = 'trial_banner_dismissed';
    if (access != 'trial' || _dismissedToday(key)) return null;
    final days = daysUntil(t.trialEndsAt) ?? t.daysLeft;
    final urgent = days != null && days <= 3;
    return _Strip(
      icon: Icons.schedule_rounded,
      title: trialLabel(days),
      message: urgent
          ? 'Hubungi kami supaya rental tetap berjalan tanpa jeda.'
          : 'Semua fitur terbuka.',
      style: urgent ? _Style.danger : _Style.peach,
      contact: contact,
      onDismiss: () => _dismissToday(key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final tenant = _tenant(auth, ref.watch(contactUriProvider));
    final outages = ref.watch(outagesProvider).value ?? const [];
    final outage = outages.firstOrNull;
    if (outage != null && outage.id != _seenOutage) {
      // Kejadian baru → buka dialognya sekali.
      _seenOutage = outage.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showSheet<void>(context, (_) => OutageSheet(outage));
      });
    }
    final dismissed = (_store.prefs.getStringList(_announceKey) ?? const [])
        .toSet();
    final news = visibleAnnouncements(
      ref.watch(announcementsProvider).value ?? const [],
      dismissed,
      DateTime.now(),
    ).take(2);
    return Column(
      children: [
        ?tenant,
        if (auth.isMirror)
          const _Strip(
            icon: Icons.visibility_outlined,
            title: 'Mode pantau.',
            message:
                'Data disalin dari server di rental; ubah data lewat kasir di rental.',
            style: _Style.info,
          ),
        if (outage != null)
          _Strip(
            icon: Icons.bolt_rounded,
            title:
                'Server sempat mati ${Fmt.time(outage.startedAt)}–${Fmt.time(outage.endedAt)}',
            message:
                '${outage.heldCount} sesi dijeda. Ketuk untuk memutuskan apakah waktunya diganti.',
            style: _Style.warning,
            onTap: () => showSheet<void>(context, (_) => OutageSheet(outage)),
          ),
        for (final a in news)
          _Strip(
            icon: a.level == 'info'
                ? Icons.campaign_outlined
                : Icons.warning_amber_rounded,
            title: a.title,
            message: a.body,
            style: switch (a.level) {
              'danger' => _Style.danger,
              'warning' => _Style.warning,
              _ => _Style.infoLight,
            },
            onDismiss: () async {
              final next = [...dismissed, a.id];
              await _store.prefs.setStringList(
                _announceKey,
                next.length > 50 ? next.sublist(next.length - 50) : next,
              );
              if (mounted) setState(() {});
            },
          ),
      ],
    );
  }
}

enum _Style {
  danger(AppColors.danger, Colors.white),
  warning(AppColors.warningLight, AppColors.warningDark),
  info(AppColors.info, Colors.white),
  infoLight(AppColors.infoLight, AppColors.infoDark),
  peach(AppColors.peach, AppColors.primaryDark);

  const _Style(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

class _Strip extends StatelessWidget {
  const _Strip({
    required this.icon,
    required this.title,
    required this.message,
    required this.style,
    this.contact,
    this.onDismiss,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String message;
  final _Style style;
  final Uri? contact;
  final VoidCallback? onDismiss;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: style.bg,
    child: InkWell(
      onTap:
          onTap ??
          (contact == null
              ? null
              : () =>
                    launchUrl(contact!, mode: LaunchMode.externalApplication)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: style.fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                  children: [
                    TextSpan(
                      text: message.isEmpty ? '' : ' $message',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    if (contact != null)
                      const TextSpan(
                        text: ' Hubungi kami',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                  ],
                ),
                style: TextStyle(fontSize: 12.5, height: 1.35, color: style.fg),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                icon: Icon(Icons.close_rounded, size: 18, color: style.fg),
                visualDensity: VisualDensity.compact,
                tooltip: 'Tutup',
              )
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    ),
  );
}
