# Kasir Jeil's

Aplikasi web kasir (POS) sisi klien untuk warung **Kasir Jeil's (Spesialis Soto & Minuman Segar)**. Seluruh data menu, transaksi, dan preferensi ukuran kertas disimpan di `localStorage` browser tanpa backend.

## Cara Menjalankan

1. Buka folder `kasir-jeils/`.
2. Klik dua kali file `index.html` untuk membukanya langsung di browser modern (Chrome, Edge, Firefox, Safari).
3. Tidak perlu instalasi server atau build step. Jika ingin ekspor file Excel `.xlsx`, pastikan perangkat terhubung internet saat memuat library SheetJS dari CDN; saat offline, aplikasi otomatis menawarkan ekspor `.csv`.

## Install sebagai Aplikasi (PWA) di Android / Desktop

1. Upload folder `kasir-jeils/` ke hosting HTTPS statis gratis (seperti **Netlify Drop**, **GitHub Pages**, atau **Cloudflare Pages**) atau jalankan melalui server lokal `http://localhost`.
2. Buka link tersebut di **Google Chrome** (Android atau Desktop) / **Edge**.
3. Klik tombol **Install App** di header aplikasi, atau pilih menu browser (`⋮`) → **Tambahkan ke layar utama / Install app**.
4. Setelah dibuka sekali saat online, Service Worker (`sw.js`) akan menyimpan aset utama dan CDN agar aplikasi bisa berjalan **offline**.

## Struktur Proyek

```text
kasir-jeils/
├── index.html          # Kerangka utama halaman (semantic HTML5, modal struk, tab navigasi)
├── README.md           # Dokumentasi singkat cara menjalankan & daftar fitur
├── css/
│   ├── style.css       # Variabel warna kustom, animasi toast/modal, styling scrollbar & responsif
│   └── print.css       # Stylesheet khusus @media print untuk cetak struk thermal (58mm/80mm)
└── js/
    ├── config.js       # Konstanta aplikasi, 11 menu default warung soto, dan 2 transaksi demo awal
    ├── storage.js      # Layer manajemen localStorage (CRUD menu, CRUD transaksi, reset data demo)
    ├── utils.js        # Helper format Rupiah, waktu WIB real-time, generator ID transaksi, toast
    ├── export.js       # Modul ekspor laporan ke Excel (.xlsx via SheetJS) dan CSV (.csv)
    ├── ui.js           # Rendering DOM untuk katalog, keranjang, tabel menu, riwayat, & modal struk
    └── app.js          # Entry point: inisialisasi, state keranjang, event listener, & navigasi tab
```

## Fitur Utama

- **Kasir (POS):** pencarian menu, filter kategori (`Soto`, `Tambahan`, `Minuman`), tambah/kurang jumlah item di keranjang, pilihan tipe pesanan (`Dine In` / `Take Away`), catatan pelanggan atau nomor meja, pembayaran `Tunai` / `QRIS`, tombol nominal cepat (`Uang Pas`, `20.000`, `50.000`, `100.000`), dan hitung kembalian otomatis.
- **Cetak Struk Thermal:** pratinjau struk dengan pilihan lebar kertas `58mm` dan `80mm`, lalu cetak langsung melalui dialog print browser (`css/print.css`).
- **Kelola Menu:** tambah menu baru, edit nama/kategori/harga, ubah status (`Tersedia` / `Habis`), dan hapus menu dengan dialog konfirmasi.
- **Riwayat & Laporan:** ringkasan omzet, jumlah transaksi, rata-rata per struk, pemisahan Tunai dan QRIS, filter periode (`Hari Ini`, `Semua Tanggal`, `Pilih Tanggal`), filter pembayaran, pencarian transaksi, cetak ulang struk, dan hapus transaksi.
- **Ekspor Laporan:** unduh laporan sesuai filter aktif ke format Excel (`.xlsx` via SheetJS) atau CSV (`.csv` dengan UTF-8 BOM agar kolom rapi di Microsoft Excel).
- **Reset Data Demo:** pulihkan 11 menu default dan 2 transaksi demo awal kapan saja.
- **Responsif & Aksesibel:** tata letak menyesuaikan HP (dengan drawer keranjang dari bawah), tablet, dan desktop; mendukung navigasi keyboard (`Tab`, `Enter`, `Space`, `Escape`).
