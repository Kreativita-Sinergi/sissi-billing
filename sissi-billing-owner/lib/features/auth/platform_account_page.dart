import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';

/// Akun tim Sissi bukan pemilik rental: halaman adminnya hanya ada di web.
class PlatformAccountPage extends ConsumerWidget {
  const PlatformAccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      child: Center(
        child: EmptyState(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Ini akun Admin Sissi',
          message:
              'Aplikasi ini khusus untuk rental. Buka billing.sissi.id di browser untuk halaman admin.',
          action: AppButton(
            'Keluar',
            onPressed: () => ref.read(authProvider.notifier).signOut(),
            kind: ButtonKind.outline,
          ),
        ),
      ),
    ),
  );
}
