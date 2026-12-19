import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Nilai yang dikirim ke `PUT /settings`, dari data server.
Json settingsBody(Settings s) => {
  'business_name': s.businessName,
  'address': s.address,
  'phone': s.phone,
  'warn_before_minutes': s.warnBeforeMinutes,
  'tax_percent': s.taxPercent,
  'receipt_footer': s.receiptFooter,
  'idle_message': s.idleMessage,
  'booking_hold_minutes':
      (s.bookingHoldMinutes == 0 ? 15 : s.bookingHoldMinutes).clamp(5, 60),
  'pc_offline_grace_minutes': s.pcOfflineGraceMinutes,
  'loyalty_enabled': s.loyaltyEnabled,
  'loyalty_earn_per_rp': s.loyaltyEarnPerRp ?? 10000,
  'loyalty_point_value_rp': s.loyaltyPointValueRp,
  'enable_console': s.enableConsole,
  'enable_pc': s.enablePc,
  'prepay_packages': s.prepayPackages,
};

/// Profil & operasional rental. Hanya pemilik yang bisa menyimpan. Beri `key`
/// dari `updatedAt` supaya isian mengikuti data server terbaru.
class SettingsForm extends ConsumerStatefulWidget {
  const SettingsForm(this.settings, {required this.enabled, super.key});
  final Settings settings;
  final bool enabled;

  @override
  ConsumerState<SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<SettingsForm> {
  late final Json _initial = settingsBody(widget.settings);
  late final Json _v = {..._initial};
  bool _saving = false;

  void _set(String key, Object? value) => setState(
    () => _v[key] = value is String ? value.trim() : value,
  );
  bool _bool(String key) => _v[key] as bool;
  int _int(String key) => _v[key] as int;

  bool get _dirty => _v.entries.any((e) => _initial[e.key] != e.value);

  Future<void> _save() async {
    if ((_v['business_name'] as String).isEmpty) {
      Toast.error('Gagal', 'Nama rental wajib diisi');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).put('/settings', _v);
      Toast.success(
        'Pengaturan disimpan',
        'TV dan PC ikut diperbarui otomatis.',
      );
      if (mounted) ref.invalidate(settingsProvider);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _text(
    String key,
    String label, {
    String? hint,
    int lines = 1,
    TextInputType? keyboard,
  }) => Field(
    label: label,
    hint: hint,
    child: AppInput(
      initial: _initial[key] as String,
      enabled: widget.enabled,
      maxLines: lines,
      keyboard: keyboard,
      onChanged: (v) => _set(key, v),
    ),
  );

  Widget _minutes(
    String key,
    String label,
    String hint, {
    int min = 0,
    int max = 60,
    int step = 5,
  }) => Field(
    label: label,
    hint: hint,
    child: Row(
      children: [
        Expanded(
          child: SliderTheme(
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
              value: _int(key).clamp(min, max).toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: (max - min) ~/ step,
              semanticFormatterCallback: (v) => '${v.round()} menit',
              onChanged: widget.enabled ? (v) => _set(key, v.round()) : null,
            ),
          ),
        ),
        SizedBox(
          width: 62,
          child: Text(
            '${_int(key)} mnt',
            textAlign: TextAlign.right,
            style: AppText.money,
          ),
        ),
      ],
    ),
  );

  Widget _box(List<Widget> children) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surfaceAlt.withValues(alpha: .6),
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: children,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final on = widget.enabled;
    final warn = _int('warn_before_minutes');
    final grace = _int('pc_offline_grace_minutes');
    final tax = widget.settings.taxPercent;
    return SectionCard(
      title: 'Profil & operasional rental',
      subtitle: on ? null : 'Hanya pemilik yang bisa mengubah',
      icon: Icons.storefront_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          _text(
            'business_name',
            'Nama rental',
            hint: 'Tampil di aplikasi, struk, dan layar TV',
          ),
          _text('address', 'Alamat'),
          _text('phone', 'Telepon', keyboard: TextInputType.phone),
          _box([
            const Text('Jenis usaha', style: AppText.bold),
            const Text(
              'Matikan yang tidak dipakai: stasiunnya disembunyikan dari Monitor, Booking, dan Beranda. Data lama tetap tersimpan.',
              style: AppText.sub,
            ),
            SwitchRow(
              title: 'Billing PlayStation',
              value: _bool('enable_console'),
              onChanged: on && _bool('enable_pc')
                  ? (v) => _set('enable_console', v)
                  : null,
            ),
            SwitchRow(
              title: 'Billing PC warnet',
              value: _bool('enable_pc'),
              onChanged: on && _bool('enable_console')
                  ? (v) => _set('enable_pc', v)
                  : null,
            ),
            if (!_bool('enable_console') || !_bool('enable_pc'))
              const Text(
                'Minimal satu jenis harus menyala.',
                style: AppText.caption,
              ),
          ]),
          _box([
            SwitchRow(
              title: 'Paket dibayar di muka',
              subtitle:
                  'Tombol paket di Monitor langsung membuka pembayaran; sesi mulai setelah lunas dan selesai sendiri saat waktunya habis. Argo tetap bayar di akhir.',
              value: _bool('prepay_packages'),
              onChanged: on ? (v) => _set('prepay_packages', v) : null,
            ),
          ]),
          _minutes(
            'warn_before_minutes',
            'Peringatan sebelum waktu habis',
            warn == 0
                ? 'Peringatan dimatikan'
                : 'TV dan monitor memberi tahu $warn menit sebelum paket habis',
            max: 30,
            step: 1,
          ),
          _minutes(
            'booking_hold_minutes',
            'Masa tunggu booking',
            'Booking dilepas otomatis bila pemesan belum datang ${_int('booking_hold_minutes')} menit setelah jam mulai',
            min: 5,
          ),
          _minutes(
            'pc_offline_grace_minutes',
            'PC warnet tetap terbuka saat offline',
            grace == 0
                ? 'PC argo langsung terkunci begitu koneksi ke server putus'
                : 'Bila koneksi ke server putus, PC argo tetap bisa dipakai $grace menit. Paket tetap terkunci tepat saat habis.',
          ),
          _text(
            'idle_message',
            'Pesan layar tunggu',
            hint: 'Tampil di TV dan layar kunci PC saat stasiun kosong',
            lines: 2,
          ),
          Field(
            label: 'Pajak (%)',
            child: TextFormField(
              initialValue: tax == 0
                  ? ''
                  : tax
                        .toString()
                        .replaceFirst(RegExp(r'\.0$'), '')
                        .replaceAll('.', ','),
              enabled: on,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
              ],
              style: AppText.body,
              decoration: const InputDecoration(hintText: '0'),
              onChanged: (v) => _set(
                'tax_percent',
                double.tryParse(v.replaceAll(',', '.')) ?? 0.0,
              ),
            ),
          ),
          _text('receipt_footer', 'Catatan kaki struk'),
          _box([
            SwitchRow(
              title: 'Poin Loyalitas Member',
              subtitle:
                  'Member otomatis mendapat poin tiap transaksi & bisa menukarnya menjadi diskon atau saldo.',
              value: _bool('loyalty_enabled'),
              onChanged: on ? (v) => _set('loyalty_enabled', v) : null,
            ),
            if (_bool('loyalty_enabled')) ...[
              Field(
                label: 'Belanja per 1 poin (Rp)',
                hint: 'Contoh: Rp10.000 = 1 poin',
                child: MoneyInput(
                  value: _int('loyalty_earn_per_rp'),
                  enabled: on,
                  hint: '10.000',
                  onChanged: (v) => _set('loyalty_earn_per_rp', v),
                ),
              ),
              Field(
                label: 'Nilai tukar 1 poin (Rp)',
                hint: 'Contoh: 1 poin = potongan Rp500',
                child: MoneyInput(
                  value: _int('loyalty_point_value_rp'),
                  enabled: on,
                  hint: '500',
                  onChanged: (v) => _set('loyalty_point_value_rp', v),
                ),
              ),
            ],
          ]),
          if (on) ...[
            if (_dirty)
              const Pill('Belum disimpan', tone: Tone.warning, dot: true),
            AppButton(
              'Simpan pengaturan',
              icon: Icons.save_outlined,
              loading: _saving,
              onPressed: _dirty ? _save : null,
              expand: true,
            ),
          ],
        ],
      ),
    );
  }
}
