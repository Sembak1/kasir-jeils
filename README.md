# Kasir Jeil's

Aplikasi kasir (POS) Android berbasis **Flutter** untuk **Soto Ayam dan Sapi** yang bekerja **100% offline** dan menyimpan seluruh data langsung di perangkat menggunakan **SQLite (`sqflite`)** dan **`shared_preferences`**. Tidak memerlukan backend, server, maupun akun login.

- **Nama Aplikasi:** Kasir Jeil's
- **Tagline:** Soto Ayam dan Sapi
- **Package / App ID:** `com.kasirjeils.app`
- **Desain UI/UX:** [`kasir-jeils-ui.figcraft`](kasir-jeils-ui.figcraft)
- **Palet Warna:** Jeil Blue `#1E3A8A`, Blue-800 `#1E40AF`, Blue-600 `#2563EB`, Jeil Orange `#F97316`, Background `#F8FAFC`

## Fitur Utama

### 1. Kasir (POS)
- **Animasi pembuka (Splash Screen)** dengan logo kustom mangkuk soto dan latar `#1E3A8A`.
- **Pencarian menu** dan **filter kategori** (`Semua`, `Soto`, `Minuman`, `Tambahan`).
- **Urutan menu otomatis** per kategori: **Soto -> Minuman -> Tambahan**.
- **Tombol `+` dan stepper `− jumlah +`** langsung di setiap kartu menu sehingga kasir dapat menambah atau mengurangi pesanan tanpa membuka panel pembayaran.
- **Tampilan responsif HP & Tablet Android:**
  - Mode **portrait**: navigasi bawah (`Kasir`, `Kelola Menu`, `Riwayat`), grid ringkas 2 kolom, bar ringkasan keranjang di bawah, dan bottom sheet pembayaran.
  - Mode **landscape & tablet (lebar >= 680px)**: tampilan split-screen dengan tab di header atas, grid menu fleksibel, dan panel keranjang permanen di sisi kanan.
- **Panel pembayaran terstruktur:** header `Pesanan Saat Ini` tetap di atas, daftar item & catatan pesanan dapat di-scroll, dan tombol **`Selesaikan Transaksi`** selalu ter-pin di bawah.

### 2. Pembayaran Tunai
- Input nominal Rupiah natural dengan format titik ribuan otomatis (`500` -> `500`, `22500` -> `22.500`, `50000` -> `50.000`).
- Tombol `×` untuk mengosongkan nominal dengan cepat.
- **Tombol cepat dinamis** (`Uang Pas` + 3 pecahan di atas total belanja) dan perhitungan kembalian otomatis.

### 3. Pembayaran QRIS (BCA)
- Menampilkan gambar **QRIS asli toko (`JIELS CHICKEN`, BCA)** secara besar dan utuh di panel pembayaran (tanpa mengubah payload QRIS sama sekali), lengkap dengan mode **Layar Penuh** dan nominal yang harus dimasukkan pembeli.
- Tersedia dalam **2 varian build (flavor)** untuk menyesuaikan kebutuhan pemasangan di HP/tablet:
  - **`notif` (`KasirJeils-AutoNotifBCA.apk`):** menyertakan `NotificationListenerService` Android untuk membaca notifikasi pembayaran masuk dari **BCA / QRIS** di HP yang sama secara offline. Saat nominal cocok dengan pesanan, transaksi langsung **otomatis selesai, masuk ke Riwayat, dan menampilkan pop-up `Pembayaran QRIS Masuk!` beserta tombol `Lihat Struk`**. Dilengkapi log notifikasi dan tombol `Tes Notif`.
  - **`clean` (`KasirJeils-TanpaIzinNotif.apk`):** tanpa izin `NotificationListenerService` dan tanpa izin sensitif apa pun sehingga paling aman dan mudah diinstal tanpa peringatan Play Protect. Konfirmasi dilakukan secara manual dengan mencentang *"Pembayaran QRIS sudah masuk"*.

### 4. Kelola Menu
- Tambah, edit, dan hapus menu (tersimpan di SQLite).
- Daftar menu dikelompokkan rapi per kategori (`Soto`, `Minuman`, `Tambahan`).
- Berisi **11 menu bawaan soto** dan tombol **`Menu Default`** untuk memulihkannya dengan dialog konfirmasi.

### 5. Riwayat Harian & Backup CSV
- Dimulai **kosong tanpa transaksi demo**.
- Filter tanggal dengan 3 kartu ringkasan: **Total Omzet**, **Transaksi**, dan **Item Terjual**.
- **Pratinjau struk** dengan pilihan ukuran kertas **`58mm`** atau **`80mm`** (tersimpan di `shared_preferences`).
- Hapus transaksi satuan atau **Reset Harian** (hanya menghapus transaksi pada tanggal terpilih dengan dialog konfirmasi).
- **Export CSV** (format UTF-8 tanpa BOM agar terbuka rapi di Excel, Google Sheets, dan WPS Office HP) melalui menu berbagi Android.

## Struktur Proyek

```text
lib/
├── main.dart                         # Entry point & tema aplikasi
├── models/
│   ├── cart_item.dart                # Model item keranjang
│   ├── menu_item.dart                # Model menu, 11 menu default & pengurutan kategori
│   └── transaction_record.dart       # Model transaksi & item per nota
├── screens/
│   ├── splash_screen.dart            # Animasi pembuka
│   ├── home_shell.dart               # Navigasi utama, state keranjang & integrasi notif
│   ├── pos_screen.dart               # Layar Kasir (grid responsif & stepper)
│   ├── manage_menu_screen.dart       # Layar Kelola Menu per kategori
│   └── history_screen.dart           # Layar Riwayat Harian & Export CSV
├── services/
│   ├── database_service.dart         # SQLite (menus, transactions, transaction_items)
│   ├── preferences_service.dart      # SharedPreferences (ukuran kertas, konfigurasi)
│   ├── export_service.dart           # Generator & share laporan CSV harian
│   └── qris_notification_service.dart# Parser & stream notifikasi pembayaran BCA
├── utils/
│   ├── currency_formatter.dart       # Format Rupiah, quick cash & tanggal WIB
│   ├── qris_converter.dart           # Utilitas EMVCo QRIS & CRC-16/CCITT-FALSE
│   └── theme.dart                    # Palet warna, gaya kategori & Material theme
└── widgets/
    ├── cart_panel.dart               # Panel keranjang, Tunai & QRIS
    ├── confirm_dialog.dart           # Dialog konfirmasi seragam
    ├── qris_modals.dart              # Modal QRIS layar penuh, Pengaturan Notif & Pop-up masuk
    └── receipt_dialog.dart           # Pratinjau struk 58mm / 80mm

android/app/src/
├── main/kotlin/com/kasirjeils/app/
│   ├── MainActivity.kt               # MethodChannel & EventChannel Flutter <-> Android
│   └── BcaNotificationListener.kt    # Android NotificationListenerService
└── notif/AndroidManifest.xml         # Deklarasi service notif (hanya di flavor notif)

assets/
├── icon/                             # Logo in-app & ikon launcher
└── qris/qris_static.jpg              # Gambar QRIS asli toko

tool/generate_icons.py                # Skrip Python (Pillow) pembuat ikon adaptif Android
```

## Menjalankan & Build

```bash
# Ambil dependensi
flutter pub get

# Analisis kode & jalankan unit test
flutter analyze
flutter test

# Build APK Release - Varian dengan pembaca notif BCA otomatis
flutter build apk --release --flavor notif --dart-define=ENABLE_NOTIF_LISTENER=true

# Build APK Release - Varian bersih tanpa izin pembaca notif (mudah diinstal)
flutter build apk --release --flavor clean --dart-define=ENABLE_NOTIF_LISTENER=false
```

Hasil build akan tersimpan di:
- `build/app/outputs/flutter-apk/app-notif-release.apk`
- `build/app/outputs/flutter-apk/app-clean-release.apk`

## Catatan Branch
- **`main`**: versi aktif **Flutter offline POS** (beserta [`kasir-jeils-ui.figcraft`](kasir-jeils-ui.figcraft)).
- **`legacy-web`**: cadangan versi **web/PWA** sebelumnya.

## Catatan Keamanan QRIS
- Aplikasi ini tidak memodifikasi string QRIS asli dan tidak terhubung ke API bank mana pun.
- Untuk varian **`notif`**, pembacaan notifikasi berjalan 100% lokal di perangkat yang sama. Jika menggunakan HP berbeda untuk menerima notifikasi BCA, gunakan varian **`clean`** dan konfirmasi secara manual setelah mengecek notifikasi/mutasi BCA.
