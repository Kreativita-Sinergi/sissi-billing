import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/core/platform/pc_native.dart';
import 'package:sissi_billing_pc/core/platform/pc_window.dart';
import 'package:sissi_billing_pc/core/theme/app_theme.dart';
import 'package:sissi_billing_pc/features/device/models/lock_policy.dart';
import 'package:sissi_billing_pc/features/ui/controllers/ui_state.dart';
import 'package:sissi_billing_pc/features/ui/views/admin_view.dart';
import 'package:sissi_billing_pc/features/ui/views/lock_screen.dart';
import 'package:sissi_billing_pc/features/ui/views/mini_timer.dart';
import 'package:sissi_billing_pc/features/ui/views/session_panel.dart';
import 'package:window_manager/window_manager.dart';

class SissiPcApp extends ConsumerStatefulWidget {
  const SissiPcApp({super.key});

  @override
  ConsumerState<SissiPcApp> createState() => _SissiPcAppState();
}

class _SissiPcAppState extends ConsumerState<SissiPcApp> with WindowListener {
  @override
  void initState() {
    super.initState();
    // Bentuk jendela mengikuti keputusan kunci/panel/admin.
    ref.listenManual(
      windowModeProvider,
      (_, mode) => PcWindow.apply(mode),
      fireImmediately: true,
    );
    // Tombol keluar (Win, Alt+Tab, …) diblokir hanya selama terkunci.
    ref.listenManual(lockDecisionProvider.select((d) => d.locked), (
      _,
      locked,
    ) {
      if (locked) ref.read(panelOpenProvider.notifier).set(open: false);
      if (AppConfig.kiosk) {
        ref.read(pcNativeProvider).setKeyboardLock(locked: locked);
      }
    }, fireImmediately: true);
    if (AppConfig.kiosk) {
      unawaited(ref.read(pcNativeProvider).ensureAutoStart());
    }
    if (PcWindow.supported) windowManager.addListener(this);
  }

  @override
  void dispose() {
    if (PcWindow.supported) windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowBlur() {
    // Jendela lain (notifikasi, launcher game) merebut fokus saat terkunci.
    Future<void>.delayed(
      const Duration(milliseconds: 400),
      PcWindow.refocusLock,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sissi Billing PC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => CallbackShortcuts(
        bindings: {
          const SingleActivator(
            LogicalKeyboardKey.f12,
            control: true,
            shift: true,
          ): () =>
              ref.read(adminOpenProvider.notifier).set(open: true),
        },
        child: Focus(autofocus: true, child: child ?? const SizedBox()),
      ),
      home: const PcRoot(),
    );
  }
}

/// Memilih layar: admin → kunci/pairing → panel → timer mini.
class PcRoot extends ConsumerWidget {
  const PcRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(adminOpenProvider)) return const AdminView();
    final decision = ref.watch(lockDecisionProvider);
    if (decision.screen != PcScreen.unlocked) {
      return LockScreen(decision: decision);
    }
    return ref.watch(panelOpenProvider)
        ? const SessionPanel()
        : const MiniTimer();
  }
}
