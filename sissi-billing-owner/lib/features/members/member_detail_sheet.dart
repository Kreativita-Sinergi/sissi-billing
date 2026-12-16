import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/members/member_balance_sheets.dart';
import 'package:sissi_billing_owner/features/members/member_form_sheet.dart';
import 'package:sissi_billing_owner/features/members/member_time_sheets.dart';
import 'package:sissi_billing_owner/features/members/member_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Rincian member: saldo, aksi, dan riwayat mutasi.
Future<void> showMemberDetail(BuildContext context, String id) =>
    showSheet<void>(context, (_) => _MemberDetail(id));

class _MemberDetail extends ConsumerStatefulWidget {
  const _MemberDetail(this.id);
  final String id;

  @override
  ConsumerState<_MemberDetail> createState() => _MemberDetailState();
}

class _MemberDetailState extends ConsumerState<_MemberDetail> {
  String _tab = 'balance';

  Future<void> _edit(MemberDetail m) async {
    final res = await showMemberForm(context, m);
    if (res != null && res.saved == null && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(memberDetailProvider(widget.id));
    final m = value.value;
    return AppSheet(
      title: m?.name ?? 'Member',
      subtitle: m == null
          ? null
          : [m.code, if (m.phone.isNotEmpty) m.phone].join(' · '),
      icon: Icons.person_outline_rounded,
      actions: [
        if (m != null) ...[
          AppButton(
            'Beli waktu',
            icon: Icons.hourglass_bottom_rounded,
            kind: ButtonKind.outline,
            onPressed: () => showBuyTime(context, m),
          ),
          AppButton(
            'Isi ulang',
            icon: Icons.add_rounded,
            onPressed: () => showTopup(context, m),
          ),
        ],
      ],
      child: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(memberDetailProvider(widget.id)),
        builder: _body,
      ),
    );
  }

  Widget _body(MemberDetail m) {
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    final loyalty = ref.watch(settingsProvider).value?.loyaltyEnabled ?? false;
    final points = ref.watch(memberPointsProvider(widget.id)).value ?? const [];
    Widget action(String label, IconData icon, VoidCallback onTap) => AppButton(
      label,
      icon: icon,
      small: true,
      kind: ButtonKind.outline,
      onPressed: onTap,
    );
    final rows = switch (_tab) {
      'time' => [
        for (final l in m.timeLedger)
          _LedgerRow(
            icon: Icons.hourglass_bottom_rounded,
            tone: l.deltaMinutes >= 0 ? Tone.success : Tone.primary,
            title: l.note.isEmpty ? timeKindLabel(l.kind) : l.note,
            meta: [
              timeKindLabel(l.kind),
              Fmt.dateTime(l.createdAt),
              if (l.userName.isNotEmpty) l.userName,
            ],
            value:
                '${l.deltaMinutes >= 0 ? '+' : '-'}${Fmt.minutes(l.deltaMinutes.abs())}',
            after: 'sisa ${Fmt.minutes(l.balanceAfter)}',
          ),
      ],
      'points' => [
        for (final p in points)
          _LedgerRow(
            icon: Icons.star_outline_rounded,
            tone: p.delta >= 0 ? Tone.purple : Tone.warning,
            title: p.note.isEmpty ? p.kind : p.note,
            meta: [
              Fmt.dateTime(p.createdAt),
              if (p.userName.isNotEmpty) p.userName,
            ],
            value: '${p.delta >= 0 ? '+' : ''}${Fmt.number(p.delta)} pt',
            after: 'sisa ${Fmt.number(p.balanceAfter)} pt',
          ),
      ],
      _ => [
        for (final l in m.ledger)
          _LedgerRow(
            icon: l.amount >= 0
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            tone: l.amount >= 0 ? Tone.success : Tone.danger,
            title: l.note.isEmpty ? ledgerTypeLabel(l.type) : l.note,
            meta: [
              Fmt.dateTime(l.createdAt),
              if (l.userName.isNotEmpty) l.userName,
              if (l.type == 'topup' && l.paymentMethod.isNotEmpty)
                Fmt.paymentMethod(l.paymentMethod),
            ],
            value: '${l.amount >= 0 ? '+' : '-'}${Fmt.rupiah(l.amount.abs())}',
            after: 'saldo ${Fmt.rupiah(l.balanceAfter)}',
          ),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        _BalanceCard(m),
        if (m.note.isNotEmpty) NoticeBox(m.note, tone: Tone.neutral),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            action('Ubah data', Icons.edit_outlined, () => _edit(m)),
            if (owner) ...[
              action(
                'Koreksi saldo',
                Icons.tune_rounded,
                () => showAdjustBalance(context, m),
              ),
              action(
                'Koreksi waktu',
                Icons.tune_rounded,
                () => showAdjustTime(context, m),
              ),
            ],
            if (loyalty && m.loyaltyPoints > 0)
              action(
                'Tukar poin',
                Icons.card_giftcard_rounded,
                () => showRedeemPoints(context, m),
              ),
          ],
        ),
        Segmented(
          value: _tab,
          options: {
            'balance': 'Saldo (${m.ledger.length})',
            'time': 'Waktu (${m.timeLedger.length})',
            'points': 'Poin (${points.length})',
          },
          onChanged: (v) => setState(() => _tab = v),
        ),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(switch (_tab) {
                'time' => 'Belum ada mutasi saldo waktu.',
                'points' => 'Belum ada mutasi poin loyalitas.',
                _ => 'Belum ada mutasi saldo.',
              }, style: AppText.sub),
            ),
          )
        else
          Column(
            children: [
              for (final (i, r) in rows.indexed) ...[
                if (i > 0) const Divider(),
                r,
              ],
            ],
          ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard(this.m);
  final MemberDetail m;

  @override
  Widget build(BuildContext context) {
    Widget stat(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption.copyWith(color: Colors.white70)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppText.money.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.charcoal, AppColors.charcoalDeep],
        ),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Saldo',
                  style: AppText.sub.copyWith(color: Colors.white70),
                ),
              ),
              if (!m.isActive) const Pill('Nonaktif', tone: Tone.danger),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              Fmt.rupiah(m.balance),
              style: AppText.moneyBig.copyWith(
                fontSize: 30,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            'Member sejak ${Fmt.date(m.createdAt)}${m.lastVisit == null ? '' : ' · terakhir datang ${Fmt.ago(m.lastVisit!)}'}',
            style: AppText.caption.copyWith(color: Colors.white60),
          ),
          const SizedBox(height: 14),
          Row(
            spacing: 10,
            children: [
              stat('Saldo waktu', Fmt.minutes(m.timeMinutes)),
              stat('Poin', '${Fmt.number(m.loyaltyPoints)} pt'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            spacing: 10,
            children: [
              stat('Kunjungan', Fmt.number(m.visits)),
              stat('Belanja', Fmt.rupiahCompact(m.totalSpent)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.icon,
    required this.tone,
    required this.title,
    required this.meta,
    required this.value,
    required this.after,
  });
  final IconData icon;
  final Tone tone;
  final String title;
  final List<String> meta;
  final String value;
  final String after;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        IconTile(icon, tone: tone, size: 34),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.bold.copyWith(fontSize: 13),
              ),
              Text(
                meta.join(' · '),
                style: AppText.caption.copyWith(color: AppColors.sub),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(value, style: AppText.money.copyWith(color: tone.fg)),
            Text(after, style: AppText.caption),
          ],
        ),
      ],
    ),
  );
}
