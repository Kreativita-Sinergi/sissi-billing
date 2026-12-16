import 'package:sissi_billing_owner/core/network/api.dart';

// Aturan isian pendaftaran. Padanan `features/auth/register-form.ts`.

const passwordMin = 8;
final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

/// Nomor HP Indonesia → `08…`; '' bila bukan nomor HP.
String normalizePhone(String input) {
  var d = input.replaceAll(RegExp(r'[\s\-().]'), '');
  if (d.startsWith('+')) d = d.substring(1);
  if (d.startsWith('62')) {
    d = '0${d.substring(2)}';
  } else if (d.startsWith('8')) {
    d = '0$d';
  }
  return RegExp(r'^08\d{8,11}$').hasMatch(d) ? d : '';
}

/// Galat per isian; kosong = siap dikirim.
Map<String, String> validateRegister(Map<String, String> f) {
  String v(String k) => (f[k] ?? '').trim();
  final pass = f['password'] ?? '';
  final confirm = f['confirm'] ?? '';
  return {
    if (v('business_name').isEmpty)
      'business_name': 'Isi nama rental Anda.'
    else if (v('business_name').length < 3)
      'business_name': 'Nama rental minimal 3 huruf.'
    else if (v('business_name').length > 100)
      'business_name': 'Nama rental maksimal 100 huruf.',
    if (v('name').isEmpty)
      'name': 'Isi nama pemilik.'
    else if (v('name').length < 2)
      'name': 'Nama pemilik minimal 2 huruf.'
    else if (v('name').length > 100)
      'name': 'Nama pemilik maksimal 100 huruf.',
    if (v('email').isEmpty)
      'email': 'Isi alamat email.'
    else if (!_email.hasMatch(v('email')))
      'email': 'Format email belum benar, contoh: nama@gmail.com.',
    if (v('phone').isEmpty)
      'phone': 'Isi nomor HP (WhatsApp).'
    else if (normalizePhone(v('phone')).isEmpty)
      'phone': 'Nomor HP belum benar, contoh: 0812 3456 7890.',
    if (pass.isEmpty)
      'password': 'Buat password untuk akun Anda.'
    else if (pass.length < passwordMin)
      'password': 'Password minimal $passwordMin karakter.'
    else if (pass.trim().isEmpty)
      'password': 'Password tidak boleh hanya spasi.',
    if (confirm.isEmpty)
      'confirm': 'Ulangi password Anda.'
    else if (pass.isNotEmpty && confirm != pass)
      'confirm': 'Konfirmasi password tidak sama.',
  };
}

/// Pesan ramah untuk galat server; `field` = isian yang perlu ditandai.
({String message, String? field}) registerError(ApiException e) {
  ({String message, String? field}) m(String message, [String? field]) =>
      (message: message, field: field);
  bool has(String p) => RegExp(p, caseSensitive: false).hasMatch(e.message);
  if (e.isNetwork)
    return m(
      'Server tidak terjangkau. Periksa koneksi internet, lalu coba lagi.',
    );
  if (e.status == 404 || e.status == 405) {
    return m(
      'Pendaftaran online belum tersedia di server ini. Coba lagi nanti atau hubungi kami.',
    );
  }
  if (e.status == 429)
    return m(
      'Terlalu banyak percobaan pendaftaran. Tunggu beberapa menit lalu coba lagi.',
    );
  if (e.status >= 500)
    return m('Server sedang bermasalah. Coba lagi beberapa saat lagi.');
  if (has('email')) return m(e.message, 'email');
  if (has(r'\b(hp|telepon|phone|whatsapp)\b')) return m(e.message, 'phone');
  if (has('password|kata sandi')) return m(e.message, 'password');
  return m(e.message);
}
