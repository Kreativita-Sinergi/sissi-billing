import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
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

final branchesProvider = FutureProvider.autoDispose<BranchesSummary>((ref) {
  ref
    ..cacheFor()
    ..watch(refreshSignal('dashboard'));
  return ref
      .watch(apiProvider)
      .get('/branches/summary', BranchesSummary.fromJson);
});

/// Ringkasan semua cabang milik pemilik (Beranda & Laporan).
class BranchesCard extends ConsumerWidget {
  const BranchesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(branchesProvider).value;
    if (d == null) return const SizedBox.shrink();
    final multi = d.branches.length > 1;
    return SectionCard(
      title: d.groupName.isEmpty
          ? 'Ringkasan multi-cabang'
          : 'Multi-cabang · ${d.groupName}',
      subtitle: multi
          ? '${d.totalBranches} cabang · omzet hari ini ${Fmt.rupiah(d.revenueToday)}'
          : 'Punya lebih dari satu rental? Tautkan cabang untuk memantau semuanya di satu layar.',
      icon: Icons.storefront_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          for (final b in d.branches)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(b.name, style: AppText.bold)),
                      if (b.isCurrent && multi)
                        const Pill('Cabang ini', tone: Tone.primary),
                    ],
                  ),
                  const SizedBox(height: 4),
                  InfoRow(
                    'Okupansi',
                    '${b.stationsBusy + b.stationsEnded}/${b.stationsTotal} (${b.occupancyPercent.round()}%)',
                  ),
                  InfoRow(
                    'Omzet hari ini',
                    Fmt.rupiah(b.revenueToday),
                    color: AppColors.primaryDark,
                  ),
                  InfoRow('Sesi hari ini', Fmt.number(b.sessionsToday)),
                  InfoRow('Omzet 30 hari', Fmt.rupiah(b.revenue30d)),
                ],
              ),
            ),
          if (multi)
            InfoRow(
              'Omzet 30 hari semua cabang',
              Fmt.rupiah(d.revenue30d),
              bold: true,
            ),
          AppButton(
            'Tautkan cabang',
            icon: Icons.link_rounded,
            small: true,
            kind: ButtonKind.outline,
            onPressed: () =>
                showSheet<void>(context, (_) => _LinkBranch(d.groupName)),
          ),
        ],
      ),
    );
  }
}

class _LinkBranch extends ConsumerStatefulWidget {
  const _LinkBranch(this.groupName);
  final String groupName;

  @override
  ConsumerState<_LinkBranch> createState() => _LinkBranchState();
}

class _LinkBranchState extends ConsumerState<_LinkBranch> {
  late String _group = widget.groupName;
  String _username = '';
  String _password = '';
  bool _loading = false;

  Future<void> _link() async {
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiProvider).post('/branches/link', {
        'username': _username.trim(),
        'password': _password,
        'group_name': _group.trim(),
      });
      final res = BranchesSummary.fromJson((data as Map).cast());
      Toast.success(
        'Cabang berhasil ditautkan',
        '${res.totalBranches} cabang kini tergabung.',
      );
      if (!mounted) return;
      ref.invalidate(branchesProvider);
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal menautkan cabang', e.message);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: 'Tautkan cabang lain',
    subtitle:
        'Masukkan akun Pemilik di cabang lain milik Anda untuk verifikasi.',
    icon: Icons.storefront_outlined,
    actions: [
      AppButton(
        'Tautkan cabang',
        icon: Icons.link_rounded,
        loading: _loading,
        onPressed: _username.trim().isEmpty || _password.isEmpty ? null : _link,
      ),
    ],
    child: Column(
      spacing: 14,
      children: [
        Field(
          label: 'Nama grup cabang (opsional)',
          child: AppInput(
            initial: _group,
            hint: 'mis. Sissi Game Group',
            onChanged: (v) => _group = v,
          ),
        ),
        Field(
          label: 'Email / username pemilik cabang lain',
          child: AppInput(
            keyboard: TextInputType.emailAddress,
            onChanged: (v) => setState(() => _username = v),
          ),
        ),
        Field(
          label: 'Password pemilik cabang lain',
          child: AppInput(
            obscure: true,
            onChanged: (v) => setState(() => _password = v),
          ),
        ),
      ],
    ),
  );
}
