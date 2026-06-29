-- ============================================================
--  HireLink — Admin RLS Fix
--  Jalankan di: Supabase Dashboard → SQL Editor → New Query
--
--  Masalah: Admin login hardcoded (tanpa Supabase Auth),
--  sehingga auth.uid() = NULL dan semua RLS policy ditolak.
--
--  Solusi: Izinkan role 'anon' untuk operasi CRUD pada
--  tabel-tabel yang dikelola admin.
-- ============================================================


-- ============================================================
-- KATEGORI — admin bisa tambah/edit/hapus
-- ============================================================
DROP POLICY IF EXISTS "kategori: anon write" ON public.kategori;
CREATE POLICY "kategori: anon write"
  ON public.kategori FOR ALL
  TO anon
  USING (true)
  WITH CHECK (true);


-- ============================================================
-- TIPE PEKERJAAN - admin bisa tambah/edit/hapus
-- ============================================================
CREATE TABLE IF NOT EXISTS public.tipe_pekerjaan (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nama       TEXT NOT NULL,
  value      TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

DROP POLICY IF EXISTS "tipe_pekerjaan: anon write" ON public.tipe_pekerjaan;
CREATE POLICY "tipe_pekerjaan: anon write"
  ON public.tipe_pekerjaan FOR ALL
  TO anon
  USING (true)
  WITH CHECK (true);


-- ============================================================
-- PROFILES — admin bisa baca & hapus semua user
-- ============================================================
DROP POLICY IF EXISTS "profiles: anon read all" ON public.profiles;
CREATE POLICY "profiles: anon read all"
  ON public.profiles FOR SELECT
  TO anon
  USING (true);

DROP POLICY IF EXISTS "profiles: anon delete" ON public.profiles;
CREATE POLICY "profiles: anon delete"
  ON public.profiles FOR DELETE
  TO anon
  USING (true);


-- ============================================================
-- PERUSAHAAN — admin bisa baca & update status verifikasi
-- ============================================================
DROP POLICY IF EXISTS "perusahaan: anon read" ON public.perusahaan;
CREATE POLICY "perusahaan: anon read"
  ON public.perusahaan FOR SELECT
  TO anon
  USING (true);

DROP POLICY IF EXISTS "perusahaan: anon update" ON public.perusahaan;
CREATE POLICY "perusahaan: anon update"
  ON public.perusahaan FOR UPDATE
  TO anon
  USING (true)
  WITH CHECK (true);


-- ============================================================
-- NOTIFIKASI — admin bisa tambah/baca/hapus semua notifikasi
-- ============================================================
DROP POLICY IF EXISTS "notifikasi: anon all" ON public.notifikasi;
CREATE POLICY "notifikasi: anon all"
  ON public.notifikasi FOR ALL
  TO anon
  USING (true)
  WITH CHECK (true);


-- ============================================================
-- LOKER — admin bisa baca & hapus lowongan spam
-- ============================================================
DROP POLICY IF EXISTS "loker: anon read" ON public.loker;
CREATE POLICY "loker: anon read"
  ON public.loker FOR SELECT
  TO anon
  USING (true);

DROP POLICY IF EXISTS "loker: anon delete" ON public.loker;
CREATE POLICY "loker: anon delete"
  ON public.loker FOR DELETE
  TO anon
  USING (true);


-- ============================================================
-- PELAMAR — admin bisa baca semua lamaran
-- ============================================================
DROP POLICY IF EXISTS "pelamar: anon read" ON public.pelamar;
CREATE POLICY "pelamar: anon read"
  ON public.pelamar FOR SELECT
  TO anon
  USING (true);


-- ============================================================
-- SELESAI ✓
-- Sekarang admin (anon) bisa:
--   - CRUD kategori
--   - Baca & hapus profil user
--   - Baca & update status perusahaan
--   - CRUD notifikasi
--   - Baca & hapus loker
--   - Baca semua lamaran
-- ============================================================
