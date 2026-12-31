import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/members/kpi_highlight.dart';
import 'package:sissi_billing_owner/features/members/member_detail_sheet.dart';
import 'package:sissi_billing_owner/features/members/member_form_sheet.dart';
import 'package:sissi_billing_owner/features/members/member_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class MembersPage extends ConsumerStatefulWidget {
  const MembersPage({super.key});

  @override
  ConsumerState<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends ConsumerState<MembersPage> {
  String _q = '';
  MemberSort _sort = MemberSort.name;

  Future<void> _create() async {
    final m = (await showMemberForm(context))?.saved;
    if (m != null && mounted) await showMemberDetail(context, m.id);
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(membersProvider);
    if (!value.hasValue) {
      return PageBody(
        children: [
          if (value.hasError)
            ErrorState(
              message: errorMessage(value.error),
              onRetry: () => ref.invalidate(membersProvider),
            )
          else
            const LoadingState(),
        ],
      );
    }
    final all = value.requireValue;
    final members = filterMembers(all, _q, _sort);
    final monthAgo = DateTime.now().subtract(const Duration(days: 30));
    final recent = all
        .where((m) => m.lastVisit?.isAfter(monthAgo) ?? false)
        .length;
    final withBalance = all.where((m) => m.balance > 0).length;
    final withTime = all.where((m) => m.timeMinutes > 0).length;
    final create = AppButton(
      'Member baru',
      icon: Icons.person_add_alt_rounded,
      expand: true,
      onPressed: _create,
    );
    return PageBody(
      spacing: 12,
      onRefresh: () => ref.refresh(membersProvider.future),
      children: [
        SplitRow(
          gap: 12,
          stretch: true,
          children: [
            KpiHighlight(
              label: 'Saldo member beredar',
              value: Fmt.rupiah(all.fold(0, (a, m) => a + m.balance)),
              icon: Icons.account_balance_wallet_outlined,
              hint: 'Uang titipan pelanggan · $withBalance member punya saldo',
            ),
            EqualRow(
              children: [
                StatCard(
                  label: 'Saldo waktu',
                  value: Fmt.minutes(all.fold(0, (a, m) => a + m.timeMinutes)),
                  icon: Icons.hourglass_bottom_rounded,
                  hint: '$withTime member punya sisa',
                ),
                StatCard(
                  label: 'Member',
                  value: Fmt.number(all.length),
                  icon: Icons.groups_outlined,
                  tone: Tone.info,
                  hint: '$recent datang 30 hari terakhir',
                ),
              ],
            ),
          ],
        ),
        SplitRow(
          gap: 12,
          flex: const [1, 3],
          reverse: true,
          children: [
            create,
            AppInput(
              icon: Icons.search_rounded,
              hint: 'Cari nama, kode, atau no. HP…',
              onChanged: (v) => setState(() => _q = v),
            ),
          ],
        ),
        ChipRow(
          children: [
            for (final s in MemberSort.values)
              ChoiceTag(
                s.label,
                selected: s == _sort,
                onTap: () => setState(() => _sort = s),
              ),
          ],
        ),
        if (_q.trim().isNotEmpty)
          Text(
            '${members.length} dari ${all.length} member',
            style: AppText.sub,
          ),
        if (members.isEmpty)
          AppCard(
            child: EmptyState(
              icon: Icons.groups_outlined,
              title: all.isEmpty
                  ? 'Belum ada member'
                  : 'Member tidak ditemukan',
              message: all.isEmpty
                  ? 'Daftarkan pelanggan tetap supaya bisa deposit saldo dan dapat bonus isi ulang.'
                  : 'Tidak ada member yang cocok dengan "$_q".',
            ),
          ),
        ResponsiveGrid(
          equalHeight: true,
          children: [
            for (final m in members)
              _MemberCard(
                m,
                key: ValueKey(m.id),
                onTap: () => unawaited(showMemberDetail(context, m.id)),
              ),
          ],
        ),
      ],
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard(this.m, {required this.onTap, super.key});
  final Member m;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: m.isActive ? 1 : .65,
    child: AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: m.isActive
                ? AppColors.primaryDark
                : AppColors.muted,
            child: Text(
              m.name.trim().isEmpty
                  ? '?'
                  : m.name.trim().characters.first.toUpperCase(),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                Text(
                  [
                    m.code,
                    if (!m.isActive) 'Nonaktif',
                    '${Fmt.number(m.visits)} kunjungan',
                    Fmt.rupiahCompact(m.totalSpent),
                    if (m.lastVisit != null) Fmt.ago(m.lastVisit!),
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(color: AppColors.sub),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Fmt.rupiah(m.balance),
                style: AppText.money.copyWith(
                  fontSize: 15,
                  color: m.balance > 0
                      ? AppColors.primaryDark
                      : AppColors.muted,
                ),
              ),
              if (m.timeMinutes > 0)
                Text(
                  Fmt.minutes(m.timeMinutes),
                  style: AppText.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.info,
                  ),
                ),
              if (m.loyaltyPoints > 0)
                Text(
                  '${Fmt.number(m.loyaltyPoints)} poin',
                  style: AppText.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.purple,
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
