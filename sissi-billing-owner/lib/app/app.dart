import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/app/router.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/update_prompt.dart';

/// Akar aplikasi. Ganti akun → [ProviderScope] dipasang ulang dari nol, jadi
/// tidak ada data akun lama yang tersisa.
class OwnerApp extends StatefulWidget {
  const OwnerApp({required this.store, this.api, super.key});
  final LocalStore store;

  /// Klien tiruan untuk tes.
  final Api? api;

  @override
  State<OwnerApp> createState() => _OwnerAppState();
}

class _OwnerAppState extends State<OwnerApp> {
  Key _session = UniqueKey();

  @override
  Widget build(BuildContext context) => ProviderScope(
    key: _session,
    // Galat langsung ditampilkan dengan tombol "Coba lagi".
    retry: (_, _) => null,
    overrides: [
      localStoreProvider.overrideWithValue(widget.store),
      sessionResetProvider.overrideWithValue(() {
        if (mounted) setState(() => _session = UniqueKey());
      }),
      if (widget.api != null) apiProvider.overrideWithValue(widget.api!),
    ],
    child: const _App(),
  );
}

class _App extends ConsumerWidget {
  const _App();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Sissi Billing',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    routerConfig: ref.watch(routerProvider),
    builder: (_, child) =>
        ToastHost(child: UpdatePrompt(child: child ?? const SizedBox())),
  );
}
