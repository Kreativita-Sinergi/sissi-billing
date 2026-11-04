import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/network/server_address.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/setup/controllers/setup_controller.dart';
import 'package:sissi_billing_tv/features/setup/views/widgets/address_keypad.dart';
import 'package:sissi_billing_tv/features/setup/views/widgets/server_card.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/animated_backdrop.dart';
import 'package:sissi_billing_tv/shared/widgets/brand_logo.dart';
import 'package:sissi_billing_tv/shared/widgets/glass_card.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Pilih server: server internet bawaan, server lokal hasil pencarian
/// otomatis di LAN (UDP), atau ketik alamatnya. Dibuka lewat "Ganti Server".
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _searchFocus = FocusNode(debugLabel: 'search');
  final _firstServerFocus = FocusNode(debugLabel: 'first-server');

  @override
  void dispose() {
    _searchFocus.dispose();
    _firstServerFocus.dispose();
    super.dispose();
  }

  /// Angka dari remote langsung mengisi alamat manual.
  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final controller = ref.read(setupControllerProvider.notifier);
    final key = event.logicalKey;
    final digit = _digits[key];
    if (digit != null) {
      controller.type(digit);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.period ||
        key == LogicalKeyboardKey.numpadDecimal) {
      controller.type('.');
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.delete) {
      controller.backspace();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Alamat berhuruf (server di internet) diketik lewat keyboard layar
  /// Android TV — papan angka hanya cukup untuk IP lokal.
  Future<void> _typeWithKeyboard(BuildContext context, String current) async {
    final text = TextEditingController(text: current);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: SizedBox(
            width: 900,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Alamat server', style: AppText.title),
                const SizedBox(height: 8),
                const Text(
                  'Contoh: apibilling.sissi.id atau 192.168.1.10:8080',
                  style: AppText.body,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: text,
                  autofocus: true,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                  ),
                  onSubmitted: (v) => Navigator.pop(context, v),
                ),
                const SizedBox(height: 28),
                TvButton(
                  label: 'Pakai alamat ini',
                  icon: Icons.check_rounded,
                  primary: true,
                  expand: true,
                  onPressed: () => Navigator.pop(context, text.text),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    text.dispose();
    if (result != null) {
      ref.read(setupControllerProvider.notifier).setInput(result);
    }
  }

  static final Map<LogicalKeyboardKey, String> _digits = {
    for (var i = 0; i <= 9; i++) ...{
      LogicalKeyboardKey(LogicalKeyboardKey.digit0.keyId + i): '$i',
      LogicalKeyboardKey(LogicalKeyboardKey.numpad0.keyId + i): '$i',
    },
  };

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(setupControllerProvider);
    final controller = ref.read(setupControllerProvider.notifier);
    final device = ref.watch(deviceControllerProvider);

    // Server pertama ditemukan saat fokus masih di tombol cari → pindahkan.
    ref.listen(setupControllerProvider.select((s) => s.servers.length), (
      prev,
      next,
    ) {
      if ((prev ?? 0) == 0 && next > 0 && _searchFocus.hasFocus) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _firstServerFocus.requestFocus(),
        );
      }
    });

    final error = setup.error;
    final storedServer = device.serverUrl;

    return PopScope(
      // Kembali = batal ganti server, sambung lagi ke server tersimpan.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          ref.read(deviceControllerProvider.notifier).cancelSetup();
        }
      },
      child: Scaffold(
        // Hanya menangkap tombol angka dari remote; bukan target fokus sendiri
        // (supaya D-pad tidak "hilang" ke latar belakang layar).
        body: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: _onKey,
          child: AnimatedBackdrop(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(96, 72, 96, 64),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandLogo(height: 64),
                      const SizedBox(width: 32),
                      Container(width: 2, height: 48, color: AppColors.outline),
                      const SizedBox(width: 32),
                      const Text('Pilih Server', style: AppText.title),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 96,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Pakai server internet, atau server lokal di PC rental '
                            '(TV dan PC server di Wi-Fi/LAN yang sama). '
                            'Tekan Kembali untuk batal.',
                            style: AppText.body,
                          ),
                        ),
                        if (error != null) _ErrorBanner(text: error),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 11,
                          child: FocusTraversalGroup(
                            child: _DiscoveryPanel(
                              searching: setup.searching,
                              searchFocus: _searchFocus,
                              firstServerFocus: _firstServerFocus,
                              storedServer: storedServer,
                              connecting: setup.connecting,
                              onSearch: controller.discover,
                              onConnect: controller.connect,
                            ),
                          ),
                        ),
                        const SizedBox(width: 56),
                        Expanded(
                          flex: 9,
                          child: FocusTraversalGroup(
                            child: GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'ALAMAT MANUAL',
                                    style: AppText.label,
                                  ),
                                  const SizedBox(height: 16),
                                  _AddressDisplay(text: setup.manualInput),
                                  const SizedBox(height: 24),
                                  Center(
                                    child: AddressKeypad(
                                      onKey: controller.type,
                                      onBackspace: controller.backspace,
                                      onClear: controller.clearInput,
                                    ),
                                  ),
                                  const Spacer(),
                                  Row(
                                    children: [
                                      TvButton(
                                        label: 'Ketik',
                                        icon: Icons.keyboard_rounded,
                                        onPressed: () => _typeWithKeyboard(
                                          context,
                                          setup.manualInput,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: TvButton(
                                          label: 'Sambungkan',
                                          icon: Icons.link_rounded,
                                          primary: true,
                                          expand: true,
                                          busy: setup.connecting,
                                          onPressed: controller.connectManual,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscoveryPanel extends ConsumerWidget {
  const _DiscoveryPanel({
    required this.searching,
    required this.searchFocus,
    required this.firstServerFocus,
    required this.storedServer,
    required this.connecting,
    required this.onSearch,
    required this.onConnect,
  });

  final bool searching;
  final FocusNode searchFocus;
  final FocusNode firstServerFocus;
  final String? storedServer;
  final bool connecting;
  final VoidCallback onSearch;
  final ValueChanged<String> onConnect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(setupControllerProvider.select((s) => s.servers));
    final cloud = defaultServerUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SERVER INTERNET', style: AppText.label),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ServerCard(
            title: 'Server internet (bawaan)',
            subtitle: displayServer(cloud),
            icon: Icons.cloud_rounded,
            current: storedServer == cloud,
            onPressed: () => onConnect(cloud),
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            const Text('SERVER LOKAL DI JARINGAN INI', style: AppText.label),
            const Spacer(),
            TvButton(
              label: searching ? 'Mencari…' : 'Cari Ulang',
              icon: Icons.wifi_find_rounded,
              compact: true,
              autofocus: true,
              busy: searching,
              focusNode: searchFocus,
              onPressed: onSearch,
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (servers.isEmpty)
          Expanded(child: _EmptyDiscovery(searching: searching))
        else
          Expanded(
            child: ListView.separated(
              clipBehavior: Clip.none,
              padding: const EdgeInsets.all(12),
              itemCount: servers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 20),
              itemBuilder: (context, i) =>
                  ServerCard(
                        title: servers[i].name,
                        subtitle: servers[i].address,
                        focusNode: i == 0 ? firstServerFocus : null,
                        current: storedServer == servers[i].url,
                        onPressed: () => onConnect(servers[i].url),
                      )
                      .animate()
                      .fadeIn(duration: Motion.of(context, Motion.medium))
                      .slideX(begin: -0.08, curve: Motion.ease),
            ),
          ),
      ],
    );
  }
}

class _EmptyDiscovery extends StatelessWidget {
  const _EmptyDiscovery({required this.searching});
  final bool searching;

  @override
  Widget build(BuildContext context) {
    Widget icon = const Icon(
      Icons.wifi_tethering_rounded,
      size: 120,
      color: AppColors.orange,
    );
    if (searching && !Motion.reduced(context)) {
      icon = icon
          .animate(onPlay: (c) => c.repeat())
          .fade(begin: 1, end: 0.35, duration: 900.ms)
          .then()
          .fade(begin: 0.35, end: 1, duration: 900.ms);
    }
    return GlassCard(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(height: 28),
            Text(
              searching
                  ? 'Mencari server Sissi Billing…'
                  : 'Server tidak ditemukan',
              style: AppText.titleSmall,
            ),
            const SizedBox(height: 12),
            Text(
              searching
                  ? 'Biasanya hanya butuh beberapa detik.'
                  : 'Pastikan server lokal menyala, lalu cari ulang\natau ketik alamatnya di sebelah kanan.',
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressDisplay extends StatelessWidget {
  const _AddressDisplay({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    Widget caret = Container(width: 4, height: 56, color: AppColors.orange);
    if (!Motion.reduced(context)) {
      caret = caret
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .fade(begin: 1, end: 0, duration: 550.ms);
    }
    return Container(
      height: 92,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline, width: 2),
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              text.isEmpty ? '' : text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 4),
          caret,
          if (text.isEmpty) ...[
            const SizedBox(width: 16),
            Text(
              'contoh 192.168.1.10 atau apibilling.sissi.id',
              style: AppText.body.copyWith(color: AppColors.textFaint),
            ),
          ],
          const Spacer(),
          Text(
            normalizeServerUrl(text) == null
                ? ''
                : 'port ${Uri.parse(normalizeServerUrl(text)!).port}',
            style: AppText.label,
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
          padding: const EdgeInsets.fromLTRB(32, 16, 16, 16),
          decoration: BoxDecoration(
            color: AppColors.ended.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.ended.withValues(alpha: 0.6),
              width: 2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.ended,
                size: 40,
              ),
              const SizedBox(width: 20),
              Text(text, style: AppText.bodyStrong),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: Motion.of(context, Motion.medium))
        .slideY(begin: -0.3, curve: Motion.ease);
  }
}
