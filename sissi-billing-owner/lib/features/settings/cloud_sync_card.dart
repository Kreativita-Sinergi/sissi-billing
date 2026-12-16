import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

final syncStatusProvider = FutureProvider.autoDispose<SyncStatus>((ref) {
  final timer = Timer(const Duration(seconds: 10), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return ref.watch(apiProvider).get('/sync/status', SyncStatus.fromJson);
});

/// Sinkron hybrid (pemilik). Di server LOKAL: sambungkan ke cloud dengan kunci
/// dari cloud. Di server CLOUD: buat kunci, lalu pantau data yang dikirim.
class CloudSyncCard extends ConsumerStatefulWidget {
  const CloudSyncCard({super.key});

  @override
  ConsumerState<CloudSyncCard> createState() => _CloudSyncCardState();
}

class _CloudSyncCardState extends ConsumerState<CloudSyncCard> {
  bool _busy = false;

  /// Kunci yang baru dibuat; server hanya mengirimnya sekali.
  String? _newKey;
  String _url = 'billing.sissi.id';
  String _key = '';

  Future<void> _run(String path, {String? done, Json? body}) async {
    setState(() => _busy = true);
    try {
      final out = await ref.read(apiProvider).post(path, body);
      if (done != null) Toast.success(done);
      if (!mounted) return;
      if (out is Map && out['sync_key'] is String) {
        _newKey = out['sync_key'] as String;
      }
      ref.invalidate(syncStatusProvider);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmRun(
    String path, {
    required String title,
    required String message,
    required String label,
    String? done,
    bool danger = true,
  }) async {
    final ok = await confirm(
      context,
      title: title,
      message: message,
      confirmLabel: label,
      danger: danger,
    );
    if (ok && mounted) await _run(path, done: done);
  }

  @override
  Widget build(BuildContext context) {
    final q = ref.watch(syncStatusProvider);
    final s = q.value;
    return SectionCard(
      title: 'Sinkron cloud',
      subtitle:
          'Server di rental tetap jalan tanpa internet; datanya dikirim ke cloud supaya bisa dipantau dari mana saja.',
      icon: Icons.cloud_outlined,
      child: s == null
          ? Text(
              q.hasError
                  ? 'Server ini belum mendukung sinkron cloud.'
                  : 'Memuat…',
              style: AppText.sub,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: s.local.enabled
                  ? _local(s.local)
                  : s.cloud.linked
                  ? _cloud(s.cloud)
                  : _setup(),
            ),
    );
  }

  Widget _lines(Map<String, String> rows) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [for (final e in rows.entries) InfoRow(e.key, e.value)],
    ),
  );

  Widget _buttons(Widget a, Widget b) => Row(
    spacing: 10,
    children: [
      Expanded(child: a),
      Expanded(child: b),
    ],
  );

  /// Server lokal yang sedang mengirim datanya ke cloud.
  List<Widget> _local(SyncLocalStatus l) => [
    Pill(
      l.online ? 'Tersinkron' : 'Menunggu internet',
      tone: l.online ? Tone.success : Tone.warning,
      dot: true,
    ),
    _lines({
      'Dikirim ke': l.cloudUrl,
      'Antrean': l.pending == 0
          ? 'Kosong, semua terkirim'
          : '${l.pending} perubahan',
      'Terakhir terkirim': l.lastPushAt == null
          ? 'Belum'
          : Fmt.ago(l.lastPushAt!),
      'Total terkirim': '${l.pushedTotal}',
    }),
    if (l.lastError.isNotEmpty && !l.online)
      NoticeBox(
        '${l.lastError}. Data aman di server lokal dan dikirim otomatis begitu cloud terjangkau.',
        tone: Tone.warning,
      ),
    _buttons(
      AppButton(
        'Kirim ulang',
        kind: ButtonKind.outline,
        loading: _busy,
        onPressed: () =>
            _run('/sync/resync', done: 'Salinan penuh dikirim ulang'),
      ),
      AppButton(
        'Putuskan',
        kind: ButtonKind.dangerSoft,
        onPressed: _busy
            ? null
            : () => _confirmRun(
                '/sync/disconnect',
                title: 'Putuskan sinkron cloud?',
                message:
                    'Server ini berhenti mengirim data. Data di cloud tetap ada sampai disambungkan lagi.',
                label: 'Putuskan',
                done: 'Sinkron cloud diputus',
              ),
      ),
    ),
  ];

  /// Server cloud yang menerima data dari server lokal.
  List<Widget> _cloud(SyncCloudStatus c) => [
    NoticeBox(
      c.mirror
          ? 'Rental ini dipantau dari server lokal. Data hanya bisa dilihat di sini; ubah lewat kasir di rental.'
          : 'Kunci dibuat, menunggu server lokal. Masukkan kunci di Pengaturan → Sinkron cloud pada server di rental.',
    ),
    _lines({
      'Terakhir menerima': c.lastPushAt == null
          ? 'Belum'
          : Fmt.ago(c.lastPushAt!),
      'Dari IP': c.lastIp.isEmpty ? '-' : c.lastIp,
      'Total diterima': '${c.pushedTotal}',
      'Kunci dibuat': c.createdAt == null
          ? '-'
          : '${Fmt.ago(c.createdAt!)} · ${c.createdBy}',
    }),
    if (_newKey != null) _KeyBox(_newKey!),
    _buttons(
      AppButton(
        'Kunci baru',
        kind: ButtonKind.outline,
        loading: _busy,
        onPressed: () => _confirmRun(
          '/sync/key',
          title: 'Buat kunci baru?',
          message:
              'Kunci lama langsung tidak berlaku. Server lokal harus disambungkan ulang dengan kunci baru.',
          label: 'Buat kunci',
          danger: false,
        ),
      ),
      AppButton(
        'Lepas',
        kind: ButtonKind.dangerSoft,
        onPressed: _busy
            ? null
            : () => _confirmRun(
                '/sync/unlink',
                title: 'Lepas server lokal?',
                message:
                    'Kunci dihapus dan rental di cloud kembali bisa diubah langsung. Server lokal tidak bisa mengirim lagi.',
                label: 'Lepas',
                done: 'Server lokal dilepas',
              ),
      ),
    ),
  ];

  /// Belum disambungkan: buat kunci (cloud) atau masukkan kunci (lokal).
  List<Widget> _setup() => [
    const Text('Ini server cloud?', style: AppText.bold),
    const Text(
      'Buat kunci, lalu masukkan di server lokal di rental.',
      style: AppText.sub,
    ),
    if (_newKey != null) _KeyBox(_newKey!),
    AppButton(
      'Buat kunci sinkron',
      icon: Icons.key_rounded,
      kind: ButtonKind.outline,
      loading: _busy,
      onPressed: () => _run('/sync/key'),
      expand: true,
    ),
    const Divider(),
    const Text('Ini server lokal di rental?', style: AppText.bold),
    const Text(
      'Tempel kunci dari cloud. Semua data disalin, lalu setiap perubahan dikirim otomatis.',
      style: AppText.sub,
    ),
    Field(
      label: 'Alamat server cloud',
      child: AppInput(
        initial: _url,
        hint: 'apibilling.sissi.id',
        keyboard: TextInputType.url,
        onChanged: (v) => setState(() => _url = v.trim()),
      ),
    ),
    Field(
      label: 'Kunci sinkron',
      child: AppInput(
        initial: _key,
        hint: 'sbs_…',
        onChanged: (v) => setState(() => _key = v.trim()),
      ),
    ),
    AppButton(
      'Sambungkan ke cloud',
      icon: Icons.link_rounded,
      loading: _busy,
      onPressed: _url.isEmpty || _key.length < 10
          ? null
          : () => _run(
              '/sync/connect',
              body: {'cloud_url': _url, 'sync_key': _key},
              done: 'Tersambung ke cloud',
            ),
      expand: true,
    ),
  ];
}

class _KeyBox extends StatelessWidget {
  const _KeyBox(this.value);
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.peach,
      border: Border.all(color: AppColors.primarySoft),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        const Text(
          'Salin sekarang, kunci hanya tampil sekali',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        Row(
          children: [
            Expanded(child: SelectableText(value, style: AppText.bold)),
            const SizedBox(width: 8),
            AppButton(
              'Salin',
              small: true,
              kind: ButtonKind.outline,
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                Toast.success('Kunci disalin');
              },
            ),
          ],
        ),
      ],
    ),
  );
}
