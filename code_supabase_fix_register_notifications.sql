-- ============================================================
--  HireLink — Fix Register RLS + Admin Chat Notifications
--  Jalankan di: Supabase Dashboard → SQL Editor → New Query → Run
--  Aman dijalankan berulang kali.
-- ============================================================


-- ============================================================
-- 1. Perbaiki trigger auto-create profile (simpan birthdate & phone)
-- ============================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, username, email, birthdate, phone, created_at, updated_at)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'username', split_part(NEW.email, '@', 1)),
    NEW.email,
    NULLIF(NEW.raw_user_meta_data->>'birthdate', '')::date,
    NEW.raw_user_meta_data->>'phone',
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$;


-- ============================================================
-- 2. Kolom admin_only pada notifikasi (salinan chat untuk admin)
-- ============================================================
ALTER TABLE public.notifikasi
  ADD COLUMN IF NOT EXISTS admin_only BOOLEAN DEFAULT false;

-- Perbarui RLS agar user biasa tidak melihat notifikasi admin_only
DROP POLICY IF EXISTS "notifikasi: user read own or global" ON public.notifikasi;
CREATE POLICY "notifikasi: user read own or global"
  ON public.notifikasi FOR SELECT
  USING ((user_id IS NULL OR user_id = auth.uid()) AND COALESCE(admin_only, false) = false);


-- ============================================================
-- SELESAI ✓
-- Setelah dijalankan:
--   • Register tidak lagi gagal RLS (profil dibuat via trigger)
--   • Chat perusahaan → pelamar juga muncul di panel admin
-- ============================================================
