# Product Requirements Document (PRD) – ReFind

> **Product:** ReFind
> **Tagline:** *Every Lost Item Deserves to Be Found.*
> **Product type:** Lost & Found Mobile Application
> **Platform:** Android
> **Project:** UTS Praktikum Mobile Programming
> **Technology:** Flutter, Dart, Supabase, PostgreSQL
> **Versi:** 2.0 (Revisi) | **Status:** Ready for Design & Development

---

## 0. Ringkasan Perubahan dari Versi 1.0

| # | Perubahan | Alasan |
|---|---|---|
| 1 | Konsep desain diganti ke **Bold Dark UI** (dark mode, aksen lime, ungu, bento card) mengikuti gambar referensi | Sesuai permintaan referensi visual |
| 2 | Color palette, typography, komponen UI, dan design token ditulis ulang | Agar langsung bisa dipakai di Figma dan `ThemeData` Flutter |
| 3 | Ditambahkan **User Stories**, **Success Metrics**, dan **Risks** | PRD v1 belum memuat tolok ukur keberhasilan dan risiko |
| 4 | Memperbaiki inkonsistensi: "lima tabel" vs "empat tabel", FR-09 yang belum mencakup proses review klaim, admin tanpa layar | Dokumen harus konsisten |
| 5 | Menambahkan FR baru: **Review Klaim** (FR-10), **Tandai Selesai**, **Admin Panel dalam aplikasi** | Acceptance criteria #9 sebelumnya tidak punya FR pendukung |
| 6 | Menambahkan **alur status** yang jelas antara status laporan dan status klaim | Sebelumnya status `Claimed` dan `Pending` bisa membingungkan |
| 7 | Database: skema SQL, index, constraint, trigger, dan **RLS policy** contoh | v1 hanya menyebut RLS tanpa detail |
| 8 | Privasi kontak: kontak hanya terbuka untuk pemilik laporan, admin, dan pengklaim yang disetujui | Mencegah penyalahgunaan nomor telepon |
| 9 | Ditambahkan aturan validasi, batas ukuran foto, empty/loading/error state | Mengurangi bug dan ambiguitas saat implementasi |
| 10 | Timeline dan roadmap disesuaikan dengan beban UI yang baru | Desain dark/bold butuh komponen kustom |

---

## 1. Product Overview

### 1.1 Deskripsi Produk

**ReFind** adalah aplikasi mobile yang membantu pengguna melaporkan, mencari, dan menemukan kembali barang yang hilang atau ditemukan di lingkungan kampus.

Pengguna dapat mempublikasikan laporan lengkap dengan foto, nama barang, deskripsi, kategori, lokasi, dan tanggal kejadian. Pengguna lain dapat menelusuri laporan, mengajukan klaim kepemilikan dengan bukti, lalu berkoordinasi dengan pelapor hingga barang kembali ke pemiliknya.

### 1.2 Latar Belakang Masalah

Kehilangan barang sering terjadi di kampus: dompet, KTM, kunci, botol minum, hingga perangkat elektronik. Informasi biasanya hanya disebarkan lewat grup WhatsApp, media sosial, atau pengumuman langsung.

Keterbatasan cara tersebut:

- Informasi cepat tertimbun pesan lain.
- Laporan lama sulit dicari kembali.
- Tidak ada pengelompokan berdasarkan kategori atau lokasi.
- Informasi tersebar di banyak platform.
- Tidak ada proses verifikasi kepemilikan yang terstruktur, sehingga barang berisiko diambil orang yang salah.

ReFind menjadi satu platform terpusat dengan proses pelaporan, pencarian, klaim, dan penyelesaian yang jelas.

### 1.3 Product Vision

Menjadi platform digital yang memudahkan sivitas kampus menemukan kembali barang yang hilang melalui sistem pelaporan dan pencarian yang terorganisir, praktis, dan terpercaya.

### 1.4 Target Pengguna

| Segmen | Kebutuhan Utama |
|---|---|
| Mahasiswa | Melapor kehilangan dengan cepat dan mencari barang yang ditemukan orang lain |
| Dosen & tenaga kependidikan | Mengembalikan barang temuan tanpa harus mencari pemiliknya satu per satu |
| Pengunjung kampus | Melapor dan mencari barang selama berada di kampus |
| Masyarakat umum | Tahap pengembangan berikutnya |

### 1.5 Success Metrics (untuk evaluasi UTS dan lanjutan)

| Metrik | Target |
|---|---|
| Alur utama (daftar → buat laporan → lihat di beranda) dapat diselesaikan tanpa error | 100% pada pengujian manual |
| Waktu membuat laporan (dari tombol Create hingga terkirim) | Kurang dari 90 detik |
| Waktu muat daftar beranda pada jaringan normal | Kurang dari 3 detik |
| Jumlah skenario uji (acceptance criteria) yang lolos | 11 dari 11 |
| Rasio laporan berstatus Resolved terhadap seluruh laporan (pasca peluncuran) | Dipantau, target ditentukan setelah data awal |

### 1.6 Platform dan Teknologi

| Komponen | Teknologi |
|---|---|
| Platform | Android Mobile (minimum Android 8.0 / API 26) |
| Framework | Flutter (stable terbaru) |
| Bahasa | Dart |
| Backend | Supabase |
| Database | PostgreSQL |
| Authentication | Supabase Auth |
| Image Storage | Supabase Storage |
| UI/UX Design | Figma |
| IDE | VS Code / Android Studio |

---

## 2. Product Scope

### 2.1 MVP (Fokus UTS)

1. Registrasi, login, dan logout.
2. Onboarding dan beranda (dashboard).
3. Melihat daftar laporan Lost dan Found.
4. Membuat laporan barang hilang.
5. Membuat laporan barang ditemukan.
6. Upload foto barang.
7. Pencarian dan filter.
8. Detail laporan.
9. Pengajuan klaim kepemilikan.
10. Review klaim (setujui/tolak) oleh pemilik laporan.
11. Profil pengguna.
12. Riwayat laporan milik pengguna.
13. Ubah, hapus, dan tandai selesai laporan sendiri.
14. Moderasi dasar oleh admin (hapus laporan, tutup laporan).

### 2.2 Di Luar Scope MVP (Future Development)

- Real-time chat, push notification, Google Maps, verifikasi identitas mahasiswa, sistem reputasi, dashboard admin web, Smart Matching, dan pengenalan gambar.

> **Catatan:** Prioritaskan MVP. Fitur tambahan tidak perlu dipaksakan jika waktu terbatas.

---

## 3. User Roles

### 3.1 User

- Registrasi dan login.
- Melihat semua laporan aktif.
- Membuat laporan Lost dan Found.
- Mengedit, menghapus, dan menandai selesai laporan sendiri.
- Mengajukan klaim pada laporan orang lain (bukan laporan sendiri).
- Menyetujui atau menolak klaim yang masuk ke laporannya.
- Melihat riwayat laporan dan klaim.
- Mengelola profil.

### 3.2 Admin

- Melihat seluruh laporan (termasuk berstatus Closed).
- Menghapus atau menutup laporan yang melanggar.
- Melihat daftar pengguna dan klaim.
- Menangani laporan yang dilaporkan pengguna (report abuse, opsional).

Implementasi UTS: admin adalah akun biasa dengan `role = 'admin'` di tabel `profiles`. Menu **Admin** hanya tampil di dalam aplikasi yang sama bila role admin. Tidak ada aplikasi admin terpisah.

> **Keamanan:** Pengguna biasa tidak boleh mengubah kolom `role` miliknya sendiri. Lihat Bagian 7.4.

---

## 4. User Stories

| ID | Sebagai | Saya ingin | Agar |
|---|---|---|---|
| US-01 | Pengguna | Membuat laporan barang hilang beserta foto | Orang lain bisa mengenali barang saya |
| US-02 | Penemu | Membuat laporan barang temuan dengan cepat | Pemilik bisa menemukannya |
| US-03 | Pengguna | Mencari berdasarkan nama, kategori, dan lokasi | Tidak perlu menggulir semua laporan |
| US-04 | Pemilik barang | Mengajukan klaim dengan bukti ciri khusus | Penemu yakin barang itu milik saya |
| US-05 | Pelapor | Menyetujui atau menolak klaim | Barang tidak jatuh ke orang yang salah |
| US-06 | Pelapor | Menandai laporan selesai | Laporan tidak menyesatkan pengguna lain |
| US-07 | Pengguna | Melihat status semua laporan saya | Saya tahu perkembangan terbaru |
| US-08 | Admin | Menghapus laporan yang tidak pantas | Platform tetap aman dan bersih |

---

## 5. Functional Requirements

| ID | Fitur | Deskripsi | Prioritas |
|---|---|---|---|
| FR-01 | Authentication | Registrasi, login, logout, sesi tersimpan | Tinggi |
| FR-02 | Onboarding | Layar pengantar bagi pengguna baru (sekali tampil) | Rendah |
| FR-03 | Dashboard | Greeting, statistik ringkas, kategori, tab Lost/Found, daftar terbaru | Tinggi |
| FR-04 | Lost Report | Membuat laporan barang hilang | Tinggi |
| FR-05 | Found Report | Membuat laporan barang ditemukan | Tinggi |
| FR-06 | Image Upload | Unggah 1 foto utama (kamera atau galeri) | Tinggi |
| FR-07 | Search | Cari berdasarkan nama barang | Tinggi |
| FR-08 | Filter | Filter kategori, tipe, status, dan lokasi | Tinggi |
| FR-09 | Detail Item | Informasi lengkap laporan | Tinggi |
| FR-10 | Claim Item | Mengajukan klaim dengan bukti kepemilikan | Tinggi |
| FR-11 | Review Claim | Pelapor menyetujui atau menolak klaim | Tinggi |
| FR-12 | My Reports | Daftar laporan dan klaim milik pengguna | Tinggi |
| FR-13 | Edit Report | Ubah laporan sendiri (selama belum Resolved) | Tinggi |
| FR-14 | Delete Report | Hapus laporan sendiri dengan dialog konfirmasi | Tinggi |
| FR-15 | Mark Resolved | Tandai barang sudah kembali | Tinggi |
| FR-16 | Profile | Lihat dan ubah nama, telepon, foto profil | Menengah |
| FR-17 | Admin Moderation | Hapus/tutup laporan, lihat pengguna dan klaim | Menengah |

### 5.1 Authentication

Data registrasi:

- Nama lengkap (wajib, 3–60 karakter).
- Email (wajib, format valid).
- Password (wajib, minimal 8 karakter).
- Nomor telepon (opsional, format Indonesia, contoh `08xxxxxxxxxx`).

Autentikasi dikelola Supabase Auth. Saat registrasi berhasil, baris di `profiles` dibuat otomatis melalui database trigger. Sesi disimpan sehingga pengguna tidak perlu login ulang setiap membuka aplikasi.

### 5.2 Dashboard

Elemen halaman (mengikuti pola layar *Activity Planner* di referensi desain):

- **Header:** avatar, sapaan "Hello, {nama}!", tombol search dan notifikasi (ikon bulat).
- **Judul besar:** "Find your lost items" dengan tipografi tebal.
- **Subtitle ringkas:** "Ada **N laporan baru** hari ini".
- **Segmented control:** All / Lost / Found.
- **Chip kategori** yang dapat digulir horizontal.
- **Bento grid 2 kolom:** kartu laporan terbaru. Kartu pertama atau kartu yang dipilih memakai warna lime sebagai highlight.
- **Floating bottom navigation** (pill melayang).

### 5.3 Lost & Found Report

Field formulir:

| Field | Wajib | Validasi |
|---|---|---|
| Tipe (Lost/Found) | Ya | Dipilih lewat segmented control |
| Item Name | Ya | 3–80 karakter |
| Category | Ya | Pilih dari daftar kategori |
| Description | Ya | 10–500 karakter. Jangan mencantumkan ciri rahasia (misalnya isi dompet) |
| Image | Ya untuk Found, disarankan untuk Lost | JPG/PNG/WebP, maksimal 5 MB, dikompres sebelum upload (lebar maks 1280 px) |
| Location | Ya | 3–100 karakter (teks bebas, contoh "Gedung FMIPA lantai 2") |
| Incident Date | Ya | Tidak boleh di masa depan |
| Contact | Ya | Email atau nomor telepon; default dari profil |

### 5.4 Search & Filter

- Pencarian: nama barang (case-insensitive, `ilike`) dengan debounce 400 ms.
- Filter: kategori, tipe (Lost/Found), status (default Active), lokasi (teks), dan urutan (terbaru/terlama).
- Pagination: 10–20 laporan per halaman (infinite scroll).
- Empty state ketika tidak ada hasil, dengan tombol "Reset filter".

### 5.5 Claim Item

Aturan:

- Tombol **Claim This Item** hanya tampil pada laporan berstatus `active` milik orang lain.
- Satu pengguna hanya boleh punya **satu klaim pending** per laporan.
- Pengklaim wajib mengisi bukti (minimal 20 karakter), foto bukti opsional.

Alur:

1. Pengguna membuka detail laporan.
2. Menekan **Claim This Item**.
3. Mengisi bukti kepemilikan (ciri khusus, isi barang, waktu perkiraan hilang).
4. Sistem menyimpan klaim berstatus `pending`.
5. Pelapor menerima klaim di halaman My Reports (tab *Claims*).
6. Pelapor memilih **Approve** atau **Reject** (dapat menyertakan catatan).
7. Jika disetujui, kontak pelapor terbuka bagi pengklaim, status laporan berubah menjadi `claimed`, dan klaim pending lain otomatis ditolak.
8. Setelah barang diserahkan, pelapor menekan **Mark as Resolved**.

### 5.5.1 Privasi Kontak

Kontak pelapor **tidak ditampilkan publik**. Kontak hanya dapat dilihat oleh: pelapor, admin, dan pengklaim yang klaimnya `approved`.

### 5.6 Status Laporan dan Klaim

**Status laporan:**

| Status | Keterangan | Warna UI |
|---|---|---|
| Active | Laporan terbuka dan dapat diklaim | Cyan |
| Claimed | Ada klaim yang disetujui, menunggu serah terima | Ungu |
| Resolved | Barang sudah kembali ke pemilik | Lime |
| Closed | Ditutup oleh pelapor atau admin | Abu-abu |

**Status klaim:**

| Status | Keterangan | Warna UI |
|---|---|---|
| Pending | Menunggu keputusan pelapor | Amber |
| Approved | Klaim diterima | Lime |
| Rejected | Klaim ditolak | Merah muda |

**Transisi yang diizinkan:**

```text
Laporan:  Active ──(klaim disetujui)──► Claimed ──(diserahkan)──► Resolved
             │                              │
             └──────────(ditutup)───────────┴──► Closed
Klaim:    Pending ──► Approved | Rejected
```

Klaim yang `approved` dapat dibatalkan pelapor (laporan kembali ke `active`) bila serah terima gagal.

---

## 6. User Flow

### 6.1 Authentication Flow

1. Splash Screen.
2. Jika belum pernah membuka aplikasi: Onboarding.
3. Login atau Register.
4. Supabase memverifikasi kredensial.
5. Berhasil → Dashboard. Gagal → pesan error di bawah field terkait.

### 6.2 Lost Item Flow

1. Dashboard → tombol **Create (+)**.
2. Pilih **Lost Item**.
3. Isi formulir dan unggah foto.
4. Kirim laporan.
5. Sistem menyimpan ke Supabase dan menampilkan snackbar sukses.
6. Laporan tampil di Dashboard dan My Reports.

### 6.3 Found Item Flow

Sama seperti 6.2 dengan tipe **Found Item**. Foto wajib dan formulir menampilkan petunjuk tambahan: *"Jangan sebutkan ciri khusus agar pemilik asli dapat membuktikannya."*

### 6.4 Claim Flow

Lihat Bagian 5.5. Ringkasan: Detail → Claim → isi bukti → pelapor review → Approved → serah terima → Resolved.

### 6.5 Edge Cases

| Kasus | Perilaku |
|---|---|
| Koneksi terputus saat submit | Data form dipertahankan, tampil pesan error dengan tombol *Retry* |
| Upload foto gagal | Laporan tidak tersimpan setengah jadi; tampilkan error dan izinkan ulang |
| Laporan dihapus saat klaim berjalan | Klaim ikut terhapus (cascade); pengklaim melihat info "Laporan tidak tersedia" |
| Pengguna mengklaim laporan sendiri | Tombol klaim disembunyikan dan ditolak oleh RLS |
| Klaim ganda | Ditolak oleh unique index |
| Sesi kedaluwarsa | Diarahkan ke Login dengan pesan singkat |

---

## 7. UI/UX Design Requirements

### 7.1 Konsep Desain: *Bold Dark & Playful Bento*

Referensi: tiga layar *Planable* (onboarding, daftar aktivitas, detail tugas) pada gambar yang dilampirkan. ReFind mengadopsi bahasanya dan menerjemahkannya ke konteks barang hilang.

Karakteristik utama:

- **Dark-first:** latar hampir hitam kebiruan, teks putih, aksen neon.
- **Aksen lime yang tegas** untuk elemen terpenting (CTA, kartu highlight, status selesai).
- **Latar ungu penuh** untuk layar onboarding dan panel bawah (bottom sheet) yang naik dari bawah.
- **Bento grid:** kartu persegi panjang tumpul dengan ukuran seragam, satu kartu dibuat lime sebagai fokus.
- **Radius besar:** kartu 24 px, tombol berbentuk pill penuh, panel 32 px.
- **Tipografi besar dan tebal** untuk judul layar, dengan satu kata dibingkai outline pill sebagai penekanan (seperti kata "control" pada referensi).
- **Kartu glass/translucent** dengan kemiringan ringan pada onboarding sebagai elemen dekoratif.
- **Indikator progres** berupa bar bergaris diagonal dan cincin lingkaran kecil untuk menunjukkan progres klaim.
- **Avatar bertumpuk** (stacked avatars) untuk menampilkan pengklaim.
- **Floating bottom navigation** berbentuk pill dengan ikon bulat, tab aktif berwarna lime.
- **Ikon outline sederhana** di dalam kotak bulat kecil pada setiap kartu.

### 7.2 Color Palette

| Nama | Hex | Penggunaan |
|---|---|---|
| Midnight | `#14141A` | Background utama (dark) |
| Surface | `#1E1E26` | Kartu dan panel |
| Surface Elevated | `#2A2A34` | Kartu terangkat, input |
| Lime (Primary Accent) | `#C8F032` | CTA utama, kartu highlight, status Resolved, tab aktif |
| Violet (Secondary) | `#6C3FE0` | Background onboarding, bottom sheet, status Claimed |
| Violet Deep | `#4A29B0` | Gradien dan bayangan ungu |
| Cyan | `#5EEAD4` | Badge, status Active, ikon aksen |
| Text Primary | `#F5F5F7` | Teks utama pada dark |
| Text Secondary | `#9A9AAB` | Teks pendukung |
| Ink on Lime | `#14141A` | Teks di atas warna lime |
| Amber | `#FFB84D` | Status Pending |
| Danger | `#FF6B81` | Error, Rejected, hapus |

Aturan kontras: teks di atas lime selalu `#14141A`; teks di atas ungu selalu putih. Rasio kontras minimal 4.5:1 untuk teks isi.

**Mode terang (opsional, setelah MVP):** background `#F4F1FF`, surface putih, aksen tetap lime dan ungu.

### 7.3 Tipografi

| Elemen | Font | Ukuran / Berat |
|---|---|---|
| Display (judul layar) | Space Grotesk | 36–40 sp / Medium–SemiBold, line height 1.05 |
| Heading kartu | Space Grotesk | 18–20 sp / Medium |
| Body | Inter | 14–16 sp / Regular |
| Label & chip | Inter | 12 sp / Medium |
| Angka statistik (misalnya 24/30) | Space Grotesk | 44 sp / SemiBold |

Package: `google_fonts`. Sediakan fallback `sans-serif`.

### 7.4 Spacing, Radius, dan Elevasi

| Token | Nilai |
|---|---|
| Spacing | 4, 8, 12, 16, 20, 24, 32 |
| Padding layar | 20 |
| Radius kartu | 24 |
| Radius panel/bottom sheet | 32 |
| Radius tombol & chip | 999 (pill) |
| Elevasi | Hampir tanpa bayangan; pemisahan lewat perbedaan warna surface |

### 7.5 Komponen UI

| Komponen | Spesifikasi |
|---|---|
| **Primary Button** | Pill lime, teks gelap, tinggi 56, ikon panah dalam lingkaran gelap di kanan (gaya tombol *Get Started*) |
| **Secondary Button** | Pill outline putih 1.5 px atau surface elevated |
| **Item Card (Bento)** | Persegi panjang radius 24, ikon dalam kotak kecil, judul 2 baris, baris "Lokasi · tanggal", progres tipis di bawah. Varian highlight: latar lime |
| **Status Chip** | Pill kecil dengan titik berwarna dan teks status |
| **Category Chip** | Pill outline; aktif berisi lime |
| **Segmented Control** | Pill dengan indikator lime bergeser |
| **Search Field** | Surface elevated, radius pill, ikon kiri |
| **Progress Bar** | Pill, isi lime bergaris diagonal ungu untuk klaim berjalan |
| **Stat Card** | Kartu lime besar, angka besar "24/30", avatar bertumpuk, bar progres |
| **Bottom Sheet** | Ungu, radius atas 32, handle kecil, dengan header berisi jumlah (misalnya "Claims (3)") dan tombol `+` |
| **Floating Nav** | Pill gelap translucent, 4 ikon bulat, aktif berlatar lime |
| **Input Field** | Surface elevated, radius 16, label kecil di atas, error merah muda di bawah |
| **Empty State** | Ilustrasi sederhana atau ikon besar, judul pendek, tombol aksi |
| **Skeleton Loader** | Kartu abu bergerak (shimmer) menggantikan spinner |

### 7.6 Struktur Halaman dan Padanan dengan Referensi

| Halaman | Deskripsi | Terinspirasi dari |
|---|---|---|
| Splash | Logo ReFind di latar ungu | Layar 1 |
| Onboarding | Latar ungu, kartu glass miring berisi contoh barang, judul besar "Every lost item **deserves** to be found", tombol lime *Get Started* | Layar 1 (*Take control of your schedule*) |
| Login & Register | Dark, field besar, tombol lime pill | Gaya umum |
| Home / Dashboard | Sapaan, judul besar, segmented control, chip kategori, bento grid | Layar 2 (*Activity Planner*) |
| Create Report | Langkah formulir dalam kartu; pemilihan tipe lewat dua kartu besar (Lost = ungu, Found = lime) | Layar 2 |
| Item Detail | Foto besar atas, kartu lime berisi status/progres, bottom sheet ungu berisi daftar klaim dan tombol Claim | Layar 3 |
| Claim Item | Bottom sheet ungu berisi form bukti | Layar 3 |
| My Reports | Tab *Reports* dan *Claims*; daftar kartu dengan cincin progres | Layar 3 (*Goals*) |
| Profile | Avatar, statistik (Total laporan, Resolved), pengaturan, logout | Layar 2 & 3 |
| Admin (khusus admin) | Daftar laporan dan pengguna dengan aksi hapus/tutup | Kartu bento |

### 7.7 Navigasi

**Floating bottom navigation (4 item):** Home, My Reports, Create (+) di tengah dengan tombol lime lebih besar, Profile.

Halaman Claim dan Admin diakses dari Item Detail dan Profile.

### 7.8 Motion dan Interaksi

- Transisi halaman: fade + slide ringan (200–300 ms).
- Kartu: efek *scale* 0.97 saat ditekan.
- Segmented control dan nav pill: animasi geser.
- Bar progres: animasi isi saat layar tampil.
- Hindari animasi berlebihan agar tetap lancar di perangkat Android menengah.

### 7.9 Aksesibilitas

- Area sentuh minimal 48 × 48 dp.
- Jangan mengandalkan warna saja untuk status; selalu sertakan teks pada chip.
- Mendukung ukuran font sistem (text scale hingga 1.3 tanpa terpotong).
- Label semantik (`Semantics`) pada tombol ikon.

### 7.10 Contoh Design Token Flutter

```dart
// core/theme/app_colors.dart
class AppColors {
  static const midnight = Color(0xFF14141A);
  static const surface = Color(0xFF1E1E26);
  static const surfaceElevated = Color(0xFF2A2A34);
  static const lime = Color(0xFFC8F032);
  static const violet = Color(0xFF6C3FE0);
  static const violetDeep = Color(0xFF4A29B0);
  static const cyan = Color(0xFF5EEAD4);
  static const amber = Color(0xFFFFB84D);
  static const danger = Color(0xFFFF6B81);
  static const textPrimary = Color(0xFFF5F5F7);
  static const textSecondary = Color(0xFF9A9AAB);
}

// core/theme/app_theme.dart
final appTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: AppColors.midnight,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.lime,
    onPrimary: AppColors.midnight,
    secondary: AppColors.violet,
    surface: AppColors.surface,
    error: AppColors.danger,
  ),
  textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
    displayLarge: GoogleFonts.spaceGrotesk(fontSize: 40, height: 1.05),
    headlineMedium: GoogleFonts.spaceGrotesk(fontSize: 20),
  ),
);
```

---

## 8. Database Design

ReFind menggunakan PostgreSQL melalui Supabase. MVP memakai **lima tabel utama** (`profiles`, `categories`, `reports`, `report_contacts`, `claims`) dan satu tabel opsional (`notifications`).

### 8.1 Skema Tabel

#### `profiles`

| Field | Type | Keterangan |
|---|---|---|
| id | UUID | PK, FK ke `auth.users` (on delete cascade) |
| full_name | VARCHAR(60) | Nama lengkap |
| phone | VARCHAR(20) | Nomor telepon |
| avatar_url | TEXT | Path foto profil |
| role | VARCHAR(10) | `user` / `admin`, default `user` |
| created_at | TIMESTAMPTZ | Waktu pendaftaran |

Email tidak disalin ke `profiles`; ambil dari `auth.users` agar tidak terjadi data ganda dan tidak ada email yang usang.

#### `categories`

| Field | Type | Keterangan |
|---|---|---|
| id | BIGINT | PK (identity) |
| name | VARCHAR(40) | Nama kategori, unik |
| icon | VARCHAR(40) | Nama ikon |

Data awal: Electronics, Wallet & Money, Documents & ID, Accessories, Clothing, Keys, Bags, Others.

#### `reports`

| Field | Type | Keterangan |
|---|---|---|
| id | UUID | PK |
| user_id | UUID | FK ke `profiles` |
| category_id | BIGINT | FK ke `categories` |
| title | VARCHAR(80) | Nama barang |
| description | TEXT | Deskripsi |
| image_path | TEXT | Path di Supabase Storage |
| type | VARCHAR(5) | `lost` / `found` |
| location | VARCHAR(100) | Lokasi kejadian |
| incident_date | DATE | Tanggal kejadian |
| status | VARCHAR(10) | `active` / `claimed` / `resolved` / `closed` |
| resolved_at | TIMESTAMPTZ | Waktu diselesaikan |
| created_at | TIMESTAMPTZ | Dibuat |
| updated_at | TIMESTAMPTZ | Diperbarui (trigger) |

#### `report_contacts`

| Field | Type | Keterangan |
|---|---|---|
| report_id | UUID | PK, FK ke `reports` (on delete cascade) |
| contact_info | VARCHAR(100) | Kontak pelapor (dilindungi RLS) |

> **Alternatif sederhana:** jika waktu sangat terbatas, `contact_info` boleh tetap di `reports`, tetapi catat bahwa pembatasan hanya di sisi UI dan bukan pengamanan sebenarnya.

#### `claims`

| Field | Type | Keterangan |
|---|---|---|
| id | UUID | PK |
| report_id | UUID | FK ke `reports` (on delete cascade) |
| claimant_id | UUID | FK ke `profiles` |
| message | TEXT | Bukti kepemilikan |
| proof_image_path | TEXT | Foto bukti (opsional) |
| status | VARCHAR(10) | `pending` / `approved` / `rejected` |
| reviewer_note | TEXT | Catatan pelapor (opsional) |
| created_at | TIMESTAMPTZ | Tanggal pengajuan |
| reviewed_at | TIMESTAMPTZ | Tanggal keputusan |

#### `notifications` (opsional)

| Field | Type | Keterangan |
|---|---|---|
| id | UUID | PK |
| user_id | UUID | FK ke `profiles` |
| title | VARCHAR | Judul |
| message | TEXT | Isi |
| is_read | BOOLEAN | Status dibaca |
| created_at | TIMESTAMPTZ | Waktu dibuat |

### 8.2 Relasi

- Profiles 1:N Reports.
- Profiles 1:N Claims.
- Categories 1:N Reports.
- Reports 1:1 Report Contacts.
- Reports 1:N Claims.
- Profiles 1:N Notifications (opsional).

### 8.3 SQL Contoh (inti)

```sql
create table categories (
  id bigint generated always as identity primary key,
  name varchar(40) unique not null,
  icon varchar(40)
);

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name varchar(60) not null,
  phone varchar(20),
  avatar_url text,
  role varchar(10) not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);

create table reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  category_id bigint not null references categories(id),
  title varchar(80) not null,
  description text not null,
  image_path text,
  type varchar(5) not null check (type in ('lost','found')),
  location varchar(100) not null,
  incident_date date not null check (incident_date <= current_date),
  status varchar(10) not null default 'active'
    check (status in ('active','claimed','resolved','closed')),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table report_contacts (
  report_id uuid primary key references reports(id) on delete cascade,
  contact_info varchar(100) not null
);

create table claims (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references reports(id) on delete cascade,
  claimant_id uuid not null references profiles(id) on delete cascade,
  message text not null check (char_length(message) >= 20),
  proof_image_path text,
  status varchar(10) not null default 'pending'
    check (status in ('pending','approved','rejected')),
  reviewer_note text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

-- Index
create index idx_reports_status_created on reports (status, created_at desc);
create index idx_reports_type on reports (type);
create index idx_reports_category on reports (category_id);
create index idx_reports_user on reports (user_id);
create index idx_claims_report on claims (report_id);
create unique index uq_one_pending_claim
  on claims (report_id, claimant_id) where status = 'pending';

-- Trigger updated_at
create or replace function set_updated_at() returns trigger as $$
begin new.updated_at = now(); return new; end;
$$ language plpgsql;

create trigger trg_reports_updated
  before update on reports
  for each row execute function set_updated_at();

-- Trigger profil otomatis saat registrasi
create or replace function handle_new_user() returns trigger as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (new.id,
          coalesce(new.raw_user_meta_data->>'full_name', 'Pengguna'),
          new.raw_user_meta_data->>'phone');
  return new;
end;
$$ language plpgsql security definer set search_path = public;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function handle_new_user();
```

### 8.4 Row Level Security (RLS)

Aktifkan RLS pada semua tabel. Contoh kebijakan:

```sql
alter table profiles enable row level security;
alter table reports enable row level security;
alter table report_contacts enable row level security;
alter table claims enable row level security;

create or replace function is_admin() returns boolean as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'admin');
$$ language sql security definer stable set search_path = public;

-- profiles
create policy "read own profile or admin" on profiles
  for select using (id = auth.uid() or is_admin());
create policy "update own profile" on profiles
  for update using (id = auth.uid())
  with check (id = auth.uid()
    and role = (select role from profiles where id = auth.uid()));
-- Catatan: mencegah user mengubah role sendiri.

-- reports
create policy "read reports" on reports
  for select using (auth.uid() is not null);
create policy "insert own report" on reports
  for insert with check (user_id = auth.uid());
create policy "update own or admin" on reports
  for update using (user_id = auth.uid() or is_admin());
create policy "delete own or admin" on reports
  for delete using (user_id = auth.uid() or is_admin());

-- report_contacts
create policy "contact visible to owner, admin, approved claimant" on report_contacts
  for select using (
    is_admin()
    or exists (select 1 from reports r
               where r.id = report_id and r.user_id = auth.uid())
    or exists (select 1 from claims c
               where c.report_id = report_contacts.report_id
                 and c.claimant_id = auth.uid() and c.status = 'approved')
  );
create policy "owner writes contact" on report_contacts
  for all using (exists (select 1 from reports r
                         where r.id = report_id and r.user_id = auth.uid()))
  with check (exists (select 1 from reports r
                      where r.id = report_id and r.user_id = auth.uid()));

-- claims
create policy "read related claims" on claims
  for select using (
    claimant_id = auth.uid() or is_admin()
    or exists (select 1 from reports r
               where r.id = report_id and r.user_id = auth.uid()));
create policy "claim others' reports" on claims
  for insert with check (
    claimant_id = auth.uid()
    and exists (select 1 from reports r
                where r.id = report_id and r.user_id <> auth.uid()
                  and r.status = 'active'));
create policy "owner reviews claim" on claims
  for update using (
    is_admin()
    or exists (select 1 from reports r
               where r.id = report_id and r.user_id = auth.uid()));
```

> Kebijakan di atas adalah titik awal. Uji setiap kebijakan menggunakan dua akun berbeda sebelum aplikasi dianggap selesai.

### 8.5 Supabase Storage

Gunakan dua bucket:

```text
item-images/      (public read, upload hanya oleh user login)
  ├── lost/{user_id}/{uuid}.jpg
  └── found/{user_id}/{uuid}.jpg
profile-images/   (public read, tulis hanya ke folder milik sendiri)
  └── {user_id}/avatar.jpg
claim-proofs/     (private, hanya pengklaim, pelapor, dan admin)
  └── {claim_id}/{uuid}.jpg
```

Database hanya menyimpan **path** gambar, bukan file. URL dibentuk di aplikasi. Foto dikompres sebelum diunggah (maks 1280 px, kualitas ±80%).

---

## 9. Flutter Application Architecture

### 9.1 Arsitektur

Pemisahan sederhana: Presentation → State Management → Repository → Supabase. Tidak perlu Clean Architecture penuh untuk UTS.

### 9.2 State Management

| Aspek | Provider | Riverpod |
|---|---|---|
| Kemudahan belajar | Mudah | Menengah |
| Fleksibilitas | Baik | Lebih fleksibel |
| Testing | Cukup baik | Baik |

**Rekomendasi:** Provider jika ingin cepat; Riverpod jika ingin struktur lebih rapi. Pilih salah satu.

### 9.3 Package Flutter

| Package | Fungsi |
|---|---|
| `supabase_flutter` | Integrasi Supabase |
| `flutter_riverpod` / `provider` | State management (pilih satu) |
| `go_router` | Navigasi dan route guard |
| `google_fonts` | Space Grotesk dan Inter |
| `image_picker` | Kamera/galeri |
| `flutter_image_compress` | Kompres foto sebelum upload |
| `cached_network_image` | Cache gambar |
| `shimmer` | Skeleton loading |
| `percent_indicator` | Bar dan cincin progres |
| `flutter_svg` | Aset SVG |
| `intl` | Format tanggal (locale `id_ID`) |
| `flutter_dotenv` | Menyimpan URL dan anon key (jangan di-commit) |

### 9.4 Struktur Folder

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/
│   ├── theme/            # app_colors.dart, app_theme.dart, app_text_styles.dart
│   ├── utils/            # validators.dart, date_formatter.dart
│   └── widgets/          # primary_button, item_card, status_chip, stat_card,
│                         # floating_nav, bottom_sheet_panel, empty_state, skeleton
├── models/
├── services/
│   └── supabase_service.dart
├── repositories/
├── providers/
└── screens/
    ├── splash/
    ├── onboarding/
    ├── auth/
    ├── home/
    ├── report/
    ├── detail/
    ├── claim/
    ├── my_reports/
    ├── profile/
    └── admin/
```

---

## 10. Non-Functional Requirements

| ID | Kebutuhan | Deskripsi |
|---|---|---|
| NFR-01 | Performance | Daftar dimuat paginasi; gambar di-cache dan dikompres; target muat awal < 3 detik |
| NFR-02 | Security | Password dikelola Supabase Auth; kunci `service_role` tidak pernah ada di aplikasi |
| NFR-03 | Authorization | RLS di database, bukan hanya pembatasan UI |
| NFR-04 | Usability | Alur buat laporan ≤ 4 layar; kontras warna memenuhi 4.5:1 |
| NFR-05 | Compatibility | Android 8.0+ dan berbagai ukuran layar |
| NFR-06 | Reliability | Penanganan error jaringan, retry, dan state loading/empty/error di setiap daftar |
| NFR-07 | Data Integrity | Constraint CHECK, FK, dan unique index |
| NFR-08 | Privacy | Kontak hanya terbuka sesuai Bagian 5.5.1; foto profil dan data pribadi minimal |
| NFR-09 | Maintainability | Widget dan token desain dipusatkan di `core/` |
| NFR-10 | Localization | Bahasa antarmuka Indonesia; format tanggal `dd MMM yyyy` |

---

## 11. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Desain dark/bold butuh banyak widget kustom | Waktu UI membengkak | Bangun komponen inti lebih dulu (Bagian 7.5), gunakan ulang di semua layar |
| Konfigurasi RLS salah | Data bocor atau fitur gagal | Uji dengan dua akun; tulis checklist RLS |
| Penyalahgunaan kontak pelapor | Spam/penipuan | Kontak dikunci hingga klaim disetujui |
| Foto terlalu besar | Upload lambat | Kompresi dan batas 5 MB |
| Klaim palsu | Barang jatuh ke orang salah | Bukti wajib, pelapor menentukan, serah terima tatap muka di area kampus |
| Waktu pengerjaan terbatas | Fitur tidak selesai | Prioritas: auth → laporan → detail → klaim; fitur menengah dipotong lebih dulu |

---

## 12. MVP Acceptance Criteria

| No. | Kriteria Keberhasilan |
|---|---|
| 1 | Pengguna berhasil registrasi, login, dan logout |
| 2 | Pengguna dapat melihat daftar laporan di Dashboard |
| 3 | Pengguna dapat membuat laporan Lost |
| 4 | Pengguna dapat membuat laporan Found |
| 5 | Pengguna dapat mengunggah foto barang |
| 6 | Pengguna dapat mencari dan memfilter laporan |
| 7 | Pengguna dapat melihat detail laporan |
| 8 | Pengguna dapat mengajukan klaim pada laporan orang lain |
| 9 | Pelapor dapat menyetujui atau menolak klaim, dan kontak terbuka hanya setelah disetujui |
| 10 | Pengguna dapat mengedit, menghapus, dan menandai selesai laporan miliknya |
| 11 | Pengguna dapat melihat profil dan riwayat laporan |
| 12 | Pengguna tidak dapat mengubah atau menghapus laporan milik orang lain (diuji dengan dua akun) |
| 13 | Antarmuka mengikuti design system Bagian 7 (warna, tipografi, komponen utama) |

---

## 13. Development Roadmap

| Tahap | Aktivitas | Prioritas |
|---|---|---|
| 1 | Desain UI/UX di Figma (design system dahulu, lalu layar) | Tinggi |
| 2 | Setup Flutter, Supabase, theme, dan komponen inti | Tinggi |
| 3 | Authentication dan onboarding | Tinggi |
| 4 | Dashboard (bento grid, search, filter) | Tinggi |
| 5 | CRUD laporan dan upload foto | Tinggi |
| 6 | Detail, klaim, dan review klaim | Tinggi |
| 7 | My Reports dan Profile | Tinggi |
| 8 | Admin dan penyempurnaan visual | Menengah |
| 9 | Testing (dua akun, RLS, error state) dan debugging | Tinggi |

### Estimasi Timeline 3 Minggu

| Periode | Aktivitas |
|---|---|
| Minggu 1 | Design system + layar utama di Figma, setup project, database + RLS, authentication |
| Minggu 2 | Dashboard, CRUD laporan, upload foto, search/filter |
| Minggu 3 | Detail, klaim dan review, profile, testing, polesan UI, finalisasi |

Timeline dapat disesuaikan dengan tenggat UTS.

---

## 14. Future Development

| Fitur | Deskripsi |
|---|---|
| Smart Matching | Mencocokkan laporan Lost dan Found berdasarkan nama, kategori, deskripsi, dan lokasi |
| AI Image Recognition | Mengenali objek dari foto barang |
| Google Maps | Menampilkan titik lokasi kehilangan/penemuan |
| Real-time Chat | Komunikasi langsung antar pengguna |
| Push Notification | Pemberitahuan klaim dan kecocokan laporan (FCM) |
| Campus Verification | Verifikasi dengan email institusi |
| Reward System | Poin atau lencana bagi penolong |
| Light Mode | Varian tema terang dengan token yang sama |

---

## 15. Ringkasan Spesifikasi Produk

| Spesifikasi | Detail |
|---|---|
| Nama Aplikasi | ReFind |
| Jenis | Lost & Found Mobile Application |
| Platform | Android (API 26+) |
| Framework / Bahasa | Flutter / Dart |
| Backend & Database | Supabase / PostgreSQL |
| Auth & Storage | Supabase Auth & Storage |
| Roles | User & Admin |
| State Management | Riverpod atau Provider |
| Gaya Desain | Bold Dark UI, aksen lime & ungu, bento card, floating nav |
| Font | Space Grotesk & Inter |
| Target Pengguna | Lingkungan kampus |

### Core Features

- Authentication dan Onboarding.
- Lost & Found Reporting dengan foto.
- Search & Filter.
- Item Details.
- Claim dan Review Claim dengan perlindungan kontak.
- My Reports dan Mark Resolved.
- User Profile.
- Admin Moderation.

---

## 16. Langkah Berikutnya

1. Buat **design system di Figma** (warna, tipografi, komponen Bagian 7.5).
2. Rancang layar berurutan: Splash → Onboarding → Login → Register → Home → Create Report → Item Detail → Claim → My Reports → Profile → Admin.
3. Jalankan SQL Bagian 8.3 dan 8.4 di Supabase, lalu uji RLS dengan dua akun.
4. Siapkan project Flutter dengan struktur folder Bagian 9.4 dan implementasikan `app_theme.dart`.
5. Kerjakan fitur sesuai urutan roadmap.

---

**Dokumen:** Product Requirements Document (PRD) – ReFind
**Versi:** 2.0
**Status:** Ready for Design & Development
**Platform Pengembangan:** Flutter & Dart
