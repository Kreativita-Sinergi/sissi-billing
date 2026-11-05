import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/core/network/server_address.dart';
import 'package:sissi_billing_pc/core/platform/pc_native.dart';
import 'package:sissi_billing_pc/core/platform/pc_window.dart';
import 'package:sissi_billing_pc/core/storage/local_store.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_controller.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/ui/controllers/ui_state.dart';
import 'package:sissi_billing_pc/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_pc/shared/widgets/pc_widgets.dart';

// Bertahan selama aplikasi hidup, supaya menutup-buka layar admin tidak
// mengatur ulang hitungan salah PIN.
int _failedPins = 0;
DateTime? _pinBlockedUntil;

/// Pengaturan PC untuk pemilik/teknisi: dibuka dengan Ctrl+Shift+F12 (atau
/// ikon gerigi di panel) lalu PIN admin.
class AdminView extends ConsumerStatefulWidget {
  const AdminView({super.key});

  @override
  ConsumerState<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends ConsumerState<AdminView> {
  bool _authed = false;

  void _close() => ref.read(adminOpenProvider.notifier).set(open: false);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: _authed
                ? _Settings(onClose: _close)
                : _PinGate(
                    onClose: _close,
                    onSuccess: () => setState(() => _authed = true),
                  ),
          ),
        ),
      ),
    );
  }
}

class _PinGate extends ConsumerStatefulWidget {
  const _PinGate({required this.onClose, required this.onSuccess});
  final VoidCallback onClose;
  final VoidCallback onSuccess;

  @override
  ConsumerState<_PinGate> createState() => _PinGateState();
}

class _PinGateState extends ConsumerState<_PinGate> {
  final _pin = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _submit() {
    final blocked = _pinBlockedUntil;
    if (blocked != null && blocked.isAfter(DateTime.now())) {
      final s = blocked.difference(DateTime.now()).inSeconds + 1;
      setState(
        () => _error = 'Terlalu banyak salah. Coba lagi dalam $s detik.',
      );
      return;
    }
    if (_pin.text == ref.read(localStoreProvider).adminPin) {
      _failedPins = 0;
      _pinBlockedUntil = null;
      widget.onSuccess();
      return;
    }
    _failedPins++;
    _pin.clear();
    if (_failedPins >= AppConfig.pinMaxAttempts) {
      _failedPins = 0;
      _pinBlockedUntil = DateTime.now().add(AppConfig.pinCooldown);
      setState(
        () => _error =
            'PIN salah ${AppConfig.pinMaxAttempts}×. Tunggu ${AppConfig.pinCooldown.inSeconds} detik.',
      );
    } else {
      setState(() => _error = 'PIN salah.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandMark(size: 56),
          const SizedBox(height: 20),
          const Text(
            'Pengaturan admin',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Masukkan PIN admin PC.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 260,
            child: TextField(
              controller: _pin,
              autofocus: true,
              obscureText: true,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 8,
              style: const TextStyle(fontSize: 28, letterSpacing: 10),
              decoration: InputDecoration(counterText: '', errorText: _error),
              onSubmitted: (_) => _submit(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: widget.onClose,
                child: const Text('Batal'),
              ),
              const SizedBox(width: 12),
              FilledButton(onPressed: _submit, child: const Text('Masuk')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Settings extends ConsumerStatefulWidget {
  const _Settings({required this.onClose});
  final VoidCallback onClose;

  @override
  ConsumerState<_Settings> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<_Settings> {
  late final TextEditingController _server;
  final _newPin = TextEditingController();
  final _confirmPin = TextEditingController();
  String? _serverError;
  String? _pinMessage;
  bool _pinOk = false;

  @override
  void initState() {
    super.initState();
    final url = ref.read(localStoreProvider).serverUrl;
    _server = TextEditingController(
      text: url == null ? '' : displayServer(url),
    );
  }

  @override
  void dispose() {
    _server.dispose();
    _newPin.dispose();
    _confirmPin.dispose();
    super.dispose();
  }

  PcController get _pc => ref.read(pcControllerProvider.notifier);

  Future<void> _saveServer() async {
    final url = normalizeServerUrl(_server.text);
    if (url == null) {
      setState(() => _serverError = 'Alamat tidak sah. Contoh: 192.168.1.5');
      return;
    }
    setState(() => _serverError = null);
    if (url == ref.read(localStoreProvider).serverUrl) {
      await _pc.boot();
      return;
    }
    final ok = await _confirm(
      'Ganti server?',
      'PC akan mendaftar ulang ke ${displayServer(url)} dan menampilkan kode '
          'pairing baru. Pasangkan lagi dari aplikasi kasir.',
    );
    if (ok) await _pc.changeServer(url);
  }

  Future<void> _reRegister() async {
    final ok = await _confirm(
      'Daftar ulang PC?',
      'PC ini mendapat kode pairing baru dan harus dipasangkan lagi. '
          'Hapus perangkat lama di aplikasi kasir.',
    );
    if (ok) await _pc.reRegister();
  }

  Future<void> _savePin() async {
    final pin = _newPin.text;
    if (pin.length < 4) {
      setState(() {
        _pinOk = false;
        _pinMessage = 'PIN minimal 4 angka.';
      });
      return;
    }
    if (pin != _confirmPin.text) {
      setState(() {
        _pinOk = false;
        _pinMessage = 'Konfirmasi PIN tidak sama.';
      });
      return;
    }
    await ref.read(localStoreProvider).setAdminPin(pin);
    _newPin.clear();
    _confirmPin.clear();
    setState(() {
      _pinOk = true;
      _pinMessage = 'PIN admin diganti.';
    });
  }

  Future<void> _quit() async {
    final ok = await _confirm(
      'Keluar dari Sissi Billing?',
      'PC tidak terkunci lagi dan tidak bisa dikendalikan kasir sampai '
          'aplikasi dibuka kembali (atau Windows dinyalakan ulang).',
      danger: true,
    );
    if (!ok) return;
    await ref.read(pcNativeProvider).setKeyboardLock(locked: false);
    await PcWindow.quit();
  }

  Future<bool> _confirm(
    String title,
    String body, {
    bool danger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: danger
                ? FilledButton.styleFrom(backgroundColor: AppColors.ended)
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(pcControllerProvider);
    final device = view.device;
    final station = view.station;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Pengaturan PC',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton.icon(
              onPressed: widget.onClose,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Selesai'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _Section(
          title: 'Status',
          children: [
            _Info(
              'Koneksi',
              linkLabel(view.link),
              color: linkColor(view.link),
            ),
            if (view.error != null && view.link != LinkStatus.online)
              _Info('Kesalahan', view.error!, color: AppColors.ended),
            _Info(
              'Perangkat',
              device?.deviceName.isNotEmpty ?? false ? device!.deviceName : '—',
            ),
            _Info(
              'Stasiun',
              station == null
                  ? (view.pairCode == null
                        ? 'Belum dipasangkan'
                        : 'Belum dipasangkan · kode ${view.pairCode}')
                  : station.name,
            ),
            if (device?.businessName.isNotEmpty ?? false)
              _Info('Rental', device!.businessName),
            if (device?.deviceId.isNotEmpty ?? false)
              _Info('ID perangkat', device!.deviceId, mono: true),
            _Info(
              'Masa tenggang offline (argo)',
              '${device?.pcOfflineGraceMinutes ?? AppConfig.defaultOfflineGraceMinutes} menit',
            ),
            const _Info(
              'Mode kios',
              AppConfig.kiosk ? 'Aktif' : 'Mati (debug)',
            ),
          ],
        ),
        _Section(
          title: 'Server',
          children: [
            TextField(
              controller: _server,
              decoration: InputDecoration(
                labelText: 'Alamat server',
                hintText: '192.168.1.5 atau apibilling.sissi.id',
                errorText: _serverError,
              ),
              onSubmitted: (_) => _saveServer(),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton(
                  onPressed: _saveServer,
                  child: const Text('Simpan & sambung ulang'),
                ),
                OutlinedButton(
                  onPressed: _reRegister,
                  child: const Text('Daftar ulang (kode baru)'),
                ),
              ],
            ),
          ],
        ),
        _Section(
          title: 'PIN admin',
          children: [
            Row(
              children: [
                Expanded(child: _pinField(_newPin, 'PIN baru')),
                const SizedBox(width: 10),
                Expanded(child: _pinField(_confirmPin, 'Ulangi PIN')),
                const SizedBox(width: 10),
                OutlinedButton(onPressed: _savePin, child: const Text('Ganti')),
              ],
            ),
            if (_pinMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _pinMessage!,
                  style: TextStyle(
                    color: _pinOk ? AppColors.running : AppColors.ended,
                  ),
                ),
              ),
          ],
        ),
        _Section(
          title: 'Aplikasi',
          children: [
            const Text(
              'Keluar hanya untuk perawatan. Aplikasi menyala lagi otomatis '
              'saat Windows login.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _quit,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ended,
                  side: const BorderSide(color: AppColors.ended),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Keluar aplikasi'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _pinField(TextEditingController c, String label) => TextField(
    controller: c,
    obscureText: true,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    maxLength: 8,
    decoration: InputDecoration(labelText: label, counterText: ''),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textFaint,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value, {this.color, this.mono = false});
  final String label;
  final String value;
  final Color? color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 210,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: color ?? AppColors.text,
                fontSize: mono ? 13 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
