import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/app/router.dart';
import 'package:sissi_billing_tv/core/theme/app_theme.dart';
import 'package:sissi_billing_tv/core/update/update_prompt.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/session_watcher.dart';
import 'package:sissi_billing_tv/features/alerts/views/widgets/alerts_host.dart';
import 'package:sissi_billing_tv/features/system/controllers/system_controller.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_canvas.dart';

class SissiTvApp extends ConsumerWidget {
  const SissiTvApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Efek latar (wakelock, foreground service, pengawas waktu) hidup
    // sepanjang aplikasi.
    ref
      ..watch(systemEffectsProvider)
      ..watch(sessionWatcherProvider);
    return MaterialApp.router(
      title: 'Sissi Billing',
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
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => TvCanvas(
        child: AlertsHost(
          child: UpdatePrompt(child: child ?? const SizedBox()),
        ),
      ),
    );
  }
}
