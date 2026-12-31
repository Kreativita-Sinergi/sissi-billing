import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/payment/payment_sheet.dart';
import 'package:sissi_billing_owner/features/settings/qris_card.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

const _custom = 'custom';

/// Batas server untuk gambar upload (setelah di-decode).
const tvImageMaxBytes = 1 << 20;

/// Nama gambar bawaan; berkasnya `assets/tv-backgrounds/<id>.jpg`.
const _presetLabels = {
  'nebula': 'Nebula',
  'retro': 'Retro',
  'senja': 'Senja',
  'samudra': 'Samudra',
  'pegunungan': 'Pegunungan',
  'kota': 'Kota malam',
  'karbon': 'Karbon',
  'aurora': 'Aurora',
};

String _presetLabel(String id) =>
    _presetLabels[id] ??
    (id.isEmpty ? id : '${id[0].toUpperCase()}${id.substring(1)}');

String _presetAsset(String id) => 'assets/tv-backgrounds/$id.jpg';

/// Padanan animasi bawaan TV: arang dengan pendar jingga.
// Gradien menimpa `color` BoxDecoration, jadi warna dasarnya ikut di gradien.
final _defaultLook = BoxDecoration(
  gradient: RadialGradient(
    center: const Alignment(-0.55, -0.45),
    radius: 1.1,
    colors: [
      Color.alphaBlend(
        AppColors.primary.withValues(alpha: 0.33),
        AppColors.charcoalDeep,
      ),
      AppColors.charcoalDeep,
    ],
  ),
);

/// Background layar TV: animasi bawaan, gambar bawaan Sissi, atau gambar
/// upload rental. Berlaku untuk semua TV dan langsung berganti saat disimpan.
class TvBackgroundCard extends ConsumerWidget {
  const TvBackgroundCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SectionCard(
    title: 'Background TV',
    subtitle: 'Tampil di layar TV semua stasiun',
    icon: Icons.tv_rounded,
    child: AsyncView(
      value: ref.watch(tvBackgroundProvider),
      onRetry: () => ref.invalidate(tvBackgroundProvider),
      builder: (bg) => _TvBackgroundBody(
        bg,
        key: ValueKey('${bg.background}|${bg.dim}|${bg.imageUpdatedAt}'),
      ),
    ),
  );
}

class _TvBackgroundBody extends ConsumerStatefulWidget {
  const _TvBackgroundBody(this.data, {super.key});
  final TvBackground data;

  @override
  ConsumerState<_TvBackgroundBody> createState() => _TvBackgroundBodyState();
}

class _TvBackgroundBodyState extends ConsumerState<_TvBackgroundBody> {
  late String _selected = widget.data.background;
  late int _dim = widget.data.dim;

  /// Gambar baru yang belum disimpan (data URL).
  String _pending = '';
  bool _saving = false;
  bool _removing = false;

  TvBackground get _data => widget.data;
  String get _image => _pending.isNotEmpty ? _pending : _data.image;
  bool get _dirty =>
      _selected != _data.background || _dim != _data.dim || _pending.isNotEmpty;

  void _done() => ref
    ..invalidate(tvBackgroundProvider)
    ..invalidate(settingsProvider);

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).put('/settings/tv-background', {
        'background': _selected,
        'dim': _dim,
        'image': _pending,
      });
      Toast.success(
        'Background TV disimpan',
        'TV yang menyala langsung berganti.',
      );
      if (mounted) _done();
    } on ApiException catch (e) {
      Toast.error('Gagal menyimpan background', e.message);
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pick() async {
    try {
      // 1920 px lebar sudah menutupi layar TV; JPG supaya muat ≤ 1 MB.
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final url = imageDataUrl(bytes);
      if (!mounted) return;
      if (url == null) {
        Toast.error(
          'Gambar tidak bisa dipakai',
          'Pilih gambar PNG, JPG, atau WebP.',
        );
        return;
      }
      if (bytes.length > tvImageMaxBytes) {
        Toast.error(
          'Gambar terlalu besar',
          'Maksimal 1 MB. Coba foto JPG lain atau perkecil dulu.',
        );
        return;
      }
      setState(() {
        _pending = url;
        _selected = _custom;
      });
    } on PlatformException {
      Toast.error('Gambar tidak bisa dipakai', 'Galeri tidak bisa dibuka.');
    }
  }

  Future<void> _remove() async {
    if (_pending.isNotEmpty && _data.image.isEmpty) {
      setState(() {
        _pending = '';
        _selected = _data.background == _custom ? '' : _data.background;
      });
      return;
    }
    final using = _data.background == _custom;
    final ok = await confirm(
      context,
      title: 'Hapus gambar background?',
      message: using
          ? 'TV yang memakainya kembali ke animasi bawaan.'
          : 'Gambar upload dihapus dari server.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _removing = true);
    try {
      await ref.read(apiProvider).delete('/settings/tv-background/image');
      Toast.success('Gambar background dihapus');
      if (mounted) _done();
    } on ApiException catch (e) {
      Toast.error('Gagal menghapus gambar', e.message);
      if (mounted) setState(() => _removing = false);
    }
  }

  void _choose(String id, {required bool owner}) {
    if (!owner) return;
    if (id == _custom && _image.isEmpty) {
      unawaited(_pick());
    } else {
      setState(() => _selected = id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    final name =
        ref.watch(settingsProvider).value?.businessName ?? 'Rental Anda';
    final custom = dataUrlBytes(_image);
    final hasImage = _selected.isNotEmpty;
    final busy = _saving || _removing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TvPreview(
          background: _backgroundFor(_selected, custom),
          dim: hasImage ? _dim : 0,
          name: name.isEmpty ? 'Rental Anda' : name,
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (_, c) {
            final columns = c.maxWidth >= 420 ? 5 : 3;
            const gap = 10.0;
            final w = (c.maxWidth - gap * (columns - 1)) / columns;
            Widget tile(String id, String label, Widget child) => SizedBox(
              width: w,
              child: _Tile(
                label: label,
                active: _selected == id,
                onTap: owner || (id == _custom && custom != null)
                    ? () => _choose(id, owner: owner)
                    : null,
                child: child,
              ),
            );
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                tile(
                  '',
                  'Animasi',
                  DecoratedBox(
                    decoration: _defaultLook,
                    child: const Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: EdgeInsets.all(5),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ),
                ),
                for (final id in _data.presets)
                  tile(
                    id,
                    _presetLabel(id),
                    Image.asset(_presetAsset(id), fit: BoxFit.cover),
                  ),
                tile(
                  _custom,
                  'Gambar sendiri',
                  custom != null
                      ? Image.memory(custom, fit: BoxFit.cover)
                      : const ColoredBox(
                          color: AppColors.surfaceAlt,
                          child: Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AppColors.sub,
                          ),
                        ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Opacity(
          opacity: hasImage ? 1 : 0.6,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Gelapkan gambar', style: AppText.bold),
                          Text(
                            'Supaya tulisan di TV tetap terbaca. Tidak berlaku untuk animasi.',
                            style: AppText.sub,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('$_dim%', style: AppText.money),
                  ],
                ),
                SliderTheme(
                  data: const SliderThemeData(
                    inactiveTrackColor: AppColors.line,
                    activeTickMarkColor: Colors.transparent,
                    inactiveTickMarkColor: Colors.transparent,
                    disabledActiveTickMarkColor: Colors.transparent,
                    disabledInactiveTickMarkColor: Colors.transparent,
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 14),
                    trackHeight: 5,
                  ),
                  child: Slider(
                    value: _dim.clamp(0, 80).toDouble(),
                    max: 80,
                    divisions: 16,
                    semanticFormatterCallback: (v) => '${v.round()} persen',
                    onChanged: owner && hasImage
                        ? (v) => setState(() => _dim = v.round())
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (owner) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                custom == null ? 'Upload gambar' : 'Ganti gambar',
                icon: Icons.add_photo_alternate_outlined,
                kind: ButtonKind.outline,
                small: true,
                onPressed: busy ? null : _pick,
              ),
              if (custom != null)
                AppButton(
                  'Hapus gambar',
                  kind: ButtonKind.dangerSoft,
                  small: true,
                  loading: _removing,
                  onPressed: busy ? null : _remove,
                ),
              AppButton(
                'Simpan',
                icon: Icons.save_outlined,
                small: true,
                loading: _saving,
                onPressed: _dirty && !busy ? _save : null,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _pending.isNotEmpty
                ? 'Gambar baru belum disimpan'
                : _data.imageUpdatedAt != null
                ? 'Gambar diunggah ${Fmt.ago(_data.imageUpdatedAt!)}'
                : 'JPG / PNG, sebaiknya mendatar 16:9',
            style: AppText.caption,
          ),
        ] else
          const Text(
            'Hanya pemilik yang bisa mengganti background TV.',
            style: AppText.caption,
          ),
      ],
    );
  }
}

/// Gambar latar untuk [_TvPreview]; null = animasi bawaan.
ImageProvider? _backgroundFor(String id, Uint8List? custom) {
  if (id.isEmpty) return null;
  if (id == _custom) return custom == null ? null : MemoryImage(custom);
  return AssetImage(_presetAsset(id));
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.active,
    required this.onTap,
    required this.child,
  });
  final String label;
  final bool active;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: active,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: active ? AppColors.primary : Colors.transparent,
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    child,
                    if (active)
                      const Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: CircleAvatar(
                            radius: 9,
                            backgroundColor: AppColors.primaryDark,
                            child: Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption.copyWith(
              color: active ? AppColors.ink : AppColors.sub,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Tiruan kasar layar TV "Siap dimainkan" untuk menilai keterbacaan.
class _TvPreview extends StatelessWidget {
  const _TvPreview({
    required this.background,
    required this.dim,
    required this.name,
  });
  final ImageProvider? background;
  final int dim;
  final String name;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: LayoutBuilder(
        builder: (_, c) {
          final u = c.maxWidth / 100;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (background == null)
                DecoratedBox(decoration: _defaultLook)
              else
                Image(image: background!, fit: BoxFit.cover),
              ColoredBox(color: Colors.black.withValues(alpha: dim / 100)),
              Padding(
                padding: EdgeInsets.all(u * 4.5),
                child: DefaultTextStyle(
                  style: const TextStyle(color: Colors.white),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'sissi',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: u * 1.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '  |  ',
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: u * 1.8,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: u * 1.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '20:40',
                            style: TextStyle(
                              fontSize: u * 1.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'STASIUN',
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: u * 1.3,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: u * 0.3,
                                    ),
                                  ),
                                  Text(
                                    'TV 01',
                                    style: TextStyle(
                                      fontSize: u * 8,
                                      height: 1,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(height: u),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: u * 1.6,
                                      vertical: u * 0.4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      'Siap dimainkan',
                                      style: TextStyle(
                                        fontSize: u * 1.3,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: u * 2,
                                vertical: u * 1.2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(u * 1.5),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Main bebas',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: u * 1.2,
                                    ),
                                  ),
                                  Text(
                                    '${Fmt.rupiah(8000)}/jam',
                                    style: TextStyle(
                                      fontSize: u * 2.2,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
