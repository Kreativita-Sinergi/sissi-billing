import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/features/devices/device_data.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

const _quick = [
  'Pesanan sedang diantar 🍜',
  'Waktu hampir habis, mau tambah?',
  'Mohon jaga stik ya 🙏',
  'Silakan ke kasir',
];

/// Kirim pesan yang muncul sebagai banner di layar TV / PC.
class MessageSheet extends StatefulWidget {
  const MessageSheet({required this.device, super.key});
  final Device device;

  @override
  State<MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState extends State<MessageSheet> {
  final text = TextEditingController();
  bool loading = false;

  String get noun => widget.device.kind == 'pc' ? 'PC' : 'TV';

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> send() async {
    setState(() => loading = true);
    final ok = await runDevice(
      context,
      (api) => api.post('/devices/${widget.device.id}/message', {
        'text': text.text.trim(),
      }),
      'Pesan terkirim ke $noun',
    );
    if (!mounted) return;
    setState(() => loading = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    return AppSheet(
      title: 'Pesan ke ${d.stationName.isEmpty ? d.name : d.stationName}',
      subtitle: 'Muncul sebagai banner di layar $noun',
      icon: Icons.chat_outlined,
      actions: [
        AppButton(
          'Batal',
          kind: ButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(
          'Kirim',
          loading: loading,
          onPressed: text.text.trim().isEmpty ? null : send,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          AppInput(
            controller: text,
            autofocus: true,
            maxLines: 2,
            maxLength: 200,
            hint: 'Tulis pesan…',
            capitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _quick)
                ChoiceTag(
                  t,
                  selected: text.text == t,
                  onTap: () => setState(() => text.text = t),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
