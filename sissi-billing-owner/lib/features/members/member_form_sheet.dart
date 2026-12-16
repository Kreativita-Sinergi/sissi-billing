import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/members/member_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// `saved` = null bila member dihapus.
typedef MemberFormResult = ({Member? saved});

/// Member baru, atau ubah [member]. Null bila dibatalkan.
Future<MemberFormResult?> showMemberForm(
  BuildContext context, [
  MemberDetail? member,
]) => showSheet<MemberFormResult>(context, (_) => _MemberForm(member));

class _MemberForm extends ConsumerStatefulWidget {
  const _MemberForm(this.member);
  final MemberDetail? member;

  @override
  ConsumerState<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends ConsumerState<_MemberForm> {
  late final MemberDetail? _m = widget.member;
  late String _name = _m?.name ?? '';
  late String _phone = _m?.phone ?? '';
  late String _code = _m?.code ?? '';
  late String _note = _m?.note ?? '';
  late bool _active = _m?.isActive ?? true;
  bool _saving = false;
  bool _deleting = false;

  Future<void> _save() async {
    if (_name.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    final api = ref.read(apiProvider);
    final body = {
      'name': _name.trim(),
      'phone': _phone.trim(),
      'code': _code.trim().toUpperCase(),
      'note': _note.trim(),
      'is_active': _active,
    };
    try {
      final data = _m == null
          ? await api.post('/members', body)
          : await api.put('/members/${_m.id}', body);
      final saved = Member.fromJson((data as Map).cast());
      Toast.success(
        _m == null ? 'Member ${saved.code} terdaftar' : 'Member diperbarui',
      );
      if (!mounted) return;
      refreshMembers(ref);
      Navigator.pop(context, (saved: saved));
    } on ApiException catch (e) {
      Toast.error('Gagal menyimpan', e.message);
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await confirm(
      context,
      title: 'Hapus member?',
      message: 'Hanya bisa bila saldonya Rp0.',
      danger: true,
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(apiProvider).delete('/members/${_m!.id}');
      Toast.success('Member dihapus');
      if (!mounted) return;
      // Rinciannya tidak dimuat ulang: member sudah tidak ada (404).
      ref.invalidate(membersProvider);
      Navigator.pop(context, (saved: null));
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _m;
    final canDelete = m != null && ref.watch(authProvider).isOwner;
    final hasBalance = m != null && m.balance != 0;
    return AppSheet(
      title: m == null ? 'Member baru' : 'Ubah ${m.name}',
      subtitle: m == null
          ? 'Daftarkan pelanggan tetap supaya bisa deposit saldo dan dapat bonus isi ulang.'
          : '${m.code} · terdaftar ${Fmt.date(m.createdAt)}',
      icon: m == null ? Icons.person_add_alt_rounded : Icons.edit_outlined,
      actions: [
        if (canDelete)
          AppButton(
            'Hapus',
            icon: Icons.delete_outline_rounded,
            kind: ButtonKind.dangerSoft,
            loading: _deleting,
            onPressed: hasBalance || _saving ? null : _delete,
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
          onPressed: _name.trim().isEmpty || _deleting ? null : _save,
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
              hint: 'Nama pelanggan',
              capitalization: TextCapitalization.words,
              autofocus: m == null,
              onChanged: (v) => setState(() => _name = v),
            ),
          ),
          Field(
            label: 'No. HP / WhatsApp',
            child: AppInput(
              initial: _phone,
              hint: '08…',
              keyboard: TextInputType.phone,
              onChanged: (v) => _phone = v,
            ),
          ),
          Field(
            label: 'Kode',
            hint: m == null ? 'Kosong = otomatis' : null,
            child: AppInput(
              initial: _code,
              hint: 'M0001',
              capitalization: TextCapitalization.characters,
              onChanged: (v) => _code = v,
            ),
          ),
          Field(
            label: 'Catatan',
            child: AppInput(
              initial: _note,
              hint: 'mis. suka main FIFA',
              capitalization: TextCapitalization.sentences,
              onChanged: (v) => _note = v,
            ),
          ),
          if (m != null)
            SwitchRow(
              title: 'Aktif',
              subtitle: 'Member nonaktif tidak muncul di pilihan member kasir.',
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          if (canDelete && hasBalance)
            Text(
              'Member hanya bisa dihapus bila saldonya Rp0 (sekarang ${Fmt.rupiah(m.balance)}).',
              style: AppText.caption,
            ),
        ],
      ),
    );
  }
}
