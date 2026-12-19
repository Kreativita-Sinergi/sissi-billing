import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/monitor/checkout.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_helpers.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_parts.dart';
import 'package:sissi_billing_owner/features/payment/member_picker.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

enum _Mode { package, custom, open, member }

/// Mulai sesi: paket, durasi bebas, argo, atau saldo waktu member.
class StartSheet extends ConsumerStatefulWidget {
  const StartSheet(this.station, {super.key});
  final Station station;

  @override
  ConsumerState<StartSheet> createState() => _StartSheetState();
}

class _StartSheetState extends ConsumerState<StartSheet> {
  final _customer = TextEditingController();
  final _custom = TextEditingController(text: '60');
  _Mode _mode = _Mode.package;
  String? _packageId;
  int _minutes = 60;
  String _note = '';
  String? _memberId;
  bool _showMember = false;
  bool _loading = false;

  /// Mode saldo member: 0 = pakai semua saldo waktu.
  int _take = 0;

  Station get s => widget.station;

  @override
  void dispose() {
    _customer.dispose();
    _custom.dispose();
    super.dispose();
  }

  void _pickMember(Member? m) => setState(() {
    _memberId = m?.id;
    _take = 0;
    if (m != null) _customer.text = m.name;
  });

  /// Isian valid untuk dimulai; false = sudah ditampilkan kesalahannya.
  bool _valid(RentalPackage? selected, Member? member, bool anyPackage) {
    if (_mode == _Mode.package && selected == null) {
      if (anyPackage) {
        Toast.error(
          'Tidak ada paket yang berlaku sekarang',
          'Pakai Bebas atau Argo, atau tunggu jam paketnya.',
        );
      } else {
        Toast.error(
          'Belum ada paket',
          'Tambahkan paket di menu Stasiun & Tarif, atau pakai mode Argo.',
        );
      }
      return false;
    }
    if (_mode == _Mode.custom && _minutes < 1) {
      Toast.error('Isi durasi', 'Durasi minimal 1 menit.');
      return false;
    }
    if (_mode == _Mode.member && (member?.timeMinutes ?? 0) <= 0) {
      Toast.error(
        member == null ? 'Pilih member' : 'Saldo waktu kosong',
        member == null
            ? 'Mode ini memakai saldo waktu milik member.'
            : 'Beli paket waktu untuk member ini di menu Member & Saldo.',
      );
      return false;
    }
    return true;
  }

  Future<void> _start(
    RentalPackage? selected,
    Member? member, {
    required bool anyPackage,
  }) async {
    if (!_valid(selected, member, anyPackage)) return;
    setState(() => _loading = true);
    final ok = await ref
        .read(monitorActionsProvider.notifier)
        .start(
          s,
          mode: _mode == _Mode.open ? 'open' : 'package',
          packageId: _mode == _Mode.package ? selected?.id : null,
          minutes: _mode == _Mode.custom
              ? _minutes
              : _mode == _Mode.member && _take > 0
              ? _take
              : null,
          memberTime: _mode == _Mode.member,
          customer: _customer.text.trim(),
          note: _note.trim(),
          memberId: _memberId,
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) Navigator.pop(context);
  }

  /// Bayar dulu (paket / durasi bebas), lalu sesi dimulai.
  Future<void> _payFirst(
    RentalPackage? selected,
    Member? member, {
    required bool anyPackage,
  }) async {
    if (!_valid(selected, member, anyPackage)) return;
    final package = _mode == _Mode.package ? selected : null;
    final ok = await showStartPayment(
      context,
      ref,
      s,
      lines: package != null
          ? packageLines(package)
          : [
              (
                label: 'Sewa · Durasi bebas ${Fmt.minutes(_minutes)}',
                amount: priceFor(_minutes, s.pricePerHour),
                caption: s.hasSpecialRate
                    ? 'Perkiraan; server menghitung ulang sesuai tarif yang berlaku'
                    : '${Fmt.rupiah(s.pricePerHour)}/jam',
              ),
            ],
      packageId: package?.id,
      minutes: package == null ? _minutes : null,
      customer: _customer.text.trim(),
      note: _note.trim(),
      memberId: _memberId,
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(packagesProvider);
    final packages = packagesFor(
      packagesAsync.value ?? const [],
      s.consoleType,
    );
    final member = (ref.watch(membersProvider).value ?? const <Member>[])
        .where((m) => m.id == _memberId)
        .firstOrNull;
    final balance = member?.timeMinutes ?? 0;
    // Paket di luar jam berlakunya tetap terlihat, tapi tidak bisa dipilih.
    final open = packages.where((p) => p.isOpenAt(serverNow())).toList();
    final selected =
        open.where((p) => p.id == _packageId).firstOrNull ?? open.firstOrNull;
    final rate = '${Fmt.rupiah(s.pricePerHour)}/jam';
    final duration = switch (_mode) {
      _Mode.package => selected?.durationMinutes,
      _Mode.custom => _minutes,
      _Mode.member => _take > 0 && _take < balance ? _take : balance,
      _Mode.open => null,
    };
    final pay = switch (_mode) {
      _Mode.package => selected == null ? '-' : Fmt.rupiah(selected.price),
      _Mode.custom =>
        '${s.hasSpecialRate ? '≈ ' : ''}${Fmt.rupiah(priceFor(_minutes, s.pricePerHour))}',
      _Mode.member => 'Sudah dibayar',
      _Mode.open => rate,
    };

    // Paket & durasi bebas bisa dibayar di muka; argo dan saldo member tidak.
    final canPrepay = _mode == _Mode.package || _mode == _Mode.custom;
    final prepayDefault =
        ref.watch(settingsProvider).value?.prepayPackages ?? false;
    void startNow() =>
        _start(selected, member, anyPackage: packages.isNotEmpty);
    void payFirst() =>
        _payFirst(selected, member, anyPackage: packages.isNotEmpty);

    return AppSheet(
      title: 'Mulai sesi ${s.name}',
      subtitle:
          '${s.consoleType} · ${s.ratePlanName} · $rate'
          '${s.hasSpecialRate ? ' (${s.activeRateName}, normal ${Fmt.rupiah(s.basePricePerHour)})' : ''}',
      icon: Icons.play_circle_outline_rounded,
      actions: [
        if (canPrepay && prepayDefault) ...[
          AppButton(
            'Mulai, bayar nanti',
            kind: ButtonKind.outline,
            loading: _loading,
            onPressed: startNow,
          ),
          AppButton(
            'Bayar & Mulai',
            icon: Icons.account_balance_wallet_outlined,
            onPressed: payFirst,
          ),
        ] else ...[
          if (canPrepay)
            AppButton(
              'Bayar di muka',
              kind: ButtonKind.outline,
              icon: Icons.account_balance_wallet_outlined,
              onPressed: payFirst,
            ),
          AppButton(
            'Mulai Sekarang',
            icon: Icons.play_arrow_rounded,
            loading: _loading,
            onPressed: startNow,
          ),
        ],
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Segmented(
            value: _mode,
            options: const {
              _Mode.package: 'Paket',
              _Mode.custom: 'Bebas',
              _Mode.open: 'Argo',
              _Mode.member: 'Saldo',
            },
            icons: const {
              _Mode.package: Icons.inventory_2_outlined,
              _Mode.custom: Icons.timer_outlined,
              _Mode.open: Icons.all_inclusive_rounded,
              _Mode.member: Icons.hourglass_bottom_rounded,
            },
            onChanged: (m) => setState(() => _mode = m),
          ),
          switch (_mode) {
            _Mode.package =>
              packagesAsync.isLoading && !packagesAsync.hasValue
                  ? const LoadingState()
                  : packages.isEmpty
                  ? const EmptyState(
                      title: 'Belum ada paket untuk konsol ini',
                      icon: Icons.inventory_2_outlined,
                    )
                  : ResponsiveGrid(
                      minWidth: 140,
                      gap: 10,
                      children: [
                        for (final p in packages)
                          ChoiceCard(
                            title: p.items.isEmpty
                                ? p.name
                                : '${p.name} · Kombo',
                            subtitle: p.items.isEmpty
                                ? '${Fmt.minutes(p.durationMinutes)}${p.consoleType.isEmpty ? ' · semua konsol' : ''}'
                                : 'Kombo: ${comboText(p)}',
                            trailing: Fmt.rupiah(p.price),
                            note: p.hasWindow
                                ? '${open.contains(p) ? '' : 'Berlaku '}${p.window}'
                                : null,
                            selected: p.id == selected?.id,
                            onTap: open.contains(p)
                                ? () => setState(() => _packageId = p.id)
                                : null,
                          ),
                      ],
                    ),
            _Mode.custom => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in const [30, 45, 60, 90, 120, 180, 240])
                      ChoiceTag(
                        Fmt.minutes(m),
                        selected: _minutes == m,
                        onTap: () => setState(() {
                          _minutes = m;
                          _custom.text = '$m';
                        }),
                      ),
                  ],
                ),
                Field(
                  label: 'Durasi (menit)',
                  hint: 'Harga mengikuti tarif $rate. Paling lama 24 jam.',
                  child: AppInput(
                    controller: _custom,
                    digitsOnly: true,
                    maxLength: 4,
                    onChanged: (v) => setState(
                      () => _minutes = (int.tryParse(v) ?? 0).clamp(0, 1440),
                    ),
                  ),
                ),
              ],
            ),
            _Mode.open => NoticeBox(
              'Timer berjalan naik tanpa batas. Tagihan dihitung saat distop: $rate, dibulatkan sesuai tarif ${s.ratePlanName}.',
              icon: Icons.info_outline_rounded,
            ),
            _Mode.member => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Field(
                  label: 'Member',
                  child: MemberPicker(value: _memberId, onChanged: _pickMember),
                ),
                if (member != null && balance <= 0)
                  NoticeBox(
                    '${member.name} belum punya saldo waktu. Beli paket waktu di menu Member & Saldo.',
                    tone: Tone.warning,
                    icon: Icons.info_outline_rounded,
                  )
                else if (member != null) ...[
                  Text(
                    'Saldo waktu ${member.name}: ${Fmt.minutes(balance)} · pakai',
                    style: AppText.bold.copyWith(fontSize: 13),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceTag(
                        'Semua (${Fmt.minutes(balance)})',
                        selected: _take == 0,
                        onTap: () => setState(() => _take = 0),
                      ),
                      for (final m in const [30, 60, 120, 180])
                        if (m < balance)
                          ChoiceTag(
                            Fmt.minutes(m),
                            selected: _take == m,
                            onTap: () => setState(() => _take = m),
                          ),
                    ],
                  ),
                  const Text(
                    'Bila dihentikan lebih awal, sisa waktunya kembali ke saldo member.',
                    style: AppText.caption,
                  ),
                ],
              ],
            ),
          },
          if (_mode != _Mode.member)
            if (_showMember || _memberId != null)
              Field(
                label: 'Member (opsional)',
                child: MemberPicker(value: _memberId, onChanged: _pickMember),
              )
            else
              AppButton(
                'Hubungkan member (opsional)',
                small: true,
                kind: ButtonKind.soft,
                icon: Icons.person_outline_rounded,
                onPressed: () => setState(() => _showMember = true),
              ),
          Field(
            label: 'Nama pelanggan (opsional)',
            child: AppInput(
              controller: _customer,
              hint: 'mis. Budi',
              capitalization: TextCapitalization.words,
            ),
          ),
          Field(
            label: 'Catatan (opsional)',
            child: AppInput(
              initial: _note,
              hint: 'mis. stik kedua',
              onChanged: (v) => _note = v,
            ),
          ),
          Live(
            every: const Duration(seconds: 15),
            builder: (_, now) {
              final end = duration == null
                  ? null
                  : now.add(Duration(minutes: duration));
              final next = s.nextBooking;
              final clash =
                  next != null &&
                  (end ?? now.add(const Duration(hours: 1))).isAfter(
                    next.startAt,
                  );
              return Column(
                spacing: 12,
                children: [
                  if (clash)
                    NoticeBox(
                      '${s.name} sudah dibooking ${next.customerName} jam ${Fmt.time(next.startAt)}. Pastikan sesi ini selesai sebelum itu, atau pindahkan pemain ke stasiun lain.',
                      tone: Tone.warning,
                      icon: Icons.calendar_month_outlined,
                    ),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.charcoal,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      spacing: 10,
                      children: [
                        _Summary(
                          'Durasi',
                          duration == null ? 'Bebas' : Fmt.minutes(duration),
                        ),
                        _Summary(
                          'Selesai sekitar',
                          end == null ? 'Saat distop' : Fmt.time(end),
                        ),
                        _Summary('Bayar', pay, accent: true),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.label, this.value, {this.accent = false});
  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.caption.copyWith(color: Colors.white70),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppText.money.copyWith(
              fontSize: 16,
              color: accent ? AppColors.primary : Colors.white,
            ),
          ),
        ),
      ],
    ),
  );
}
