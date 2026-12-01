-- ============================================================================
-- ReFind - Lost & Found Kampus
-- Skema Database PostgreSQL, Index, Trigger, RPC, RLS Policy, dan Storage
-- Jalankan seluruh skrip ini di Supabase Dashboard -> SQL Editor.
-- ============================================================================

-- Ekstensi UUID
create extension if not exists "pgcrypto";

-- ============================================================================
-- 1. TABEL UTAMA
-- ============================================================================

create table if not exists public.categories (
  id bigint generated always as identity primary key,
  name varchar(40) unique not null,
  icon varchar(40) not null default 'category'
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name varchar(60) not null,
  phone varchar(20),
  avatar_url text,
  role varchar(10) not null default 'user' check (role in ('user', 'admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  category_id bigint not null references public.categories(id),
  title varchar(80) not null check (char_length(trim(title)) >= 3),
  description text not null check (char_length(trim(description)) >= 10),
  image_path text,
  type varchar(5) not null check (type in ('lost', 'found')),
  location varchar(100) not null check (char_length(trim(location)) >= 3),
  incident_date date not null check (incident_date <= current_date),
  status varchar(10) not null default 'active'
    check (status in ('active', 'claimed', 'resolved', 'closed')),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.report_contacts (
  report_id uuid primary key references public.reports(id) on delete cascade,
  contact_info varchar(100) not null
);

create table if not exists public.claims (
  id uuid primary key default gen_random_uuid(),
  report_id uuid not null references public.reports(id) on delete cascade,
  claimant_id uuid not null references public.profiles(id) on delete cascade,
  message text not null check (char_length(trim(message)) >= 20),
  proof_image_path text,
  status varchar(10) not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  reviewer_note text,
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title varchar(120) not null,
  message text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- ============================================================================
-- 2. SEED DATA KATEGORI (PRD Bagian 8.1)
-- ============================================================================

insert into public.categories (name, icon) values
  ('Electronics', 'devices'),
  ('Wallet & Money', 'wallet'),
  ('Documents & ID', 'badge'),
  ('Accessories', 'watch'),
  ('Clothing', 'checkroom'),
  ('Keys', 'key'),
  ('Bags', 'backpack'),
  ('Others', 'category')
on conflict (name) do nothing;

-- ============================================================================
-- 3. INDEX & UNIQUE CONSTRAINT
-- ============================================================================

create index if not exists idx_reports_status_created
  on public.reports (status, created_at desc);

create index if not exists idx_reports_type
  on public.reports (type);

create index if not exists idx_reports_category
  on public.reports (category_id);

create index if not exists idx_reports_user
  on public.reports (user_id);

create index if not exists idx_claims_report
  on public.claims (report_id);

create index if not exists idx_claims_claimant
  on public.claims (claimant_id);

-- Satu pengguna hanya boleh punya satu klaim pending per laporan
create unique index if not exists uq_one_pending_claim
  on public.claims (report_id, claimant_id)
  where status = 'pending';

create index if not exists idx_notifications_user
  on public.notifications (user_id, created_at desc);

-- ============================================================================
-- 4. TRIGGER & FUNGSI BANTU
-- ============================================================================

create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_reports_updated on public.reports;
create trigger trg_reports_updated
  before update on public.reports
  for each row execute function public.set_updated_at();

-- Buat baris profiles otomatis saat user mendaftar via Supabase Auth
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'), ''), 'Pengguna Kampus'),
    nullif(trim(new.raw_user_meta_data->>'phone'), '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Cek apakah user saat ini adalah admin
create or replace function public.is_admin()
returns boolean as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$ language sql security definer stable set search_path = public;

-- Ambil nama dan avatar publik tanpa membocorkan nomor telepon atau role
create or replace function public.get_public_profiles(user_ids uuid[])
returns table (
  id uuid,
  full_name varchar(60),
  avatar_url text
) as $$
  select p.id, p.full_name, p.avatar_url
  from public.profiles p
  where auth.uid() is not null
    and p.id = any(user_ids);
$$ language sql security definer stable set search_path = public;

-- Trigger notifikasi otomatis saat ada klaim baru masuk
create or replace function public.notify_on_new_claim()
returns trigger as $$
declare
  v_owner_id uuid;
  v_title varchar(80);
begin
  select user_id, title into v_owner_id, v_title
  from public.reports
  where id = new.report_id;

  if v_owner_id is not null and v_owner_id <> new.claimant_id then
    insert into public.notifications (user_id, title, message)
    values (
      v_owner_id,
      'Klaim Baru Masuk',
      'Ada pengajuan klaim baru untuk laporan "' || v_title || '". Segera tinjau buktinya.'
    );
  end if;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

drop trigger if exists trg_notify_new_claim on public.claims;
create trigger trg_notify_new_claim
  after insert on public.claims
  for each row execute function public.notify_on_new_claim();

-- RPC atomik untuk menyetujui klaim:
-- 1. Ubah klaim terpilih -> approved
-- 2. Ubah status laporan -> claimed
-- 3. Tolak klaim pending lain pada laporan yang sama
-- 4. Kirim notifikasi ke pengklaim
create or replace function public.approve_claim(
  p_claim_id uuid,
  p_note text default null
)
returns void as $$
declare
  v_report_id uuid;
  v_claimant_id uuid;
  v_owner_id uuid;
  v_title varchar(80);
  v_report_status varchar(10);
begin
  select c.report_id, c.claimant_id, r.user_id, r.title, r.status
    into v_report_id, v_claimant_id, v_owner_id, v_title, v_report_status
  from public.claims c
  join public.reports r on r.id = c.report_id
  where c.id = p_claim_id;

  if v_report_id is null then
    raise exception 'Klaim tidak ditemukan.';
  end if;

  if v_owner_id <> auth.uid() and not public.is_admin() then
    raise exception 'Anda tidak berwenang meninjau klaim ini.';
  end if;

  if v_report_status <> 'active' then
    raise exception 'Laporan sudah tidak berstatus aktif.';
  end if;

  update public.claims
  set status = 'approved',
      reviewer_note = nullif(trim(p_note), ''),
      reviewed_at = now()
  where id = p_claim_id and status = 'pending';

  if not found then
    raise exception 'Klaim sudah diproses sebelumnya.';
  end if;

  update public.reports
  set status = 'claimed'
  where id = v_report_id;

  -- Tolak klaim pending lain secara otomatis
  update public.claims
  set status = 'rejected',
      reviewer_note = coalesce(reviewer_note, 'Klaim lain pada laporan ini telah disetujui.'),
      reviewed_at = now()
  where report_id = v_report_id
    and id <> p_claim_id
    and status = 'pending';

  insert into public.notifications (user_id, title, message)
  values (
    v_claimant_id,
    'Klaim Disetujui!',
    'Klaim Anda untuk "' || v_title || '" disetujui. Kontak pelapor kini terbuka.'
  );
end;
$$ language plpgsql security definer set search_path = public;

-- RPC untuk menolak klaim
create or replace function public.reject_claim(
  p_claim_id uuid,
  p_note text default null
)
returns void as $$
declare
  v_claimant_id uuid;
  v_owner_id uuid;
  v_title varchar(80);
begin
  select c.claimant_id, r.user_id, r.title
    into v_claimant_id, v_owner_id, v_title
  from public.claims c
  join public.reports r on r.id = c.report_id
  where c.id = p_claim_id;

  if v_owner_id is null then
    raise exception 'Klaim tidak ditemukan.';
  end if;

  if v_owner_id <> auth.uid() and not public.is_admin() then
    raise exception 'Anda tidak berwenang meninjau klaim ini.';
  end if;

  update public.claims
  set status = 'rejected',
      reviewer_note = nullif(trim(p_note), ''),
      reviewed_at = now()
  where id = p_claim_id and status = 'pending';

  insert into public.notifications (user_id, title, message)
  values (
    v_claimant_id,
    'Klaim Ditolak',
    'Klaim Anda untuk "' || v_title || '" belum dapat disetujui oleh pelapor.'
  );
end;
$$ language plpgsql security definer set search_path = public;

-- RPC untuk membatalkan klaim yang sudah approved bila serah terima gagal (PRD 5.6)
create or replace function public.cancel_approved_claim(
  p_claim_id uuid,
  p_note text default null
)
returns void as $$
declare
  v_report_id uuid;
  v_claimant_id uuid;
  v_owner_id uuid;
  v_title varchar(80);
begin
  select c.report_id, c.claimant_id, r.user_id, r.title
    into v_report_id, v_claimant_id, v_owner_id, v_title
  from public.claims c
  join public.reports r on r.id = c.report_id
  where c.id = p_claim_id and c.status = 'approved';

  if v_report_id is null then
    raise exception 'Klaim yang disetujui tidak ditemukan.';
  end if;

  if v_owner_id <> auth.uid() and not public.is_admin() then
    raise exception 'Anda tidak berwenang membatalkan persetujuan ini.';
  end if;

  update public.claims
  set status = 'rejected',
      reviewer_note = coalesce(nullif(trim(p_note), ''), 'Persetujuan dibatalkan karena serah terima gagal.'),
      reviewed_at = now()
  where id = p_claim_id;

  update public.reports
  set status = 'active'
  where id = v_report_id and status = 'claimed';

  insert into public.notifications (user_id, title, message)
  values (
    v_claimant_id,
    'Persetujuan Klaim Dibatalkan',
    'Pelapor membuka kembali laporan "' || v_title || '" karena serah terima batal.'
  );
end;
$$ language plpgsql security definer set search_path = public;

-- ============================================================================
-- 5. ROW LEVEL SECURITY (RLS)
-- ============================================================================

alter table public.categories enable row level security;
alter table public.profiles enable row level security;
alter table public.reports enable row level security;
alter table public.report_contacts enable row level security;
alter table public.claims enable row level security;
alter table public.notifications enable row level security;

-- Hak akses tabel & fungsi untuk role Supabase (wajib agar RLS bisa dievaluasi)
grant usage on schema public to anon, authenticated;
grant select on table public.categories to anon, authenticated;
grant select, update on table public.profiles to authenticated;
grant select, insert, update, delete on table public.reports to authenticated;
grant select, insert, update, delete on table public.report_contacts to authenticated;
grant select, insert, update on table public.claims to authenticated;
grant select, update on table public.notifications to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.get_public_profiles(uuid[]) to authenticated;
grant execute on function public.approve_claim(uuid, text) to authenticated;
grant execute on function public.reject_claim(uuid, text) to authenticated;
grant execute on function public.cancel_approved_claim(uuid, text) to authenticated;

-- categories
drop policy if exists "read categories" on public.categories;
create policy "read categories" on public.categories
  for select using (true);

-- profiles (user tidak boleh mengubah kolom role miliknya sendiri)
drop policy if exists "read own profile or admin" on public.profiles;
create policy "read own profile or admin" on public.profiles
  for select using (id = auth.uid() or public.is_admin());

drop policy if exists "update own profile" on public.profiles;
create policy "update own profile" on public.profiles
  for update using (id = auth.uid())
  with check (
    id = auth.uid()
    and role = (select role from public.profiles where id = auth.uid())
  );

-- reports
drop policy if exists "read reports" on public.reports;
create policy "read reports" on public.reports
  for select using (auth.uid() is not null);

drop policy if exists "insert own report" on public.reports;
create policy "insert own report" on public.reports
  for insert with check (user_id = auth.uid());

drop policy if exists "update own or admin" on public.reports;
create policy "update own or admin" on public.reports
  for update using (user_id = auth.uid() or public.is_admin());

drop policy if exists "delete own or admin" on public.reports;
create policy "delete own or admin" on public.reports
  for delete using (user_id = auth.uid() or public.is_admin());

-- report_contacts (privasi kontak: hanya pelapor, admin, dan pengklaim approved)
drop policy if exists "contact visible to owner, admin, approved claimant" on public.report_contacts;
create policy "contact visible to owner, admin, approved claimant" on public.report_contacts
  for select using (
    public.is_admin()
    or exists (
      select 1 from public.reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
    or exists (
      select 1 from public.claims c
      where c.report_id = report_contacts.report_id
        and c.claimant_id = auth.uid()
        and c.status = 'approved'
    )
  );

drop policy if exists "owner writes contact" on public.report_contacts;
create policy "owner writes contact" on public.report_contacts
  for all using (
    exists (
      select 1 from public.reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  );

-- claims
drop policy if exists "read related claims" on public.claims;
create policy "read related claims" on public.claims
  for select using (
    claimant_id = auth.uid()
    or public.is_admin()
    or exists (
      select 1 from public.reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  );

drop policy if exists "claim others reports" on public.claims;
create policy "claim others reports" on public.claims
  for insert with check (
    claimant_id = auth.uid()
    and exists (
      select 1 from public.reports r
      where r.id = report_id
        and r.user_id <> auth.uid()
        and r.status = 'active'
    )
  );

drop policy if exists "owner reviews claim" on public.claims;
create policy "owner reviews claim" on public.claims
  for update using (
    public.is_admin()
    or exists (
      select 1 from public.reports r
      where r.id = report_id and r.user_id = auth.uid()
    )
  );

-- notifications
drop policy if exists "read own notifications" on public.notifications;
create policy "read own notifications" on public.notifications
  for select using (user_id = auth.uid());

drop policy if exists "update own notifications" on public.notifications;
create policy "update own notifications" on public.notifications
  for update using (user_id = auth.uid());

-- ============================================================================
-- 6. SUPABASE STORAGE BUCKETS & POLICIES
-- ============================================================================

insert into storage.buckets (id, name, public)
values
  ('item-images', 'item-images', true),
  ('profile-images', 'profile-images', true),
  ('claim-proofs', 'claim-proofs', false)
on conflict (id) do nothing;

-- item-images: baca publik, upload hanya di folder lost/{uid}/ atau found/{uid}/
drop policy if exists "Public read item images" on storage.objects;
create policy "Public read item images" on storage.objects
  for select using (bucket_id = 'item-images');

drop policy if exists "Auth upload item images" on storage.objects;
create policy "Auth upload item images" on storage.objects
  for insert with check (
    bucket_id = 'item-images'
    and auth.uid() is not null
    and (storage.foldername(name))[1] in ('lost', 'found')
    and (storage.foldername(name))[2] = auth.uid()::text
  );

drop policy if exists "Owner delete item images" on storage.objects;
create policy "Owner delete item images" on storage.objects
  for delete using (
    bucket_id = 'item-images'
    and (
      (storage.foldername(name))[2] = auth.uid()::text
      or public.is_admin()
    )
  );

-- profile-images: baca publik, tulis hanya di folder {uid}/
drop policy if exists "Public read profile images" on storage.objects;
create policy "Public read profile images" on storage.objects
  for select using (bucket_id = 'profile-images');

drop policy if exists "Owner manage profile images" on storage.objects;
create policy "Owner manage profile images" on storage.objects
  for all using (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'profile-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- claim-proofs: PRIVATE! Hanya pengklaim, pemilik laporan terkait, dan admin
drop policy if exists "Auth upload own claim proof" on storage.objects;
create policy "Auth upload own claim proof" on storage.objects
  for insert with check (
    bucket_id = 'claim-proofs'
    and auth.uid() is not null
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Authorized read claim proofs" on storage.objects;
create policy "Authorized read claim proofs" on storage.objects
  for select using (
    bucket_id = 'claim-proofs'
    and (
      public.is_admin()
      or (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1
        from public.claims c
        join public.reports r on r.id = c.report_id
        where c.proof_image_path = storage.objects.name
          and r.user_id = auth.uid()
      )
    )
  );
