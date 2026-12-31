import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/update/app_update.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Memeriksa pembaruan saat aplikasi dibuka (dan kembali dibuka setelah lama
/// di latar), lalu menampilkannya di atas [child]: kartu untuk pembaruan
/// biasa, layar penuh "Perbarui untuk melanjutkan" untuk pembaruan wajib.
class UpdatePrompt extends ConsumerStatefulWidget {
  const UpdatePrompt({required this.child, super.key});
  final Widget child;

  @override
  ConsumerState<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends ConsumerState<UpdatePrompt> {
  static const _recheck = Duration(hours: 6);
  late final AppLifecycleListener _life;
  DateTime _checked = DateTime.now();

  UpdateController get _ctrl => ref.read(updateProvider.notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(_ctrl.check);
    _life = AppLifecycleListener(onResume: _onResume);
  }

  void _onResume() {
    _ctrl.resumed();
    if (DateTime.now().difference(_checked) > _recheck) {
      _checked = DateTime.now();
      _ctrl.check();
    }
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final show = ref.watch(updateProvider.select((s) => s.prompt));
    final force = ref.watch(
      updateProvider.select((s) => s.info?.force ?? false),
    );
    return Stack(
      children: [
        widget.child,
        if (show && force)
          const Positioned.fill(child: _ForcedUpdatePage())
        else if (show) ...[
          const ModalBarrier(color: Color(0x80000000), dismissible: false),
          const Center(child: _UpdateCard()),
        ],
      ],
    );
  }
}

/// Pembaruan wajib: menutupi seluruh aplikasi sampai versi baru terpasang.
class _ForcedUpdatePage extends StatelessWidget {
  const _ForcedUpdatePage();

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: const Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: _UpdateBody(fill: true),
          ),
        ),
      ),
    ),
  );
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 420,
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: const Padding(
          padding: EdgeInsets.all(22),
          child: _UpdateBody(fill: false),
        ),
      ),
    ),
  );
}

/// Isi layar/kartu: judul, versi, "Yang baru", kemajuan, dan tombol.
/// [fill] = mengisi tinggi layar dengan tombol di bawah.
class _UpdateBody extends ConsumerWidget {
  const _UpdateBody({required this.fill});
  final bool fill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateProvider);
    final ctrl = ref.read(updateProvider.notifier);
    final info = s.info!;
    final notes = info.noteList;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(Icons.system_update_rounded, size: fill ? 56 : 44),
        SizedBox(height: fill ? 20 : 14),
        Text(
          info.force ? 'Perbarui untuk melanjutkan' : 'Versi baru tersedia',
          style: fill ? AppText.h1 : AppText.h2,
        ),
        const SizedBox(height: 6),
        Text(
          info.force
              ? 'Versi yang terpasang sudah tidak didukung. Perbarui ke versi '
                    '${info.versionName} untuk terus memakai Sissi Billing.'
              : 'Perbarui ke versi ${info.versionName} untuk mendapat '
                    'perbaikan dan fitur terbaru.',
          style: AppText.body.copyWith(color: AppColors.sub),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Chip(
              s.installedName.isEmpty
                  ? 'Terbaru ${info.versionName}'
                  : 'Terpasang ${s.installedName} · '
                        'Terbaru ${info.versionName}',
            ),
            if (info.size > 0) _Chip(formatMb(info.size)),
          ],
        ),
      ],
    );

    final whatsNew = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Yang baru', style: AppText.title),
        const SizedBox(height: 8),
        for (final n
            in notes.isEmpty ? ['Perbaikan dan peningkatan kinerja.'] : notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(2, 7, 10, 0),
                  child: CircleAvatar(
                    radius: 3,
                    backgroundColor: AppColors.primaryDark,
                  ),
                ),
                Expanded(
                  child: Text(
                    n,
                    style: AppText.body.copyWith(color: AppColors.sub),
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    final footer = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._status(s),
        const SizedBox(height: 14),
        ..._actions(s, ctrl),
      ],
    );

    final scroll = SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [header, const SizedBox(height: 20), whatsNew],
      ),
    );

    return Column(
      mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fill) Expanded(child: scroll) else Flexible(child: scroll),
        const SizedBox(height: 16),
        footer,
      ],
    );
  }

  /// Bilah kemajuan dan keterangan di atas tombol.
  List<Widget> _status(UpdateState s) {
    final info = s.info!;
    Widget note(String text) => Text(
      text,
      style: AppText.sub.copyWith(color: AppColors.sub),
    );
    return switch (s.phase) {
      UpdatePhase.downloading => [
        _Bar(s.total > 0 && s.received > 0 ? s.progress : null),
        const SizedBox(height: 8),
        note(
          s.total > 0
              ? '${formatMb(s.received)} dari ${formatMb(s.total)} · '
                    '${(s.progress * 100).floor()}%'
              : 'Mengunduh…',
        ),
      ],
      UpdatePhase.verifying => [
        const _Bar(null),
        const SizedBox(height: 8),
        note('Memeriksa keaslian berkas…'),
      ],
      UpdatePhase.ready when s.installing => [
        note(
          'Android melanjutkan pemasangan. Pilih "Perbarui" di jendela '
          'sistem; Sissi Billing akan terbuka lagi setelah terpasang.',
        ),
      ],
      UpdatePhase.ready => [
        note(
          'Berkas sudah diperiksa. Lanjutkan untuk memasang versi '
          '${info.versionName}.',
        ),
      ],
      UpdatePhase.needsPermission => [
        note(
          'Izinkan "Instal aplikasi tak dikenal" untuk Sissi Billing di '
          'Setelan, lalu kembali ke sini.',
        ),
      ],
      UpdatePhase.failed => [
        Text(
          switch (s.failure) {
            UpdateFailure.corrupt =>
              'Berkas unduhan rusak atau tidak cocok. Unduh ulang.',
            UpdateFailure.install =>
              'Layar pemasangan Android tidak bisa dibuka. Coba lagi.',
            _ => 'Unduhan gagal. Periksa internet lalu coba lagi.',
          },
          style: AppText.sub.copyWith(color: AppColors.danger),
        ),
      ],
      _ => const [],
    };
  }

  List<Widget> _actions(UpdateState s, UpdateController ctrl) {
    final busy =
        s.phase == UpdatePhase.downloading || s.phase == UpdatePhase.verifying;
    final main = switch (s.phase) {
      UpdatePhase.downloading || UpdatePhase.verifying => null,
      UpdatePhase.ready || UpdatePhase.needsPermission => AppButton(
        s.installing ? 'Memasang…' : 'Pasang sekarang',
        icon: Icons.install_mobile_rounded,
        expand: true,
        loading: s.installing,
        onPressed: ctrl.install,
      ),
      UpdatePhase.failed => AppButton(
        'Coba lagi',
        icon: Icons.refresh_rounded,
        expand: true,
        onPressed: ctrl.download,
      ),
      _ => AppButton(
        'Unduh pembaruan',
        icon: Icons.download_rounded,
        expand: true,
        onPressed: ctrl.download,
      ),
    };
    return [
      ?main,
      if (busy)
        AppButton(
          'Batal',
          kind: ButtonKind.outline,
          expand: true,
          onPressed: s.phase == UpdatePhase.downloading ? ctrl.cancel : null,
        )
      else if (!s.info!.force) ...[
        const SizedBox(height: 6),
        AppButton(
          'Nanti',
          kind: ButtonKind.ghost,
          expand: true,
          onPressed: ctrl.later,
        ),
      ],
    ];
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(text, style: AppText.caption.copyWith(color: AppColors.sub)),
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.value);

  /// `null` = belum diketahui (berputar).
  final double? value;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: LinearProgressIndicator(
      value: value,
      minHeight: 8,
      color: AppColors.primary,
      backgroundColor: AppColors.primaryLight,
    ),
  );
}
