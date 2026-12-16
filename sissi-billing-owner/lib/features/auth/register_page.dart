import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/contact.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/features/auth/register_form.dart';
import 'package:sissi_billing_owner/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _form = <String, String>{};
  bool _submitted = false;
  bool _obscure = true;
  bool _loading = false;
  ({String message, String? field})? _serverError;

  Future<void> _submit(int trialDays) async {
    setState(() {
      _submitted = true;
      _serverError = null;
    });
    if (validateRegister(_form).isNotEmpty) return;
    setState(() => _loading = true);
    try {
      final data = await ref.read(apiProvider).post('/auth/register', {
        'business_name': _form['business_name']!.trim(),
        'name': _form['name']!.trim(),
        'email': _form['email']!.trim().toLowerCase(),
        'phone': normalizePhone(_form['phone']!),
        'password': _form['password'],
      });
      if (!mounted) return;
      Toast.success(
        'Selamat datang di Sissi Billing!',
        'Masa coba gratis $trialDays hari sudah dimulai.',
      );
      await ref
          .read(authProvider.notifier)
          .signIn(LoginResponse.fromJson((data as Map).cast()));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _serverError = registerError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = ref.watch(publicConfigProvider).value?.trialDays ?? 0;
    final trial = days > 0 && days <= 365 ? days : 14;
    final errors = _submitted
        ? validateRegister(_form)
        : const <String, String>{};

    Widget field(
      String key,
      String label,
      IconData icon, {
      String? hint,
      String? placeholder,
      TextInputType? keyboard,
      bool secret = false,
      String? autofill,
      TextCapitalization capitalization = TextCapitalization.none,
    }) => Field(
      label: label,
      hint: hint,
      error:
          errors[key] ??
          (_serverError?.field == key ? _serverError!.message : null),
      child: AppInput(
        icon: icon,
        hint: placeholder,
        keyboard: keyboard,
        obscure: secret && _obscure,
        capitalization: capitalization,
        autofillHints: [?autofill],
        textInputAction: key == 'confirm'
            ? TextInputAction.done
            : TextInputAction.next,
        onChanged: (v) => setState(() {
          _form[key] = v;
          if (_serverError?.field == key) _serverError = null;
        }),
        suffix: key == 'password'
            ? IconButton(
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
              )
            : null,
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => context.go('/masuk'),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    const BrandLogo(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daftar gratis',
                          style: AppText.h1.copyWith(fontSize: 26),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Coba semua fitur Sissi Billing selama $trial hari. Tanpa kartu kredit.',
                          style: AppText.sub,
                        ),
                      ],
                    ),
                    field(
                      'business_name',
                      'Nama rental',
                      Icons.storefront_outlined,
                      placeholder: 'mis. Sissi Game Center',
                      hint: 'Tampil di struk dan layar TV. Bisa diubah nanti.',
                      capitalization: TextCapitalization.words,
                    ),
                    field(
                      'name',
                      'Nama pemilik',
                      Icons.person_outline_rounded,
                      placeholder: 'Nama lengkap',
                      autofill: AutofillHints.name,
                      capitalization: TextCapitalization.words,
                    ),
                    field(
                      'email',
                      'Email',
                      Icons.mail_outline_rounded,
                      placeholder: 'nama@email.com',
                      hint: 'Dipakai untuk masuk.',
                      keyboard: TextInputType.emailAddress,
                      autofill: AutofillHints.email,
                    ),
                    field(
                      'phone',
                      'No. HP (WhatsApp)',
                      Icons.phone_outlined,
                      placeholder: '0812 3456 7890',
                      keyboard: TextInputType.phone,
                      autofill: AutofillHints.telephoneNumber,
                    ),
                    field(
                      'password',
                      'Password',
                      Icons.lock_outline_rounded,
                      hint: 'Minimal $passwordMin karakter.',
                      secret: true,
                      autofill: AutofillHints.newPassword,
                    ),
                    field(
                      'confirm',
                      'Konfirmasi password',
                      Icons.verified_user_outlined,
                      secret: true,
                    ),
                    if (_serverError != null && _serverError!.field == null)
                      NoticeBox(
                        _serverError!.message,
                        tone: Tone.danger,
                        icon: Icons.error_outline_rounded,
                      ),
                    AppButton(
                      _loading
                          ? 'Menyiapkan rental Anda…'
                          : 'Daftar & mulai coba gratis',
                      onPressed: () => _submit(trial),
                      loading: _loading,
                      expand: true,
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () => context.go('/masuk'),
                        child: const Text.rich(
                          TextSpan(
                            text: 'Sudah punya akun? ',
                            style: AppText.sub,
                            children: [
                              TextSpan(
                                text: 'Masuk',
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
