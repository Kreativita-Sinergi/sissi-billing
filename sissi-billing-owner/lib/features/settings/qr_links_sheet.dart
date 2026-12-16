import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/config/app_config.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/server_address.dart';
import 'package:sissi_billing_owner/core/platform/native.dart';
import 'package:sissi_billing_owner/core/print/escpos.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';
import 'package:url_launcher/url_launcher.dart';

/// Alamat web tempat halaman publik disajikan.
String publicOrigin(String serverUrl) =>
    isDefaultServer(serverUrl) ? AppConfig.webUrl : serverUrl;

String tableUrl(String origin, String slug, String code) =>
    '$origin/q/$slug/${Uri.encodeComponent(code)}';

/// QR sebagai SVG (untuk dicetak).
String qrSvg(String data) {
  final qr = QrImage(
    QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M),
  );
  final n = qr.moduleCount;
  final path = StringBuffer();
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if (qr.isDark(y, x)) path.write('M$x ${y}h1v1h-1z');
    }
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-2 -2 ${n + 4} ${n + 4}" '
      'shape-rendering="crispEdges"><path d="$path" fill="#000"/></svg>';
}

/// Halaman siap cetak: satu kartu QR per stasiun.
String qrPrintHtml(
  String rental,
  List<Station> stations,
  String Function(Station) url,
) {
  final name = escapeHtml(rental);
  final cards = [
    for (final s in stations)
      '''
<div class="card"><div class="brand">$name</div>
<div class="title">${escapeHtml(s.name)}</div>
<div class="sub">${escapeHtml(s.code)} · ${escapeHtml(s.consoleType)}</div>
${qrSvg(url(s))}
<div class="cta">Scan untuk lihat sisa waktu, pesan F&amp;B &amp; tambah waktu</div>
<div class="url">${escapeHtml(url(s))}</div></div>''',
  ];
  return '''
<!doctype html><html lang="id"><head><meta charset="utf-8"><style>
body{font-family:sans-serif;margin:10mm;color:#292E31}
h1{font-size:18px;margin:0 0 16px}
.card{display:inline-block;width:30%;margin:0 1% 12px;border:1.5px solid #D9D3CC;border-radius:16px;padding:14px;text-align:center;box-sizing:border-box;vertical-align:top;break-inside:avoid}
.brand{font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:.08em;color:#F1702C}
.title{font-size:18px;font-weight:800;margin-top:4px}
.sub{font-size:12px;color:#6B6661;margin-bottom:8px}
svg{width:90%;max-width:168px}
.cta{font-size:11.5px;font-weight:600;margin-top:8px}
.url{font-size:9.5px;color:#9A9590;margin-top:4px;word-break:break-all}
</style></head><body><h1>QR Meja · $name</h1>${cards.join()}</body></html>''';
}

/// QR meja & link booking publik.
class QrLinksSheet extends ConsumerWidget {
  const QrLinksSheet({super.key});

  Future<void> _print(
    String rental,
    List<Station> stations,
    String Function(Station) url,
  ) async {
    try {
      await Native.printHtml('QR Meja', qrPrintHtml(rental, stations, url));
    } on PlatformException {
      Toast.error('Gagal mencetak', 'Dialog cetak tidak bisa dibuka.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final stations = ref
        .watch(realtimeProvider.select((s) => s.sorted))
        .where((s) => s.isActive)
        .toList();
    final slug = auth.tenant?.slug.trim() ?? '';
    final rental = auth.tenant?.name ?? 'Sissi Billing';
    final origin = publicOrigin(auth.serverUrl);
    String url(Station s) => tableUrl(origin, slug, s.code);
    return AppSheet(
      title: 'QR Meja & Link Booking',
      subtitle:
          'Bagikan halaman booking ke pelanggan, atau cetak QR khusus tiap meja.',
      icon: Icons.qr_code_rounded,
      actions: [
        if (slug.isNotEmpty && stations.isNotEmpty)
          AppButton(
            'Cetak semua QR meja',
            icon: Icons.print_outlined,
            onPressed: () => _print(rental, stations, url),
          ),
      ],
      child: slug.isEmpty
          ? const NoticeBox(
              'Alamat publik rental belum tersedia. Keluar lalu masuk lagi setelah server diperbarui.',
              tone: Tone.warning,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                _LinkCard(
                  title: 'Halaman publik rental',
                  subtitle: 'Cek unit kosong & booking mandiri, tanpa login',
                  url: '$origin/p/$slug',
                ),
                Text(
                  'QR meja per stasiun (${stations.length})',
                  style: AppText.title,
                ),
                const Text(
                  'Pemain scan QR di meja untuk cek sisa waktu, pesan F&B, atau minta tambah waktu.',
                  style: AppText.sub,
                ),
                if (stations.isEmpty)
                  const EmptyState(
                    title: 'Belum ada stasiun aktif',
                    message: 'Tambahkan stasiun di menu Stasiun & Tarif.',
                  ),
                for (final s in stations)
                  _LinkCard(
                    title: s.name,
                    subtitle: '${s.code} · ${s.consoleType}',
                    url: url(s),
                  ),
              ],
            ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.title,
    required this.subtitle,
    required this.url,
  });
  final String title;
  final String subtitle;
  final String url;

  @override
  Widget build(BuildContext context) {
    Widget action(IconData icon, String tip, Future<Object?> Function() run) =>
        IconButton(
          onPressed: () async {
            try {
              await run();
            } on PlatformException {
              Toast.error(
                'Gagal',
                'Tautan tidak bisa dibuka di HP / tablet ini.',
              );
            }
          },
          icon: Icon(icon, size: 20, color: AppColors.primaryDark),
          tooltip: tip,
          visualDensity: VisualDensity.compact,
        );
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          QrImageView(
            data: url,
            size: 104,
            padding: const EdgeInsets.all(4),
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            semanticsLabel: 'QR $title',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bold),
                Text(subtitle, style: AppText.sub),
                Text(
                  url,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                Row(
                  children: [
                    action(Icons.copy_rounded, 'Salin link', () async {
                      await Clipboard.setData(ClipboardData(text: url));
                      Toast.success('Tautan disalin', title);
                      return null;
                    }),
                    action(
                      Icons.share_outlined,
                      'Bagikan',
                      () => SharePlus.instance.share(ShareParams(text: url)),
                    ),
                    action(
                      Icons.open_in_new_rounded,
                      'Buka halaman',
                      () => launchUrl(
                        Uri.parse(url),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
