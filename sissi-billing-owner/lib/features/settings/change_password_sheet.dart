import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Ganti password. [forced] = setelah login dengan password bawaan/sementara
/// (tidak bisa ditutup).
Future<void> showChangePassword(BuildContext context, {bool forced = false}) =>
    showSheet<void>(
      context,
      (_) => _ChangePassword(forced: forced),
      dismissible: !forced,
    );

class _ChangePassword extends ConsumerStatefulWidget {
  const _ChangePassword({required this.forced});
  final bool forced;

  @override
  ConsumerState<_ChangePassword> createState() => _ChangePasswordState();
}

class _ChangePasswordState extends ConsumerState<_ChangePassword> {
  String _old = '';
  String _new = '';
  String _confirm = '';
  String? _error;
  bool _loading = false;

  Future<void> _save() async {
    final problem = _new.length < 6
        ? 'Password baru minimal 6 karakter'
        : _new != _confirm
        ? 'Konfirmasi password tidak sama'
        : null;
    setState(() {
      _error = problem;
      _loading = problem == null;
    });
    if (problem != null) return;
    try {
      await ref.read(apiProvider).post('/auth/change-password', {
        'old_password': _old,
        'new_password': _new,
      });
      Toast.success(
        'Password diganti',
        'Pakai password baru saat login berikutnya.',
      );
      if (!mounted) return;
      ref.read(authProvider.notifier).clearMustChange();
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: widget.forced ? 'Ganti password dulu' : 'Ganti password',
    subtitle: widget.forced
        ? 'Password bawaan atau sementara (dari tim Sissi) harus diganti dengan password Anda sendiri'
        : null,
    icon: Icons.key_rounded,
    tone: widget.forced ? Tone.danger : Tone.primary,
    closable: !widget.forced,
    actions: [
      if (widget.forced)
        AppButton(
          'Keluar',
          kind: ButtonKind.outline,
          onPressed: () => ref.read(authProvider.notifier).signOut(),
        )
      else
        AppButton(
          'Batal',
          kind: ButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
      AppButton('Simpan', onPressed: _save, loading: _loading),
    ],
    child: Column(
      spacing: 14,
      children: [
        Field(
          label: 'Password lama',
          child: AppInput(
            obscure: true,
            onChanged: (v) => _old = v,
            textInputAction: TextInputAction.next,
          ),
        ),
        Field(
          label: 'Password baru',
          hint: 'Minimal 6 karakter, jangan 123456 / admin123',
          child: AppInput(
            obscure: true,
            onChanged: (v) => _new = v,
            textInputAction: TextInputAction.next,
          ),
        ),
        Field(
          label: 'Ulangi password baru',
          error: _error,
          child: AppInput(
            obscure: true,
            onChanged: (v) => _confirm = v,
            onSubmitted: (_) => _save(),
          ),
        ),
      ],
    ),
  );
}
