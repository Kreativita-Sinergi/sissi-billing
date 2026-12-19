import { BarChart3, Building2, CalendarCheck, CalendarDays, Globe, Hourglass, Package, Power, QrCode, ScanLine, Star, Timer, UserCog, UsersRound, Wallet } from 'lucide-react'
import type { ReactNode } from 'react'

// Isi halaman depan. Jangan menulis harga atau angka klaim yang belum pasti —
// harga langganan diberikan lewat kontak (atau catatan harga dari Admin Sissi).

export const NAV_LINKS = [
  { href: '#fitur', label: 'Fitur' },
  { href: '#warnet', label: 'Warnet' },
  { href: '#cara-kerja', label: 'Cara kerja' },
  { href: '#unduh', label: 'Unduh' },
  { href: '#panduan', label: 'Panduan' },
  { href: '#harga', label: 'Harga' },
  { href: '#faq', label: 'FAQ' },
]

export const PROBLEMS = [
  'Waktu main dicatat di buku atau stopwatch — menit lebih mudah terlewat dan tidak tertagih.',
  'Kasir bolak-balik ke tiap TV atau PC untuk mengingatkan waktu habis.',
  'Pesanan makanan dicatat terpisah dan lupa masuk tagihan.',
  'Uang di laci tidak cocok dengan catatan, susah dilacak saat ganti jaga.',
  'Rekap pendapatan dihitung ulang manual setiap malam dan setiap tutup bulan.',
]

export const SOLUTIONS = [
  'Timer berjalan otomatis di TV dan PC sejak sesi dimulai, tagihan dihitung per menit sesuai tarif.',
  'Waktu habis? TV menampilkan Waktu Habis dan PC warnet langsung terkunci — tanpa kasir harus datang.',
  'Pesanan dari TV, PC, atau QR meja masuk ke tagihan sesi, stok berkurang otomatis.',
  'Shift kasir dengan modal awal dan hitung uang fisik — selisih langsung terlihat.',
  'Laporan pendapatan, jam ramai, produk terlaris, dan rekap per bulan siap kapan saja.',
]

export interface SmallFeature {
  icon: ReactNode
  title: string
  text: string
}

export const SMALL_FEATURES: SmallFeature[] = [
  { icon: <Timer />, title: 'Paket, argo & happy hour', text: 'Paket prabayar yang berhenti sendiri, atau argo per jam dengan minimum & pembulatan. Tarif siang, malam, dan akhir pekan bisa berbeda.' },
  { icon: <UsersRound />, title: 'Member & saldo', text: 'Pelanggan tetap menyimpan saldo deposit atau membeli paket jam, isi ulang dengan bonus, lalu bayar main atau F&B pakai saldo.' },
  { icon: <CalendarDays />, title: 'Booking', text: 'Jadwal per stasiun dalam timeline jam, cegah bentrok, dan check-in satu klik langsung memulai sesi.' },
  { icon: <QrCode />, title: 'QRIS & metode bayar lain', text: 'Tampilkan QRIS rental di layar pembayaran. Tunai, transfer, debit, dan saldo member juga bisa.' },
  { icon: <BarChart3 />, title: 'Shift & laporan', text: 'Buka-tutup laci kas per kasir, cetak struk 80 mm, rekap bulanan pendapatan & uang masuk, ekspor CSV, serta jam ramai dan performa stasiun.' },
  { icon: <Globe />, title: 'Web — buka dari mana saja', text: 'Tidak perlu instal di PC kasir. Buka dari PC, laptop, atau HP; di Windows bisa dipasang sebagai aplikasi.' },
]

/** Fitur tambahan: pelanggan pesan sendiri, kombo, poin, IoT, cabang. */
export const MORE_FEATURES: SmallFeature[] = [
  { icon: <Wallet />, title: 'Bayar di muka', text: 'Pelanggan bayar paket dulu, baru main. Sesi mulai setelah lunas, selesai sendiri saat waktu habis, dan tambah waktu atau F&B tercatat sebagai kekurangan — tidak ada yang kabur sebelum bayar.' },
  { icon: <ScanLine />, title: 'QR meja', text: 'Tempel QR di setiap stasiun. Pelanggan scan pakai HP untuk melihat sisa waktu & tagihan, pesan F&B, minta tambah waktu, atau memanggil kasir — tanpa TV sekalipun.' },
  { icon: <CalendarCheck />, title: 'Booking online', text: 'Halaman rental Anda sendiri (billing.sissi.id/p/nama-rental): ketersediaan unit real-time dan formulir booking yang langsung masuk jadwal kasir.' },
  { icon: <Package />, title: 'Paket kombo', text: 'Gabungkan waktu main dengan makanan & minuman, mis. 2 jam + 2 mie + 1 snack. Stok F&B ikut berkurang dan tampil “Termasuk” di tagihan.' },
  { icon: <Star />, title: 'Poin loyalitas', text: 'Member dapat poin dari setiap transaksi dan menukarnya jadi potongan harga. Riwayat poin tercatat dan dikembalikan bila transaksi dibatalkan.' },
  { icon: <Power />, title: 'Kontrol daya IoT', text: 'Sambungkan smart plug (Tasmota, ESPHome, webhook, Tuya bridge) atau alat IR: stasiun menyala saat sesi mulai dan mati sendiri saat selesai.' },
  { icon: <Hourglass />, title: 'Saldo waktu member', text: 'Member membeli paket jam di depan, lalu main kapan saja. Berhenti lebih awal? Sisa waktunya kembali ke saldo dan bisa dipakai hari lain.' },
  { icon: <UserCog />, title: 'Akses kasir per jenis', text: 'Kasir PS hanya mengatur PlayStation, kasir warnet hanya PC — atau satu kasir untuk keduanya. Billing PS atau PC yang tidak dipakai bisa dimatikan di Pengaturan.' },
  { icon: <Building2 />, title: 'Multi-cabang', text: 'Punya beberapa rental? Tautkan ke satu grup dan lihat pendapatan semua cabang sekaligus di Laporan.' },
]

/** Ringkasan cara pakai di bagian Panduan (versi lengkapnya di PDF). */
export const GUIDE_STAGES: { title: string; steps: ReactNode[] }[] = [
  {
    title: 'Pilih online atau server lokal',
    steps: [
      <>Putuskan dulu <b className="font-bold text-ink">sebelum</b> mengisi tarif dan stasiun: pengaturan dari billing.sissi.id tidak ikut pindah ke server lokal.</>,
      <><b className="font-bold text-ink">Online</b>: cocok untuk rental PS dengan internet stabil. Cukup daftar di halaman ini, tidak ada yang dipasang.</>,
      <><b className="font-bold text-ink">Server lokal</b>: disarankan untuk warnet atau internet yang sering putus. Pasang <b className="font-bold text-ink">billing.sissi.id/server</b> di PC kasir/operator, buat password admin &amp; kasir, klik Pasang.</>,
      <>Server lokal tetap bisa dipantau dari HP lewat <b className="font-bold text-ink">Sinkron cloud</b>.</>,
    ],
  },
  {
    title: 'Persiapan rental',
    steps: [
      <>Masuk ke kasir (billing.sissi.id, atau alamat server lokal), lalu ikuti kotak <b className="font-bold text-ink">Mulai di sini</b> di Beranda.</>,
      <><b className="font-bold text-ink">Pengaturan</b>: isi nama &amp; alamat rental, pilih jenis usaha (PlayStation, PC warnet, atau keduanya), lalu upload gambar QRIS.</>,
      <><b className="font-bold text-ink">Stasiun &amp; Tarif</b>: atur harga per jam, happy hour, paket, dan satu stasiun untuk setiap TV atau PC.</>,
      <>Buat akun kasir di <b className="font-bold text-ink">Pengguna</b> (boleh dibatasi PS saja atau PC saja) dan isi menu di <b className="font-bold text-ink">Produk F&amp;B</b>.</>,
    ],
  },
  {
    title: 'Pasang TV & PC',
    steps: [
      <>Di TV, buka <b className="font-bold text-ink">billing.sissi.id/tv</b> lalu pasang aplikasinya; untuk PC warnet unduh <b className="font-bold text-ink">billing.sissi.id/pc</b>.</>,
      <>Izinkan <b className="font-bold text-ink">Tampilkan di atas aplikasi lain</b> supaya layar Waktu Habis muncul di atas game.</>,
      <>Masukkan kode 6 digit dari TV atau PC di <b className="font-bold text-ink">Perangkat → Pasangkan</b>, pilih stasiunnya.</>,
      <>Klik <b className="font-bold text-ink">Input PlayStation</b> dan pilih port HDMI tempat PS dicolok; di PC warnet ganti PIN admin bawaan.</>,
    ],
  },
  {
    title: 'Kerja harian kasir',
    steps: [
      <><b className="font-bold text-ink">Buka shift</b> dan isi uang modal di laci.</>,
      <>Di <b className="font-bold text-ink">Monitor</b>, tekan ▶ 1 jam — atau ⋯ untuk paket, durasi bebas, argo, atau <b className="font-bold text-ink">saldo member</b>. Mau pelanggan bayar dulu? Pilih <b className="font-bold text-ink">Bayar di muka</b>, atau nyalakan <b className="font-bold text-ink">Paket dibayar di muka</b> di Pengaturan.</>,
      <>Panggilan dan pesanan dari TV/PC masuk ke lonceng; tekan <b className="font-bold text-ink">Setujui</b>.</>,
      <>Saat waktu habis, tekan <b className="font-bold text-ink">Bayar</b> (tunai, QRIS, atau saldo member), lalu tutup shift di akhir jaga.</>,
    ],
  },
  {
    title: 'Pantau & laporan',
    steps: [
      <><b className="font-bold text-ink">Beranda</b>: pendapatan hari ini, stasiun terpakai, dan jam ramai.</>,
      <><b className="font-bold text-ink">Laporan</b>: pendapatan per stasiun, kasir, dan produk; pilih bulan tertentu atau lihat <b className="font-bold text-ink">rekap bulanan</b> setahun — ekspor ke Excel (CSV).</>,
      <><b className="font-bold text-ink">Riwayat transaksi</b> dan <b className="font-bold text-ink">Shift kasir</b> untuk cek struk dan selisih kas.</>,
      <><b className="font-bold text-ink">Booking</b> dan <b className="font-bold text-ink">Member &amp; saldo</b> (saldo uang &amp; saldo waktu) untuk pelanggan tetap.</>,
    ],
  },
  {
    title: 'Layanan pelanggan',
    steps: [
      <><b className="font-bold text-ink">Pengaturan → QR Meja &amp; Link Booking</b>: cetak QR untuk setiap stasiun dan tempel di meja.</>,
      <>Bagikan link booking rental Anda di WhatsApp atau Instagram.</>,
      <>Buat <b className="font-bold text-ink">paket kombo</b> di Stasiun &amp; Tarif, lalu nyalakan <b className="font-bold text-ink">poin loyalitas</b> di Pengaturan.</>,
      <>Opsional: atur <b className="font-bold text-ink">kontrol daya IoT</b> di setiap stasiun.</>,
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
    a: 'Bisa. Pemilik membuat akun kasir di menu Pengguna dan bisa membatasi aksesnya: PlayStation saja, PC warnet saja, atau keduanya. Setiap kasir membuka shift sendiri, dan laporan bisa dilihat per kasir.',
  },
  {
    q: 'Member bisa beli paket jam lalu main lain hari?',
    a: 'Bisa. Di menu Member, pilih Beli waktu (paket atau menit bebas). Saat datang, kasir memulai sesi dengan mode Saldo member. Kalau berhenti sebelum waktunya habis, sisa menitnya kembali ke saldo member dan bisa dipakai kapan saja.',
  },
  {
    q: 'Bisa pelanggan bayar dulu baru main?',
    a: 'Bisa. Saat memulai paket atau durasi, pilih Bayar di muka: kasir menerima pembayaran dulu, lalu sesi mulai dan selesai sendiri saat waktunya habis — tidak perlu bayar lagi di akhir. Nyalakan Paket dibayar di muka di Pengaturan supaya tombol paket cepat di Monitor selalu meminta bayar dulu. Tambah waktu atau pesanan F&B bisa dibayar langsung atau ditagih sebagai kekurangan; kalau sesi dibatalkan, pembayarannya ikut dibatalkan.',
  },
  {
    q: 'Ada rekap keuangan per bulan?',
    a: 'Ada. Di Laporan ada pilihan Bulan ini, Bulan lalu, atau pilih bulan tertentu, plus Rekap bulanan yang menampilkan pendapatan, sewa, F&B, diskon, transaksi, dan uang masuk tiap bulan dalam setahun — bisa diekspor ke Excel.',
  },
  {
    q: 'Kasir harus pakai komputer khusus?',
    a: 'Tidak. Sissi Billing berjalan di browser, jadi bisa dibuka dari PC, laptop, tablet, atau HP. Di PC kasir Windows bisa dipasang sebagai aplikasi lewat Chrome atau Edge.',
  },
  {
    q: 'Bisa untuk warnet atau PC gaming?',
    a: 'Bisa. Pasang aplikasi PC warnet (Windows 10/11) di setiap PC: PC terkunci saat kosong, timer tampil di pojok saat main, dan terkunci lagi tepat saat waktu habis. Dari kasir, PC bisa dikunci, dibuka untuk perawatan, di-restart, atau dimatikan. Kelas PC Reguler, VIP, dan Streaming bisa punya tarif sendiri, dan satu rental bisa punya stasiun PlayStation dan PC sekaligus dengan laporan yang sama.',
  },
  {
    q: 'Pelanggan bisa pesan sendiri tanpa ke kasir?',
    a: 'Bisa. Dari TV atau PC lewat tombol Pesan Makanan, atau dari HP dengan scan QR meja — cocok juga untuk stasiun tanpa TV pintar. Pesanan masuk lonceng kasir dan langsung masuk tagihan setelah disetujui. Booking online juga tersedia lewat halaman rental Anda.',
  },
  {
    q: 'Bagaimana kalau internet mati?',
    a: 'Dengan server lokal di satu PC rental, kasir, TV, dan PC tetap jalan lewat Wi-Fi/LAN tanpa internet, lalu data dikirim ke cloud saat internet kembali. Untuk mati lampu, pasang UPS di PC server dan router; setelah listrik menyala, kasir bisa mengganti waktu main yang hilang.',
  },
  {
    q: 'Pilih online atau server lokal?',
    a: 'Online cocok untuk rental PS dengan internet stabil: cukup daftar, tidak ada yang dipasang, dan kasir bisa dibuka dari mana saja. Server lokal disarankan untuk warnet atau rental yang internetnya sering putus: pasang installer billing.sissi.id/server di PC kasir/operator yang menyala selama rental buka, tanpa perlu memasang database. Tentukan sebelum mengisi tarif dan stasiun, karena pengaturan online tidak ikut pindah ke server lokal.',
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
