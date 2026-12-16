import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/sound.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Hidup selama login: menyalakan WebSocket (mati saat aplikasi di latar),
/// mengubah kejadian server jadi toast + bunyi, dan memuat ulang data halaman.
class RealtimeBridge extends ConsumerStatefulWidget {
  const RealtimeBridge({required this.child, super.key});
  final Widget child;

  @override
  ConsumerState<RealtimeBridge> createState() => _RealtimeBridgeState();
}

class _RealtimeBridgeState extends ConsumerState<RealtimeBridge>
    with WidgetsBindingObserver {
  late final Realtime _rt = ref.read(realtimeProvider.notifier);
  StreamSubscription<RealtimeEvent>? _sub;
  Timer? _me;
  bool _connectedOnce = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = _rt.events.listen(_onEvent);
    _me = Timer.periodic(
      const Duration(minutes: 30),
      (_) => unawaited(_syncMe()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _rt.connect();
      unawaited(_syncMe());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sub?.cancel());
    _me?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) _rt.disconnect();
    if (s == AppLifecycleState.resumed) {
      _rt.connect();
      _reloadAll();
    }
  }

  /// Event selama terputus atau di latar terlewat: muat ulang semuanya.
  void _reloadAll() {
    _bump(const ['transactions', 'dashboard', 'shifts', 'bookings']);
    _bump(const ['members', 'calls', 'devices']);
    ref
      ..invalidate(outagesProvider)
      ..invalidate(productsProvider);
  }

  /// Segarkan profil & rental (sisa masa coba, status).
  Future<void> _syncMe() async {
    try {
      final raw = await ref.read(apiProvider).get('/auth/me', (j) => j);
      if (!mounted) return;
      final nested = raw['user'];
      final user = User.fromJson(nested is Map ? nested.cast() : raw);
      final t = raw['tenant'];
      ref
          .read(authProvider.notifier)
          .updateMe(user, t is Map ? Tenant.fromJson(t.cast()) : null);
    } on Object {
      // tidak terjangkau: pakai data tersimpan
    }
  }

  void _bump(List<String> keys) {
    for (final k in keys) {
      ref.read(refreshSignal(k).notifier).bump();
      switch (k) {
        case 'shifts':
          ref.invalidate(currentShiftProvider);
        case 'members':
          ref.invalidate(membersProvider);
        case 'devices':
          ref.invalidate(devicesProvider);
      }
    }
  }

  void _onEvent(RealtimeEvent e) {
    if (!mounted) return;
    final name = e.data['station_name'] as String? ?? '';
    final sound = ref.read(soundProvider);
    switch (e.type) {
      case 'session.warning':
        sound.play(AppSound.warning);
        Toast.warning(
          '$name sisa ${e.data['minutes_left'] ?? 0} menit',
          'Tawarkan tambah waktu ke pemain.',
        );
      case 'session.timeup':
        sound.play(AppSound.timeup);
        Toast.error(
          'Waktu $name habis',
          'Layar TV sudah terkunci. Tagihan siap dibayar.',
        );
        _bump(const ['dashboard']);
      case 'call.created':
        sound.play(AppSound.call);
        Toast.call('$name memanggil', callText(DeviceCall.fromJson(e.data)));
        _bump(const ['calls']);
      case 'call.updated':
        _bump(const ['calls']);
      case 'transaction.created':
        _bump(const ['transactions', 'dashboard', 'shifts', 'members']);
        ref.invalidate(productsProvider);
      case 'shift.updated':
        _bump(const ['shifts']);
      case 'booking.updated':
        _bump(const ['bookings']);
      case 'member.updated':
        _bump(const ['members']);
      case 'device.updated':
        _bump(const ['devices']);
      case 'device.tv_control_failed':
        sound.play(AppSound.warning);
        Toast.warning(
          '${e.data['device_name'] ?? 'TV'}: TV perlu dipindah manual',
          e.data['message'] as String? ?? '',
        );
      case 'outage.detected':
        sound.play(AppSound.warning);
        Toast.warning(
          'Server sempat mati',
          'Sesi yang berjalan dijeda. Putuskan apakah waktunya diganti.',
        );
        ref.invalidate(outagesProvider);
      case 'outage.resolved':
        ref.invalidate(outagesProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tersambung lagi setelah sempat putus (bukan sambungan pertama).
    ref.listen(realtimeProvider.select((s) => s.connected), (_, connected) {
      if (connected && _connectedOnce) _reloadAll();
      _connectedOnce |= connected;
    });
    return widget.child;
  }
}
