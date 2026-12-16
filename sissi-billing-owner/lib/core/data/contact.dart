import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';

/// Pengaturan publik dari tim Sissi: kontak, harga, lama trial. Boleh gagal.
final FutureProvider<PublicConfig> publicConfigProvider =
    FutureProvider.autoDispose<PublicConfig>((ref) {
      ref.cacheFor(const Duration(minutes: 30));
      return ref
          .watch(apiProvider)
          .get('/public/config', PublicConfig.fromJson);
    });

/// Tautan "Hubungi kami": WhatsApp, lalu email; null bila tidak ada.
final Provider<Uri?> contactUriProvider = Provider.autoDispose<Uri?>(
  (ref) => contactUri(ref.watch(publicConfigProvider).value),
);

Uri? contactUri(PublicConfig? c) {
  if (c == null) return null;
  if (RegExp(
    r'^https://(wa\.me|api\.whatsapp\.com)/',
  ).hasMatch(c.whatsappUrl)) {
    return Uri.tryParse(c.whatsappUrl);
  }
  final wa = whatsappUri(c.contactWhatsapp);
  if (wa != null) return wa;
  final email = c.contactEmail.trim();
  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
      ? Uri(scheme: 'mailto', path: email)
      : null;
}

/// Nomor 08…/62…/+62… → https://wa.me/62…; null bila tidak wajar.
Uri? whatsappUri(String phone) {
  var d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('0')) {
    d = '62${d.substring(1)}';
  } else if (d.startsWith('8')) {
    d = '62$d';
  }
  return RegExp(r'^62\d{7,13}$').hasMatch(d)
      ? Uri.parse('https://wa.me/$d')
      : null;
}
