import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/app_feedback.dart';
import '../../utils/app_routes.dart';

class AdminSidebar extends StatelessWidget {
  const AdminSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        color: const Color(0xFF1565C0),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                width: 10,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E88E5),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                top: 0,
                                bottom: 0,
                                width: 10,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1565C0),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 8,
                                right: 8,
                                top: 14,
                                height: 7,
                                child: Container(color: Colors.blueAccent),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Admin Panel',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'HireLink',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white24, height: 1),
              const SizedBox(height: 8),

              // Menu items
              _menuItem(context, Icons.dashboard_rounded, 'Dashboard',
                  AppRoutes.adminDashboard),
              _menuItem(context, Icons.people_rounded, 'Kelola Pengguna',
                  AppRoutes.pengguna),
              _menuItem(context, Icons.verified_rounded,
                  'Verifikasi Perusahaan', AppRoutes.verifikasiPerusahaan),
              _menuItem(context, Icons.category_rounded, 'Kelola Kategori',
                  AppRoutes.kategori),
              _menuItem(context, Icons.work_history_outlined, 'Jenis Pekerjaan',
                  AppRoutes.jenisPekerjaan),
              _menuItem(context, Icons.workspaces_outline, 'Kelola Tipe',
                  AppRoutes.tipePekerjaan),
              _menuItem(context, Icons.notifications_rounded, 'Notifikasi',
                  AppRoutes.listNotifikasi),

              const Spacer(),
              const Divider(color: Colors.white24, height: 1),

              // Logout
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.white70),
                title: const Text('Logout',
                    style: TextStyle(color: Colors.white70)),
                onTap: () async {
                  final ok = await showAppConfirmDialog(
                    context,
                    title: 'Keluar',
                    message: 'Yakin ingin keluar dari admin panel?',
                    confirmText: 'Keluar',
                    danger: true,
                  );
                  if (!ok) return;
                  Navigator.pop(context);
                  await Supabase.instance.client.auth.signOut();
                  Get.offAllNamed(AppRoutes.login);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(
      BuildContext context, IconData icon, String label, String route) {
    final current = Get.currentRoute;
    final isActive = current == route;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor:
            isActive ? Colors.white.withOpacity(0.15) : Colors.transparent,
        leading: Icon(icon,
            color: isActive ? Colors.white : Colors.white70, size: 22),
        title: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.white70,
            fontWeight:
                isActive ? FontWeight.w600 : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        onTap: () {
          Navigator.pop(context);
          Get.offAllNamed(route);
        },
      ),
    );
  }
}
