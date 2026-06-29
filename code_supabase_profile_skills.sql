-- ============================================================
--  HireLink — Profile: Keahlian, Bahasa, Sertifikat
--  Jalankan di: Supabase Dashboard → SQL Editor → Run
-- ============================================================

CREATE TABLE IF NOT EXISTS public.skills (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  profile_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  nama       TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.languages (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  profile_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  nama       TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.certificates (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  profile_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  nama       TEXT,
  file_url   TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.skills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.languages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.certificates ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "skills: owner all" ON public.skills;
CREATE POLICY "skills: owner all"
  ON public.skills FOR ALL
  USING (auth.uid() = profile_id)
  WITH CHECK (auth.uid() = profile_id);

DROP POLICY IF EXISTS "skills: public read" ON public.skills;
CREATE POLICY "skills: public read"
  ON public.skills FOR SELECT USING (true);

DROP POLICY IF EXISTS "languages: owner all" ON public.languages;
CREATE POLICY "languages: owner all"
  ON public.languages FOR ALL
  USING (auth.uid() = profile_id)
  WITH CHECK (auth.uid() = profile_id);

DROP POLICY IF EXISTS "languages: public read" ON public.languages;
CREATE POLICY "languages: public read"
  ON public.languages FOR SELECT USING (true);

DROP POLICY IF EXISTS "certificates: owner all" ON public.certificates;
CREATE POLICY "certificates: owner all"
  ON public.certificates FOR ALL
  USING (auth.uid() = profile_id)
  WITH CHECK (auth.uid() = profile_id);

DROP POLICY IF EXISTS "certificates: public read" ON public.certificates;
CREATE POLICY "certificates: public read"
  ON public.certificates FOR SELECT USING (true);

INSERT INTO storage.buckets (id, name, public)
VALUES ('certificates', 'certificates', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "certificates: public read" ON storage.objects;
DROP POLICY IF EXISTS "certificates: authenticated upload" ON storage.objects;
DROP POLICY IF EXISTS "certificates: owner delete" ON storage.objects;

CREATE POLICY "certificates: public read"
  ON storage.objects FOR SELECT USING (bucket_id = 'certificates');

CREATE POLICY "certificates: authenticated upload"
  ON storage.objects FOR INSERT
  WITH CHECK (bucket_id = 'certificates' AND auth.role() = 'authenticated');

CREATE POLICY "certificates: owner delete"
  ON storage.objects FOR DELETE
  USING (bucket_id = 'certificates' AND auth.role() = 'authenticated');
