import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/settings/user_form_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Pengguna: akun pemilik dan kasir (khusus pemilik).
class UsersPage extends ConsumerWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authProvider.select((s) => s.user?.id));
    return AsyncView(
      value: ref.watch(usersProvider),
      onRetry: () => ref.invalidate(usersProvider),
      builder: (data) {
        // Pemilik dulu, lalu nama.
        final users = [...data]
          ..sort(
            (a, b) => a.role == b.role
                ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
                : a.role == 'owner'
                ? -1
                : 1,
          );
        return PageBody(
          onRefresh: () => ref.refresh(usersProvider.future),
          children: [
            SplitRow(
              flex: const [3, 1],
              children: [
                const Text(
                  'Pemilik bisa melihat laporan dan mengubah data master; kasir mengurus sesi dan pembayaran.',
                  style: AppText.sub,
                ),
                AppButton(
                  'Tambah pengguna',
                  icon: Icons.person_add_alt_1_outlined,
                  expand: true,
                  onPressed: () => showSheet<void>(
                    context,
                    (_) => const UserFormSheet(null),
                  ),
                ),
              ],
            ),
            ResponsiveGrid(
              equalHeight: true,
              children: [
                for (final u in users) _UserCard(u, isMe: u.id == me),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard(this.user, {required this.isMe});
  final User user;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final owner = user.role == 'owner';
    return Opacity(
      opacity: user.isActive ? 1 : .7,
      child: AppCard(
        onTap: () => showSheet<void>(context, (_) => UserFormSheet(user)),
        child: Row(
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: owner
                  ? AppColors.primaryDark
                  : AppColors.charcoal,
              child: Text(
                user.name.isEmpty
                    ? '?'
                    : user.name.characters.first.toUpperCase(),
                style: AppText.h2.copyWith(color: Colors.white),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name, style: AppText.title),
                  Text(
                    '@${user.username} · ${user.lastLoginAt == null ? 'belum login' : 'login ${Fmt.ago(user.lastLoginAt!)}'}',
                    style: AppText.caption.copyWith(color: AppColors.sub),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(
                        owner ? 'Pemilik' : 'Kasir',
                        tone: owner ? Tone.primary : Tone.dark,
                      ),
                      if (isMe) const Pill('Anda', tone: Tone.info),
                      if (!owner && user.stationScope != 'all')
                        Pill(
                          scopeLabel[user.stationScope] ?? user.stationScope,
                          tone: Tone.info,
                        ),
                      if (!user.isActive)
                        const Pill('Nonaktif', tone: Tone.danger),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
