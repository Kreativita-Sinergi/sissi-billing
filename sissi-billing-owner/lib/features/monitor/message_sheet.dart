import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_actions.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

const _quick = [
  'Pesanan sedang diantar 🍜',
  'Waktu hampir habis, mau tambah?',
  'Mohon jaga stik ya 🙏',
  'Silakan ke kasir',
];

/// Pesan yang muncul sebagai banner di layar TV / PC stasiun.
class MessageSheet extends ConsumerStatefulWidget {
  const MessageSheet({required this.title, required this.device, super.key});
  final String title;
  final DeviceBrief device;

  @override
  ConsumerState<MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends ConsumerState<MessageSheet> {
  final _text = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _loading = true);
    final ok = await ref
        .read(monitorActionsProvider.notifier)
        .message(widget.device.id, _text.text.trim());
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AppSheet(
    title: 'Pesan ke ${widget.title}',
    subtitle: 'Muncul sebagai banner di layarnya',
    icon: Icons.chat_outlined,
    actions: [
      AppButton(
        'Kirim',
        loading: _loading,
        onPressed: _text.text.trim().isEmpty ? null : _send,
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        AppInput(
          controller: _text,
          hint: 'Tulis pesan…',
          maxLines: 2,
          maxLength: 200,
          onChanged: (_) => setState(() {}),
        ),
        Text('${_text.text.length}/200', style: AppText.caption),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _quick)
                ChoiceTag(
                  t,
                  selected: _text.text == t,
                  onTap: () => setState(() => _text.text = t),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
