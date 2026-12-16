import 'package:flutter/material.dart';

class NavItem {
  const NavItem(
    this.path,
    this.label,
    this.subtitle,
    this.icon,
    this.group, {
    this.ownerOnly = false,
    String? short,
  }) : _short = short;
  final String path;
  final String label;
  final String subtitle;
  final IconData icon;
  final String group;
  final bool ownerOnly;
  final String? _short;

  /// Nama singkat untuk menu samping versi ikon.
  String get short => _short ?? label.split(' ').first;
}

/// Semua halaman; nama & urutan sama dengan menu web.
const navItems = [
  NavItem(
    '/',
    'Beranda',
    'Ringkasan bisnis hari ini',
    Icons.dashboard_outlined,
    'Utama',
  ),
  NavItem(
    '/monitor',
    'Monitor Stasiun',
    'Pantau dan kendalikan semua TV secara langsung',
    Icons.tv_rounded,
    'Utama',
  ),
  NavItem(
    '/booking',
    'Booking',
    'Reservasi stasiun per jam',
    Icons.calendar_month_outlined,
    'Utama',
  ),
  NavItem(
    '/pos',
    'Kasir F&B',
    'Jual makanan & minuman tanpa sesi main',
    Icons.shopping_bag_outlined,
    'Transaksi',
    short: 'Kasir F&B',
  ),
  NavItem(
    '/transaksi',
    'Riwayat Transaksi',
    'Semua pembayaran yang sudah masuk',
    Icons.receipt_long_outlined,
    'Transaksi',
    short: 'Transaksi',
  ),
  NavItem(
    '/shift',
    'Shift Kasir',
    'Buka & tutup laci kas, cek selisih',
    Icons.account_balance_wallet_outlined,
    'Transaksi',
  ),
  NavItem(
    '/member',
    'Member & Saldo',
    'Pelanggan tetap, deposit saldo, dan isi ulang',
    Icons.groups_outlined,
    'Kelola',
  ),
  NavItem(
    '/stasiun',
    'Stasiun & Tarif',
    'Stasiun, tarif per jam, dan paket waktu',
    Icons.sports_esports_outlined,
    'Kelola',
  ),
  NavItem(
    '/produk',
    'Produk F&B',
    'Menu makanan, minuman, dan stoknya',
    Icons.local_cafe_outlined,
    'Kelola',
  ),
  NavItem(
    '/perangkat',
    'Perangkat',
    'Pasangkan Android TV & PC warnet ke stasiun',
    Icons.important_devices_rounded,
    'Kelola',
  ),
  NavItem(
    '/laporan',
    'Laporan',
    'Pendapatan, jam ramai, dan performa stasiun',
    Icons.bar_chart_rounded,
    'Bisnis',
    ownerOnly: true,
  ),
  NavItem(
    '/pengguna',
    'Pengguna',
    'Akun pemilik dan kasir',
    Icons.manage_accounts_outlined,
    'Bisnis',
    ownerOnly: true,
  ),
  NavItem(
    '/pengaturan',
    'Pengaturan',
    'Profil rental, peringatan, dan akun',
    Icons.settings_outlined,
    'Bisnis',
  ),
];

/// Menu bawah: pemilik lebih sering melihat laporan, kasir menjual F&B.
List<(String, String, IconData)> bottomTabs({required bool owner}) => [
  ('/', 'Beranda', Icons.dashboard_outlined),
  ('/monitor', 'Monitor', Icons.tv_rounded),
  ('/transaksi', 'Transaksi', Icons.receipt_long_outlined),
  if (owner)
    ('/laporan', 'Laporan', Icons.bar_chart_rounded)
  else
    ('/pos', 'Kasir F&B', Icons.shopping_bag_outlined),
  ('/menu', 'Lainnya', Icons.menu_rounded),
];
