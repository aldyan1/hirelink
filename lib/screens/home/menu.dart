import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../utils/app_routes.dart';

class Menu extends StatelessWidget {
  final int currentIndex;
  const Menu({super.key, required this.currentIndex});

  // Tab config sesuai gambar: Beranda, Cari, Lamaran, Disimpan, Perusahaan
  static const _tabs = [
    _TabItem(icon: Icons.home_outlined,        activeIcon: Icons.home,              label: 'Beranda'),
    _TabItem(icon: Icons.search_outlined,       activeIcon: Icons.search,            label: 'Cari'),
    _TabItem(icon: Icons.description_outlined,  activeIcon: Icons.description,       label: 'Lamaran'),
    _TabItem(icon: Icons.bookmark_border,       activeIcon: Icons.bookmark,          label: 'Disimpan'),
    _TabItem(icon: Icons.business_outlined,     activeIcon: Icons.business,          label: 'Perusahaan'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEF1F8), width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(_tabs.length, (i) => _buildItem(i)),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index) {
    final tab = _tabs[index];
    final isActive = currentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (isActive) return;
          switch (index) {
            case 0: Get.offAllNamed(AppRoutes.home); break;
            case 1: Get.offAllNamed(AppRoutes.cari); break;
            case 2: Get.offAllNamed(AppRoutes.lamaran); break;
            case 3: Get.offAllNamed(AppRoutes.disimpan); break;
            case 4: Get.offAllNamed(AppRoutes.perusahaanSaya); break;
          }
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? tab.activeIcon : tab.icon,
              size: 22,
              color: isActive ? const Color(0xFF1565C0) : const Color(0xFF9CA3AF),
            ),
            const SizedBox(height: 3),
            Text(
              tab.label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                color: isActive ? const Color(0xFF1565C0) : const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 2),
            if (isActive)
              Container(
                width: 20,
                height: 3,
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0),
                  borderRadius: BorderRadius.circular(2),
                ),
              )
            else
              const SizedBox(height: 3),
          ],
        ),
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _TabItem({required this.icon, required this.activeIcon, required this.label});
}
