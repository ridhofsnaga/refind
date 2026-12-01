# ReFind — Lost & Found Kampus

> *Setiap barang hilang pantas ditemukan.*

**ReFind** adalah aplikasi mobile Android berbasis Flutter dan Supabase untuk melaporkan, mencari, mengklaim, dan mengembalikan barang hilang atau temuan di lingkungan kampus dengan desain **Bold Dark & Playful Bento**.

---

## Teknologi

- **Framework:** Flutter & Dart
- **Backend:** Supabase (Auth, PostgreSQL, Row Level Security, Storage)
- **State Management:** Provider
- **Routing:** GoRouter (dengan route guard autentikasi & role admin)
- **UI & Utilitas:** Google Fonts (`Space Grotesk` & `Inter`), `cached_network_image`, `shimmer`, `percent_indicator`, `image_picker`, `flutter_image_compress`, `intl`, `flutter_dotenv`

---

## 1. Setup Supabase

1. Buat proyek baru di [Supabase Dashboard](https://supabase.com/).
2. Buka **SQL Editor** → **New query**.
3. Salin seluruh isi file [`supabase/schema.sql`](supabase/schema.sql) dan klik **Run**.
   Skrip ini otomatis membuat:
   - Tabel: `categories`, `profiles`, `reports`, `report_contacts`, `claims`, `notifications`
   - Data awal 8 kategori
   - Index dan unique index `uq_one_pending_claim`
   - Trigger `handle_new_user()`, `trg_reports_updated`, `trg_notify_new_claim`
   - RPC atomik: `get_public_profiles`, `approve_claim`, `reject_claim`, `cancel_approved_claim`
   - Kebijakan Row Level Security (RLS) termasuk perlindungan kontak di `report_contacts`
   - Storage buckets: `item-images` (public), `profile-images` (public), `claim-proofs` (private) + policies
4. *(Opsional untuk pengujian cepat)* Di **Authentication → Providers → Email**, Anda dapat mematikan *Confirm email* selama tahap pengembangan agar registrasi langsung masuk ke aplikasi.
5. **Menjadikan Akun sebagai Admin:**
   Daftar akun terlebih dahulu lewat aplikasi, lalu jalankan di SQL Editor:
   ```sql
   update public.profiles
   set role = 'admin'
   where id = '<UUID_USER_DARI_AUTH_USERS>';
   ```

---

## 2. Konfigurasi `.env`

1. Salin `.env.example` menjadi `.env`:
   ```bash
   cp .env.example .env
   ```
2. Isi dengan **Project URL** dan **anon public key** dari **Supabase Dashboard → Project Settings → API**:
   ```env
   SUPABASE_URL=https://xxxxxxxxxxxx.supabase.co
   SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
   ```
> **Keamanan:** Jangan pernah memasukkan `service_role` key ke aplikasi Flutter dan jangan meng-commit file `.env` ke Git (`.env` sudah masuk di `.gitignore`).

---

## 3. Menjalankan Aplikasi

1. Pasang dependensi:
   ```bash
   flutter pub get
   ```
2. Jalankan analisis statis & pengujian:
   ```bash
   flutter analyze
   flutter test
   ```
3. Jalankan emulator Android dan jalankan aplikasi:
   ```bash
   flutter emulators --launch Medium_Phone_API_36.1
   flutter run
   ```

---

## Struktur Folder

```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── constants/        # app_constants.dart, app_routes.dart
│   ├── theme/            # app_colors.dart, app_text_styles.dart, app_theme.dart
│   ├── utils/            # validators.dart, date_formatter.dart, image_helper.dart
│   └── widgets/          # primary_button, secondary_button, item_card, status_chip,
│                         # category_chip, segmented_control, striped_progress_bar,
│                         # stat_card, floating_nav, bottom_sheet_panel, input_field,
│                         # empty_state, error_state, skeleton_loader
├── models/               # category_model, profile_model, report_model, claim_model, notification_model
├── services/             # supabase_service.dart
├── repositories/         # error_mapper, auth, profile, report, claim, admin
├── providers/            # auth, report, claim, my_reports, profile, admin
└── screens/              # splash, onboarding, auth, home, report, detail, claim, my_reports, profile, admin
```
