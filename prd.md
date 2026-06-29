# HIRELINK

## Product Requirements Document (PRD)

### Version 1.0 MVP

---

# 1. Product Overview

HireLink adalah platform rekrutmen modern yang menghubungkan pencari kerja dan perusahaan dalam satu aplikasi.

Satu akun dapat digunakan untuk:

* Mencari pekerjaan
* Melamar pekerjaan
* Membangun profil profesional
* Membuat perusahaan
* Membuka lowongan kerja
* Mengelola pelamar

Tidak ada pemilihan role saat registrasi.

---

# 2. Platform & Technology

## Platform

* Android
* iOS

## Frontend

* Flutter
* GetX

## Backend

* Supabase Auth
* Supabase Database
* Supabase Storage
* Supabase Realtime

---

# 3. Target User

## Job Seeker

* Mahasiswa
* Fresh Graduate
* Profesional

## Recruiter / Company Owner

* Perusahaan
* Startup
* UMKM
* Individu yang merekrut kandidat

## Admin

* Pengelola sistem

---

# 4. Authentication Flow

Splash Screen
↓
Onboarding
↓
Login / Register
↓
Beranda

Tidak ada role saat register.

Semua user memiliki hak yang sama.

Hak recruiter muncul setelah memiliki perusahaan yang telah disetujui admin.

---

# 5. Splash Screen

Menampilkan:

* Logo HireLink
* Nama aplikasi

Durasi:

* 2–3 detik

Flow:

Splash Screen
↓
Cek Session
↓
Login/Register atau Beranda

---

# 6. Onboarding

## Slide 1

Temukan pekerjaan impianmu.

## Slide 2

Bangun profil profesionalmu.

## Slide 3

Temukan kandidat terbaik untuk perusahaanmu.

Action:

* Masuk
* Daftar

---

# 7. User Flow

## Pencari Kerja

Register
↓
Login
↓
Lengkapi Profil
↓
Upload Resume
↓
Cari Lowongan
↓
Lihat Detail
↓
Lamar
↓
Pending
↓
Reviewed
↓
Interview
↓
Accepted / Rejected

---

## Recruiter

Register
↓
Login
↓
Daftarkan Perusahaan
↓
Verifikasi Admin
↓
Dashboard Perusahaan
↓
Buat Lowongan
↓
Kelola Pelamar
↓
Interview
↓
Accepted / Rejected

---

Perubahan Utama
1. Bottom Navigation

Saat ini tertulis:

Beranda
Cari
Lamaran
Notifikasi
Profil

Padahal desain terbaru menggunakan:

Beranda
Cari
Lamaran
Disimpan
Perusahaan

Notifikasi dan Profil dipindahkan ke header.

Revisi
8. Bottom Navigation

🏠 Beranda

🔍 Cari

📄 Lamaran

🔖 Disimpan

🏢 Perusahaan

Header Global

Menampilkan:

Logo HireLink
Search Bar (khusus beranda)
Ikon Notifikasi
Foto Profil
2. Beranda

Kategori yang sekarang berupa bidang pekerjaan:

IT
Design
Marketing

Tidak sesuai desain yang terakhir.

Pada desain terbaru kategori adalah tipe kerja.

Revisi
Kategori
Lowongan Pekerjaan
On-site
Remote
Hybrid
3. Hapus "Rekomendasi Untuk Anda"

Untuk MVP fitur rekomendasi berbasis AI belum diperlukan.

Hapus
Rekomendasi Untuk Anda

Berdasarkan:
- Skill
- Pendidikan
- Riwayat Lamaran
4. Tambahkan Menu Disimpan

Karena sekarang menjadi menu utama.

Disimpan

Menampilkan daftar lowongan yang telah disimpan pengguna.

Informasi:

Logo Perusahaan
Nama Perusahaan
Posisi
Lokasi
Gaji
Tipe Kerja

Action:

Lihat Detail
Lamar Sekarang
Hapus Simpanan
5. Profil

Sesuaikan dengan desain profil terbaru.

Menu Profil
Akun Saya
Profil Saya
Pengalaman Kerja
Pendidikan
Keahlian
CV & Portofolio
Pengaturan
Pengaturan Akun
Notifikasi
Privasi
Bahasa
Bantuan
Pusat Bantuan
Kebijakan Privasi
Syarat & Ketentuan
Tentang HireLink
Action
Logout
6. Perusahaan Saya

Sudah sesuai, tetapi tambahkan alur.

Perusahaan Saya

Jika belum memiliki perusahaan:

Tombol Tambah Perusahaan

Jika sudah memiliki perusahaan:

Daftar Perusahaan Milik Saya

Pengguna dapat memiliki lebih dari satu perusahaan.

Status:

Pending
Approved
Rejected
Suspended
7. Dashboard Perusahaan

Tidak sesuai dengan desain terbaru.

Saat ini:

Dashboard
Lowongan Saya
Pelamar
Statistik
Pengaturan

Padahal statistik dan pengaturan sudah dihapus.

Revisi
Dashboard Perusahaan

Aksi Cepat:

Buat Lowongan Baru
Kelola Lamaran
Edit Profil Perusahaan

Tab:

Lowongan
Lamaran
Tim Rekruter

Informasi:

Total Lowongan Aktif
Total Lamaran Masuk
Total Tim Rekruter
8. Hapus Statistik

Hapus seluruh bagian berikut:

21. Dashboard Statistik
Total Lowongan
Total Pelamar
Total Interview
Total Accepted

Tidak diperlukan untuk MVP.

9. Detail Lowongan

Sesuaikan dengan desain terbaru yang baru dibuat.

Detail Lowongan

Informasi Utama:

Logo Perusahaan
Nama Perusahaan
Posisi
Lokasi
Tipe Kerja
Rentang Gaji
Jumlah Dilihat
Tanggal Publish

Tab:

Detail
Perusahaan
Tentang Posisi
Deskripsi Pekerjaan
Deskripsi
Kualifikasi
Benefit
Informasi Tambahan
Pengalaman
Pendidikan
Jam Kerja
Bahasa
Deadline
Action
Simpan
Lamar Sekarang
10. Storage Bucket

Tambahkan bucket portofolio.

Storage Bucket
avatars
company-logos
resumes
portfolios
11. Tambahkan Status Perusahaan
Status Perusahaan
Pending
Approved
Rejected
Suspended

Keterangan:

Pending → Menunggu verifikasi admin
Approved → Dapat membuat lowongan
Rejected → Ditolak admin
Suspended → Dinonaktifkan sementara
12. Tambahkan Status Lamaran Lengkap
Status Lamaran
Pending
Reviewed
Interview
Accepted
Rejected
Withdrawn