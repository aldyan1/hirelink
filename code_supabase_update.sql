-- ============================================================
--  HireLink — SQL Migration Update (Sesuai PRD Terbaru)
--  Jalankan di: Supabase Dashboard → SQL Editor → New Query → Run
--  Aman dijalankan berulang kali.
-- ============================================================


-- ============================================================
-- 1. TABEL BARU: saved_jobs (Lowongan Disimpan)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.saved_jobs (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  loker_id   UUID NOT NULL REFERENCES public.loker(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, loker_id)
);

-- RLS untuk saved_jobs
ALTER TABLE public.saved_jobs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "saved_jobs: user all own" ON public.saved_jobs;
CREATE POLICY "saved_jobs: user all own"
  ON public.saved_jobs FOR ALL USING (auth.uid() = user_id);


-- ============================================================
-- 2. UPDATE CHECK CONSTRAINT: loker.tipe → tambah 'hybrid'
-- ============================================================
ALTER TABLE public.loker DROP CONSTRAINT IF EXISTS loker_tipe_check;
ALTER TABLE public.loker ADD CONSTRAINT loker_tipe_check
  CHECK (tipe IS NOT NULL AND LENGTH(TRIM(tipe)) > 0);


-- ============================================================
-- 3. UPDATE CHECK CONSTRAINT: perusahaan.status → tambah 'suspended'
-- ============================================================
ALTER TABLE public.perusahaan DROP CONSTRAINT IF EXISTS perusahaan_status_check;
ALTER TABLE public.perusahaan ADD CONSTRAINT perusahaan_status_check
  CHECK (status IN ('pending', 'approved', 'rejected', 'suspended'));


-- ============================================================
-- 4. UPDATE CHECK CONSTRAINT: pelamar.status → tambah 'withdrawn'
-- ============================================================
ALTER TABLE public.pelamar DROP CONSTRAINT IF EXISTS pelamar_status_check;
UPDATE public.pelamar SET status = 'reviewed' WHERE status = 'interview';
ALTER TABLE public.pelamar ADD CONSTRAINT pelamar_status_check
  CHECK (status IN ('menunggu', 'reviewed', 'diterima', 'ditolak', 'withdrawn'));


-- ============================================================
-- 5. STORAGE BUCKET: portfolios
-- ============================================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('portfolios', 'portfolios', true)
ON CONFLICT (id) DO NOTHING;

-- Storage policy untuk portfolios
DROP POLICY IF EXISTS "portfolios: public read"            ON storage.objects;
DROP POLICY IF EXISTS "portfolios: authenticated upload"   ON storage.objects;

CREATE POLICY "portfolios: public read"
  ON storage.objects FOR SELECT USING (bucket_id = 'portfolios');
CREATE POLICY "portfolios: authenticated upload"
  ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'portfolios' AND auth.role() = 'authenticated');


-- ============================================================
-- SELESAI ✓
-- Perubahan:
--   • Tabel baru  : saved_jobs
--   • Constraint  : loker.tipe (+hybrid), perusahaan.status (+suspended),
--                   pelamar.status (+withdrawn)
--   • Bucket baru : portfolios
-- ============================================================


-- ============================================================
-- 6. TABEL BARU: read_notifications (Tracking notifikasi dibaca)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.read_notifications (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  notif_id   UUID NOT NULL REFERENCES public.notifikasi(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, notif_id)
);

-- RLS untuk read_notifications
ALTER TABLE public.read_notifications ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "read_notifications: user all own" ON public.read_notifications;
CREATE POLICY "read_notifications: user all own"
  ON public.read_notifications FOR ALL USING (auth.uid() = user_id);


-- ============================================================
-- 7. KOLOM BARU PADA LOKER: Informasi Tambahan
-- ============================================================
ALTER TABLE public.loker ADD COLUMN IF NOT EXISTS pengalaman TEXT;
ALTER TABLE public.loker ADD COLUMN IF NOT EXISTS pendidikan TEXT;
ALTER TABLE public.loker ADD COLUMN IF NOT EXISTS jam_kerja TEXT;
ALTER TABLE public.loker ADD COLUMN IF NOT EXISTS bahasa TEXT;


-- ============================================================
-- 8. TABEL BARU: jenis_pekerjaan & RELASI LOKER
-- ============================================================
CREATE TABLE IF NOT EXISTS public.jenis_pekerjaan (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nama       TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- RLS untuk jenis_pekerjaan
ALTER TABLE public.jenis_pekerjaan ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "jenis_pekerjaan: public read" ON public.jenis_pekerjaan;
CREATE POLICY "jenis_pekerjaan: public read" ON public.jenis_pekerjaan FOR SELECT USING (true);
DROP POLICY IF EXISTS "jenis_pekerjaan: anon write" ON public.jenis_pekerjaan;
CREATE POLICY "jenis_pekerjaan: anon write" ON public.jenis_pekerjaan FOR ALL TO anon USING (true) WITH CHECK (true);

-- Seed data jenis_pekerjaan
INSERT INTO public.jenis_pekerjaan (nama) VALUES
  ('Full-time'),
  ('Part-time'),
  ('Kontrak'),
  ('Magang')
ON CONFLICT DO NOTHING;

-- Tambah foreign key ke loker
ALTER TABLE public.loker ADD COLUMN IF NOT EXISTS jenis_pekerjaan_id UUID REFERENCES public.jenis_pekerjaan(id) ON DELETE SET NULL;


-- ============================================================
-- 8B. TABEL BARU: tipe_pekerjaan
-- ============================================================
CREATE TABLE IF NOT EXISTS public.tipe_pekerjaan (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  nama       TEXT NOT NULL,
  value      TEXT NOT NULL UNIQUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.tipe_pekerjaan ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "tipe_pekerjaan: public read" ON public.tipe_pekerjaan;
CREATE POLICY "tipe_pekerjaan: public read"
  ON public.tipe_pekerjaan FOR SELECT USING (true);
DROP POLICY IF EXISTS "tipe_pekerjaan: anon write" ON public.tipe_pekerjaan;
CREATE POLICY "tipe_pekerjaan: anon write"
  ON public.tipe_pekerjaan FOR ALL TO anon USING (true) WITH CHECK (true);
DROP POLICY IF EXISTS "tipe_pekerjaan: authenticated write" ON public.tipe_pekerjaan;
CREATE POLICY "tipe_pekerjaan: authenticated write"
  ON public.tipe_pekerjaan FOR ALL TO authenticated USING (true) WITH CHECK (true);

INSERT INTO public.tipe_pekerjaan (nama, value) VALUES
  ('On-site', 'onsite'),
  ('Remote', 'remote'),
  ('Hybrid', 'hybrid')
ON CONFLICT (value) DO NOTHING;


-- ============================================================
-- 9. TAMBAH KOLOM PADA TABEL EXPERIENCE
-- ============================================================
ALTER TABLE public.experience ADD COLUMN IF NOT EXISTS deskripsi TEXT;
ALTER TABLE public.experience ADD COLUMN IF NOT EXISTS is_current BOOLEAN DEFAULT false;
ALTER TABLE public.experience ADD COLUMN IF NOT EXISTS tanggal_mulai TEXT;
ALTER TABLE public.experience ADD COLUMN IF NOT EXISTS tanggal_selesai TEXT;

-- ============================================================
-- 10. TAMBAH KOLOM PADA TABEL PROFILES (LOKASI & DESKRIPSI)
-- ============================================================
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS lokasi TEXT;
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS deskripsi TEXT;

