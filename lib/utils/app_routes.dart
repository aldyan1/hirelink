import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

// Screens: Umum
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/home/cari_screen.dart';
import '../screens/home/lamaran_screen.dart';
import '../screens/home/disimpan_screen.dart';
import '../screens/home/notifikasi_screen.dart';
import '../screens/home/detail_notifikasi_screen.dart';

// Screens: Admin
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/pengguna_screen.dart';
import '../screens/admin/kategori_screen.dart';
import '../screens/admin/list_notifikasi_screen.dart';
import '../screens/admin/form_notifikasi_screen.dart';
import '../screens/admin/verifikasi_perusahaan_screen.dart';
import '../screens/admin/jenis_pekerjaan_screen.dart';
import '../screens/admin/tipe_pekerjaan_screen.dart';

// Screens: Lowongan & Pelamar
import '../screens/home2/form_loker_screen.dart';
import '../screens/home2/saya_pelamar_screen.dart';

// Screens: Profile
import '../screens/home/profile_screen.dart';

// Screens: Perusahaan
import '../screens/perusahaan/daftar_perusahaan_screen.dart';
import '../screens/perusahaan/dashboard_perusahaan_screen.dart';
import '../screens/perusahaan/perusahaan_saya_screen.dart';

class AppRoutes {
  // Route names
  static const String splash             = '/';
  static const String login              = '/login';
  static const String register           = '/register';
  static const String home               = '/home';
  static const String cari               = '/cari';
  static const String lamaran            = '/lamaran';
  static const String disimpan           = '/disimpan';
  static const String notifikasi         = '/notifikasi';
  static const String detailNotifikasi   = '/detail-notifikasi';
  // Admin
  static const String adminDashboard     = '/admin';
  static const String pengguna           = '/pengguna';
  static const String kategori           = '/kategori';
  static const String listNotifikasi     = '/list-notifikasi';
  static const String formNotifikasi     = '/form-notifikasi';
  static const String verifikasiPerusahaan = '/verifikasi-perusahaan';
  // Loker
  static const String formLoker          = '/form-loker';
  static const String jenisPekerjaan     = '/jenis-pekerjaan';
  static const String tipePekerjaan      = '/tipe-pekerjaan';
  static const String pelamar            = '/pelamar';
  // Profile
  static const String profile            = '/profile';
  // Perusahaan
  static const String perusahaanSaya     = '/perusahaan-saya';
  static const String daftarPerusahaan   = '/daftar-perusahaan';
  static const String dashboardPerusahaan = '/dashboard-perusahaan';

  static final routes = [
    GetPage(name: splash,           page: () => const SplashScreen()),
    GetPage(name: login,            page: () => const LoginScreen()),
    GetPage(name: register,         page: () => const RegisterScreen()),
    GetPage(name: home,             page: () => HomeScreen(
      onProfileUpdated: () => debugPrint('Profil diperbarui'),
    )),
    GetPage(name: cari,             page: () => const CariScreen()),
    GetPage(name: lamaran,          page: () => const LamaranScreen()),
    GetPage(name: disimpan,         page: () => const DisimpanScreen()),
    GetPage(name: notifikasi,       page: () => const NotifikasiScreen()),
    GetPage(name: detailNotifikasi, page: () => const DetailNotifikasiScreen()),
    // Admin
    GetPage(name: adminDashboard,   page: () => const AdminDashboardScreen()),
    GetPage(name: pengguna,         page: () => const PenggunaScreen()),
    GetPage(name: kategori,         page: () => const KategoriScreen()),
    GetPage(name: listNotifikasi,   page: () => const ListNotifikasiScreen()),
    GetPage(name: formNotifikasi,   page: () => const FormNotifikasiScreen()),
    GetPage(name: verifikasiPerusahaan, page: () => const VerifikasiPerusahaanScreen()),
    GetPage(name: jenisPekerjaan,   page: () => const JenisPekerjaanScreen()),
    GetPage(name: tipePekerjaan,    page: () => const TipePekerjaanScreen()),
    GetPage(name: formLoker,        page: () => const FormLokerScreen()),
    GetPage(name: pelamar,          page: () => const SayaPelamarScreen()),
    // Profile
    GetPage(name: profile,          page: () => const ProfileScreen()),
    // Perusahaan
    GetPage(name: perusahaanSaya,   page: () => const PerusahaanSayaScreen()),
    GetPage(name: daftarPerusahaan, page: () => const DaftarPerusahaanScreen()),
    GetPage(name: dashboardPerusahaan, page: () => const DashboardPerusahaanScreen()),
  ];
}
