import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

final usersProvider = FutureProvider.autoDispose<List<User>>((ref) {
  ref.cacheFor();
  return ref.watch(apiProvider).list('/users', User.fromJson);
});

/// Tambah ([user] null) atau ubah pengguna.
class UserFormSheet extends ConsumerStatefulWidget {
  const UserFormSheet(this.user, {super.key});
  final User? user;

  @override
  ConsumerState<UserFormSheet> createState() => _UserFormSheetState();
}

class _UserFormSheetState extends ConsumerState<UserFormSheet> {
  late final _user = widget.user;
  late final _me = ref.read(authProvider).user;
  late final bool _isMe = _user != null && _user.id == _me?.id;
  late final _username = TextEditingController(text: _user?.username ?? '');
  late String _name = _user?.name ?? '';
  late String _role = _user?.role ?? 'kasir';
  late String _scope = _user?.stationScope ?? 'all';
  late bool _active = _user?.isActive ?? true;
  String _password = '';
  String? _error;
  bool _saving = false;
  bool _deleting = false;

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.trim();
    final username = _username.text.trim();
    final problem = name.isEmpty || username.isEmpty
        ? 'Nama dan username wajib diisi'
        : (_user == null || _password.isNotEmpty) && _password.length < 6
        ? 'Password minimal 6 karakter'
        : null;
    setState(() {
      _error = problem;
      _saving = problem == null;
    });
    if (problem != null) return;
    final body = {
      'name': name,
      'username': username,
      'password': _password,
      'role': _role,
      'is_active': _active,
      'station_scope': _role == 'owner' ? 'all' : _scope,
    };
    try {
      final api = ref.read(apiProvider);
      final saved = _user == null
          ? await api.post('/users', body)
          : await api.put('/users/${_user.id}', body);
      Toast.success('Pengguna disimpan');
      if (!mounted) return;
      if (_isMe && saved is Map) {
        ref
            .read(authProvider.notifier)
            .updateMe(
              User.fromJson({
                ..._me!.toJson(),
                ...saved.cast<String, dynamic>(),
              }),
              ref.read(authProvider).tenant,
            );
      }
      ref.invalidate(usersProvider);
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _remove() async {
    final ok = await confirm(
      context,
      title: 'Hapus pengguna?',
      message: '${_user!.name} tidak bisa login lagi.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(apiProvider).delete('/users/${_user.id}');
      Toast.success('Pengguna dihapus');
      if (!mounted) return;
      ref.invalidate(usersProvider);
      Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = _user != null;
    return AppSheet(
      title: editing ? 'Ubah ${_user.name}' : 'Pengguna baru',
      icon: Icons.person_outline_rounded,
      actions: [
        if (editing && !_isMe)
          AppButton(
            'Hapus',
            kind: ButtonKind.dangerSoft,
            loading: _deleting,
            onPressed: _saving ? null : _remove,
          )
        else
          AppButton(
            'Batal',
            kind: ButtonKind.outline,
            onPressed: () => Navigator.pop(context),
          ),
        AppButton(
          'Simpan',
          loading: _saving,
          onPressed: _deleting ? null : _save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Field(
            label: 'Nama',
            child: AppInput(
              initial: _name,
              onChanged: (v) => _name = v,
              capitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
            ),
          ),
          Field(
            label: 'Username',
            child: AppInput(
              controller: _username,
              keyboard: TextInputType.visiblePassword,
              textInputAction: TextInputAction.next,
              onChanged: (v) {
                final clean = v.replaceAll(RegExp(r'\s'), '').toLowerCase();
                if (clean != v) {
                  _username.value = TextEditingValue(
                    text: clean,
                    selection: TextSelection.collapsed(offset: clean.length),
                  );
                }
              },
            ),
          ),
          Field(
            label: editing ? 'Password baru' : 'Password',
            hint: editing
                ? 'Kosongkan bila tidak diganti. Minimal 6 karakter.'
                : 'Minimal 6 karakter.',
            child: AppInput(obscure: true, onChanged: (v) => _password = v),
          ),
          Field(
            label: 'Peran',
            hint: _isMe
                ? 'Peran akun Anda sendiri tidak bisa diubah.'
                : _role == 'owner'
                ? 'Bisa melihat laporan dan mengubah data master.'
                : 'Mengurus sesi main dan pembayaran.',
            child: Opacity(
              opacity: _isMe ? .6 : 1,
              child: Segmented(
                value: _role,
                options: const {'kasir': 'Kasir', 'owner': 'Pemilik'},
                onChanged: (v) {
                  if (!_isMe) setState(() => _role = v);
                },
              ),
            ),
          ),
          if (_role == 'kasir')
            Field(
              label: 'Boleh mengatur',
              hint: switch (_scope) {
                'console' =>
                  'Kasir ini hanya melihat dan mengatur stasiun PlayStation.',
                'pc' => 'Kasir ini hanya melihat dan mengatur PC warnet.',
                _ => 'Kasir ini mengurus stasiun PlayStation dan PC warnet.',
              },
              child: Segmented(
                value: _scope,
                options: const {
                  'all': 'PS & PC',
                  'console': 'PlayStation',
                  'pc': 'PC warnet',
                },
                onChanged: (v) => setState(() => _scope = v),
              ),
            ),
          if (!_isMe)
            SwitchRow(
              title: 'Aktif',
              subtitle: 'Pengguna nonaktif tidak bisa login.',
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          if (_error != null)
            NoticeBox(
              _error!,
              tone: Tone.danger,
              icon: Icons.error_outline_rounded,
            ),
        ],
      ),
    );
  }
}
