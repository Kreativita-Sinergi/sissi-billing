import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/network/server_address.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Server bisa dihubungi atau tidak (`GET /health`).
Future<bool> serverReachable(String url) async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 6),
    ),
  );
  try {
    await dio.get<dynamic>('$url/health');
    return true;
  } on DioException {
    return false;
  } finally {
    dio.close();
  }
}

final FutureProvider<bool> _serverUpProvider = FutureProvider.autoDispose<bool>(
  (ref) => serverReachable(ref.watch(authProvider.select((s) => s.serverUrl))),
);

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = _user.text.trim();
    if (user.isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Isi email atau username, dan password.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ref.read(apiProvider).post('/auth/login', {
        'username': user,
        'password': _pass.text,
      });
      if (!mounted) return;
      await ref
          .read(authProvider.notifier)
          .signIn(LoginResponse.fromJson((data as Map).cast()));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.status == 429
            ? 'Terlalu banyak percobaan. Tunggu 5 menit lalu coba lagi.'
            : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = ref.watch(authProvider.select((s) => s.serverUrl));
    final down = ref.watch(_serverUpProvider).value == false;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrandLogo(height: 40),
                    const SizedBox(height: 32),
                    Text(
                      'Masuk ke Sissi Billing',
                      style: AppText.h1.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pantau rental Anda dari mana saja: stasiun, sesi main, pembayaran, dan laporan.',
                      style: AppText.sub,
                    ),
                    const SizedBox(height: 24),
                    if (down) ...[
                      const NoticeBox(
                        'Server billing belum terjangkau. Periksa koneksi internet.',
                        tone: Tone.warning,
                        icon: Icons.wifi_off_rounded,
                      ),
                      const SizedBox(height: 14),
                    ],
                    AppInput(
                      controller: _user,
                      icon: Icons.person_outline_rounded,
                      hint: 'Email atau username',
                      keyboard: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    AppInput(
                      controller: _pass,
                      icon: Icons.lock_outline_rounded,
                      hint: 'Password',
                      obscure: _obscure,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      suffix: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        tooltip: _obscure
                            ? 'Tampilkan password'
                            : 'Sembunyikan password',
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      NoticeBox(
                        _error!,
                        tone: Tone.danger,
                        icon: Icons.error_outline_rounded,
                      ),
                    ],
                    const SizedBox(height: 20),
                    AppButton(
                      'Masuk',
                      onPressed: _submit,
                      loading: _loading,
                      expand: true,
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () => context.go('/daftar'),
                        child: const Text.rich(
                          TextSpan(
                            text: 'Belum punya akun? ',
                            style: AppText.sub,
                            children: [
                              TextSpan(
                                text: 'Daftar gratis',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => showSheet<void>(
                          context,
                          (_) => _ServerSheet(server),
                        ),
                        icon: const Icon(
                          Icons.dns_outlined,
                          size: 16,
                          color: AppColors.muted,
                        ),
                        label: Text(
                          isDefaultServer(server)
                              ? 'Server internet · Ganti'
                              : '${displayServer(server)} · Ganti',
                          style: AppText.caption,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rental dengan server lokal (PC di rental) memakai alamat IP-nya.
class _ServerSheet extends ConsumerStatefulWidget {
  const _ServerSheet(this.current);
  final String current;

  @override
  ConsumerState<_ServerSheet> createState() => _ServerSheetState();
}

class _ServerSheetState extends ConsumerState<_ServerSheet> {
  late bool _local = !isDefaultServer(widget.current);
  late String _address = isDefaultServer(widget.current)
      ? ''
      : displayServer(widget.current);
  String? _error;
  bool _loading = false;

  Future<void> _save() async {
    final auth = ref.read(authProvider.notifier);
    if (!_local) {
      await auth.setServer(null);
      if (mounted) Navigator.pop(context);
      return;
    }
    final url = normalizeServerUrl(_address);
    if (url == null) {
      setState(() => _error = 'Alamat belum benar, contoh: 192.168.1.5');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final ok = await serverReachable(url);
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _loading = false;
        _error =
            'Server tidak menjawab. Pastikan HP memakai WiFi rental yang sama dan PC server menyala.';
      });
      return;
    }
    await auth.setServer(url);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: 'Pilih server',
    subtitle: 'Pakai server yang sama dengan kasir di rental Anda.',
    icon: Icons.dns_outlined,
    actions: [AppButton('Simpan', onPressed: _save, loading: _loading)],
    child: Column(
      spacing: 14,
      children: [
        Segmented(
          value: _local,
          options: const {false: 'Internet', true: 'Server lokal'},
          onChanged: (v) => setState(() => _local = v),
        ),
        if (_local)
          Field(
            label: 'Alamat PC server',
            hint:
                'Lihat di ikon Sissi Billing di PC server. Hanya bisa dipakai di WiFi rental.',
            error: _error,
            child: AppInput(
              initial: _address,
              hint: '192.168.1.5',
              keyboard: TextInputType.url,
              onChanged: (v) => _address = v,
            ),
          )
        else
          const NoticeBox(
            'Rental yang kasirnya dibuka di billing.sissi.id memakai server ini.',
          ),
      ],
    ),
  );
}
