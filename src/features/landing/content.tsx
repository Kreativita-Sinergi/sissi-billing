import { BarChart3, CalendarDays, Globe, QrCode, Timer, UsersRound } from 'lucide-react'
import type { ReactNode } from 'react'

// Isi halaman depan. Jangan menulis harga atau angka klaim yang belum pasti —
// harga langganan diberikan lewat kontak (atau catatan harga dari Admin Sissi).

export const NAV_LINKS = [
  { href: '#fitur', label: 'Fitur' },
  { href: '#cara-kerja', label: 'Cara kerja' },
  { href: '#unduh', label: 'Unduh' },
  { href: '#panduan', label: 'Panduan' },
  { href: '#harga', label: 'Harga' },
  { href: '#faq', label: 'FAQ' },
]

export const PROBLEMS = [
  'Waktu main dicatat di buku atau stopwatch — menit lebih mudah terlewat dan tidak tertagih.',
  'Kasir bolak-balik ke tiap TV untuk mengingatkan waktu habis.',
  'Pesanan makanan dicatat terpisah dan lupa masuk tagihan.',
  'Uang di laci tidak cocok dengan catatan, susah dilacak saat ganti jaga.',
  'Rekap pendapatan dihitung ulang manual setiap malam.',
]

export const SOLUTIONS = [
  'Timer berjalan otomatis di TV sejak sesi dimulai, tagihan dihitung per menit sesuai tarif.',
  'Waktu habis? Layar TV langsung menampilkan Waktu Habis — tanpa kasir harus datang.',
  'Pesanan dari TV masuk ke tagihan sesi, stok berkurang otomatis.',
  'Shift kasir dengan modal awal dan hitung uang fisik — selisih langsung terlihat.',
  'Laporan pendapatan, jam ramai, dan produk terlaris siap kapan saja.',
]

export interface SmallFeature {
  icon: ReactNode
  title: string
  text: string
}

export const SMALL_FEATURES: SmallFeature[] = [
  { icon: <Timer />, title: 'Paket, argo & happy hour', text: 'Paket prabayar yang berhenti sendiri, atau argo per jam dengan minimum & pembulatan. Tarif siang, malam, dan akhir pekan bisa berbeda.' },
  { icon: <UsersRound />, title: 'Member & saldo', text: 'Pelanggan tetap menyimpan saldo deposit, isi ulang dengan bonus, lalu bayar main atau F&B pakai saldo.' },
  { icon: <CalendarDays />, title: 'Booking', text: 'Jadwal per stasiun dalam timeline jam, cegah bentrok, dan check-in satu klik langsung memulai sesi.' },
  { icon: <QrCode />, title: 'QRIS & metode bayar lain', text: 'Tampilkan QRIS rental di layar pembayaran. Tunai, transfer, debit, dan saldo member juga bisa.' },
  { icon: <BarChart3 />, title: 'Shift & laporan', text: 'Buka-tutup laci kas per kasir, cetak struk 80 mm, ekspor CSV, dan lihat jam ramai serta performa stasiun.' },
  { icon: <Globe />, title: 'Web — buka dari mana saja', text: 'Tidak perlu instal di PC kasir. Buka dari PC, laptop, atau HP; di Windows bisa dipasang sebagai aplikasi.' },
]

/** Ringkasan cara pakai di bagian Panduan (versi lengkapnya di PDF). */
export const GUIDE_STAGES: { title: string; steps: ReactNode[] }[] = [
  {
    title: 'Persiapan rental',
    steps: [
      <>Daftar di halaman ini, lalu ikuti kotak <b className="font-bold text-ink">Mulai di sini</b> di Beranda.</>,
      <><b className="font-bold text-ink">Pengaturan</b>: isi nama &amp; alamat rental, lalu upload gambar QRIS.</>,
      <><b className="font-bold text-ink">Stasiun &amp; Tarif</b>: atur harga per jam, happy hour, paket, dan satu stasiun untuk setiap TV atau PC.</>,
      <>Buat akun kasir di <b className="font-bold text-ink">Pengguna</b> dan isi menu di <b className="font-bold text-ink">Produk F&amp;B</b>.</>,
    ],
  },
  {
    title: 'Pasang TV & PC',
    steps: [
      <>Di TV, buka <b className="font-bold text-ink">billing.sissi.id/tv</b> lalu pasang aplikasinya; untuk PC warnet unduh <b className="font-bold text-ink">billing.sissi.id/pc</b>.</>,
      <>Izinkan <b className="font-bold text-ink">Tampilkan di atas aplikasi lain</b> supaya layar Waktu Habis muncul di atas game.</>,
      <>Masukkan kode 6 digit dari TV atau PC di <b className="font-bold text-ink">Perangkat → Pasangkan</b>, pilih stasiunnya.</>,
      <>Klik <b className="font-bold text-ink">Input PlayStation</b> dan pilih port HDMI tempat PS dicolok.</>,
    ],
  },
  {
    title: 'Kerja harian kasir',
    steps: [
      <><b className="font-bold text-ink">Buka shift</b> dan isi uang modal di laci.</>,
      <>Di <b className="font-bold text-ink">Monitor</b>, tekan ▶ 1 jam — atau ⋯ untuk paket, durasi bebas, atau argo.</>,
      <>Panggilan dan pesanan dari TV/PC masuk ke lonceng; tekan <b className="font-bold text-ink">Setujui</b>.</>,
      <>Saat waktu habis, tekan <b className="font-bold text-ink">Bayar</b> (tunai, QRIS, atau saldo member), lalu tutup shift di akhir jaga.</>,
    ],
  },
  {
    title: 'Pantau & laporan',
    steps: [
      <><b className="font-bold text-ink">Beranda</b>: pendapatan hari ini, stasiun terpakai, dan jam ramai.</>,
      <><b className="font-bold text-ink">Laporan</b>: pendapatan per stasiun, kasir, dan produk — ekspor ke Excel (CSV).</>,
      <><b className="font-bold text-ink">Riwayat transaksi</b> dan <b className="font-bold text-ink">Shift kasir</b> untuk cek struk dan selisih kas.</>,
      <><b className="font-bold text-ink">Booking</b> dan <b className="font-bold text-ink">Member &amp; saldo</b> untuk pelanggan tetap.</>,
    ],
  },
]

/** FAQ; lama masa coba dari pengaturan platform (`GET /public/config`). */
export const faqs = (trialDays: number): { q: string; a: string }[] => [
  {
    q: `Apakah benar gratis ${trialDays} hari?`,
    a: `Ya. Daftar tanpa kartu kredit dan semua fitur bisa dipakai selama ${trialDays} hari. Sisa masa coba selalu terlihat di bagian atas aplikasi.`,
  },
  {
    q: 'Apa yang terjadi setelah masa coba berakhir?',
    a: 'Hubungi kami untuk memilih paket langganan supaya rental tetap berjalan. Harga langganan kami informasikan langsung.',
  },
  {
    q: 'TV apa yang bisa dipakai?',
    a: 'Android TV, atau TV biasa yang disambung ke TV box Android. Aplikasi Sissi TV (unduh di billing.sissi.id/tv) dipasang di TV tersebut, lalu dipasangkan ke stasiun dengan kode 6 digit dari menu Perangkat.',
  },
  {
    q: 'Apakah PlayStation perlu dimodifikasi?',
    a: 'Tidak. PlayStation tetap tersambung ke TV lewat HDMI seperti biasa. Aplikasi di TV yang menampilkan sisa waktu dan layar Waktu Habis di atas game.',
  },
  {
    q: 'Bisa dipakai lebih dari satu kasir?',
    a: 'Bisa. Pemilik membuat akun kasir di menu Pengguna. Setiap kasir membuka shift sendiri, dan laporan bisa dilihat per kasir.',
  },
  {
    q: 'Kasir harus pakai komputer khusus?',
    a: 'Tidak. Sissi Billing berjalan di browser, jadi bisa dibuka dari PC, laptop, tablet, atau HP. Di PC kasir Windows bisa dipasang sebagai aplikasi lewat Chrome atau Edge.',
  },
  {
    q: 'Bisa untuk warnet atau PC gaming?',
    a: 'Bisa. Pasang aplikasi PC warnet di setiap PC: PC terkunci saat kosong, timer tampil di pojok saat main, dan terkunci lagi saat waktu habis. Satu rental bisa punya stasiun PlayStation dan PC sekaligus dengan tarif, paket, dan laporan yang sama.',
  },
  {
    q: 'Bagaimana kalau internet mati?',
    a: 'Dengan server lokal di satu PC rental, kasir, TV, dan PC tetap jalan lewat Wi-Fi/LAN tanpa internet, lalu data dikirim ke cloud saat internet kembali. Untuk mati lampu, pasang UPS di PC server dan router; setelah listrik menyala, kasir bisa mengganti waktu main yang hilang.',
  },
  {
    q: 'Bagaimana tarif dihitung?',
    a: 'Pilih paket (prabayar, berhenti otomatis) atau argo per jam dengan minimum dan pembulatan. Tarif bisa berbeda menurut jam — misalnya happy hour siang atau tarif malam — dan harga yang berlaku tampil di monitor serta TV.',
  },
  {
    q: 'Pembayaran apa saja yang didukung?',
    a: 'Tunai, QRIS, transfer, debit, dan saldo member. QRIS milik rental Anda di-upload sekali di Pengaturan, lalu tampil di layar pembayaran untuk dipindai pelanggan.',
  },
]
