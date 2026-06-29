import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import '../../utils/app_routes.dart';
import '../../widgets/header_actions.dart';
import '../home/menu.dart';
import '../home/detail_loker_screen.dart';
import '../home2/form_loker_screen.dart';
import '../home2/saya_pelamar_screen.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);
const _kBlueL = Color(0xFF1E88E5);

class PerusahaanSayaScreen extends StatefulWidget {
  const PerusahaanSayaScreen({super.key});
  @override
  State<PerusahaanSayaScreen> createState() => _PerusahaanSayaScreenState();
}

class _PerusahaanSayaScreenState extends State<PerusahaanSayaScreen> {
  final _sb = Supabase.instance.client;
  Map<String, dynamic>? _perusahaan;
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _lokerList = [];
  List<Map<String, dynamic>> _pelamarList = [];
  bool _loading = true;
  int _selectedTab = 0; // 0: Lowongan, 1: Lamaran, 2: Deskripsi Perusahaan

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      
      final results = await Future.wait([
        _sb.from('profiles').select().eq('id', user.id).maybeSingle(),
        _sb.from('perusahaan').select().eq('user_id', user.id).maybeSingle(),
      ]);
      
      final profile = results[0] as Map<String, dynamic>?;
      final perusahaan = results[1] as Map<String, dynamic>?;
      
      List<Map<String, dynamic>> lokerList = [];
      List<Map<String, dynamic>> pelamarList = [];
      
      if (perusahaan != null) {
        final dbResults = await Future.wait([
          _sb.from('loker').select('*, kategori(nama)').eq('user_id', user.id).order('created_at', ascending: false),
          _sb.from('pelamar').select('*, loker:loker_id(jabatan, tempat, user_id)').order('created_at', ascending: false),
        ]);
        
        lokerList = (dbResults[0] as List).cast<Map<String, dynamic>>();
        
        final allPelamar = (dbResults[1] as List)
            .where((p) => p['loker']?['user_id'] == user.id)
            .cast<Map<String, dynamic>>().toList();
        pelamarList = allPelamar;
      }
      
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _perusahaan = perusahaan;
        _lokerList = lokerList;
        _pelamarList = pelamarList;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deletePerusahaan() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Perusahaan'),
        content: const Text(
            'Yakin ingin menghapus perusahaan ini? Semua lowongan dan data terkait akan ikut terhapus. Anda bisa mendaftarkan perusahaan baru setelah ini.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
        ],
      ),
    );
    if (ok == true && _perusahaan != null) {
      try {
        await _sb
            .from('loker')
            .delete()
            .eq('user_id', _sb.auth.currentUser!.id);
        await _sb
            .from('perusahaan')
            .delete()
            .eq('id', _perusahaan!['id']);
        if (mounted) {
          Get.snackbar('Berhasil', 'Perusahaan berhasil dihapus',
              backgroundColor: Colors.green,
              colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM);
          _load();
        }
      } catch (e) {
        if (mounted) {
          Get.snackbar('Error', 'Gagal menghapus perusahaan: $e',
              backgroundColor: Colors.red, colorText: Colors.white);
        }
      }
    }
  }

  Future<void> _deleteLoker(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Lowongan'),
        content: const Text('Yakin ingin menghapus lowongan pekerjaan ini?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      await _sb.from('loker').delete().eq('id', id);
      _load();
    }
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    try {
      final diff = DateTime.now().difference(DateTime.parse(iso));
      if (diff.inDays > 6) return DateFormat('dd MMM yyyy').format(DateTime.parse(iso));
      if (diff.inDays > 0) return 'Dibuat ${diff.inDays} hari lalu';
      if (diff.inHours > 0) return 'Dibuat ${diff.inHours} jam lalu';
      return 'Baru saja';
    } catch (_) {
      return '';
    }
  }

  void _showCompanyPreview() {
    final p = _perusahaan;
    if (p == null) return;
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            if (p['logo_url'] != null)
              CircleAvatar(
                backgroundImage: NetworkImage(p['logo_url']),
                radius: 18,
              )
            else
              const CircleAvatar(
                backgroundColor: Color(0xFFE8F0FF),
                radius: 18,
                child: Icon(Icons.business, color: _kBlue, size: 18),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                p['nama'] ?? '-',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _infoRow(Icons.category_outlined, 'Industri', p['industri'] ?? '-'),
              const SizedBox(height: 10),
              _infoRow(Icons.location_on_outlined, 'Lokasi', p['lokasi'] ?? '-'),
              const SizedBox(height: 10),
              _infoRow(Icons.language, 'Website', p['website'] ?? '-'),
              const SizedBox(height: 16),
              const Text('Deskripsi Perusahaan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _kNavy)),
              const SizedBox(height: 6),
              Text(
                p['deskripsi'] ?? 'Tidak ada deskripsi.',
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280), height: 1.4),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: _kBlue),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
              Text(value, style: const TextStyle(fontSize: 12, color: _kNavy, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 7,
                child: Container(
                  decoration: BoxDecoration(
                    color: _kBlueL,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 7,
                child: Container(
                  decoration: BoxDecoration(
                    color: _kBlue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Positioned(
                left: 5,
                right: 5,
                top: 10,
                height: 5,
                child: Container(
                  color: Colors.blueAccent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'hirelink',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _logoInitial(Map<String, dynamic> p) {
    return Center(
      child: Text(
        (p['nama'] ?? 'P').substring(0, 1).toUpperCase(),
        style: const TextStyle(
            color: _kBlue, fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      bottomNavigationBar: const Menu(currentIndex: 4),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _kBlue))
          : _perusahaan == null
              ? _buildNoCompanyLayout()
              : _buildDashboardLayout(),
    );
  }

  Widget _buildNoCompanyLayout() {
    return Column(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF061F5C),
                Color(0xFF0A3D91),
                Color(0xFF1260B5),
              ],
              stops: [0.0, 0.5, 1.0],
            ),
          ),
          padding: EdgeInsets.fromLTRB(
              20, MediaQuery.of(context).padding.top + 14, 20, 20),
          child: Row(
            children: [
              _buildLogo(),
              const Spacer(),
              const HeaderActions(),
            ],
          ),
        ),
        Expanded(child: _buildNoCompany()),
      ],
    );
  }

  Widget _buildNoCompany() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FF),
                  borderRadius: BorderRadius.circular(24)),
              child:
                  const Icon(Icons.business_outlined, color: _kBlue, size: 48),
            ),
            const SizedBox(height: 24),
            const Text('Belum ada perusahaan',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _kNavy)),
            const SizedBox(height: 8),
            const Text(
                'Daftarkan perusahaan untuk mulai\nmemasang lowongan pekerjaan',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF6B7280), fontSize: 14)),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Get.toNamed(AppRoutes.daftarPerusahaan)
                    ?.then((_) => _load()),
                icon: const Icon(Icons.add_business),
                label: const Text('Daftarkan Perusahaan',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardLayout() {
    final p = _perusahaan!;
    final status = p['status'] ?? 'pending';
    final isApproved = status == 'approved';

    return RefreshIndicator(
      onRefresh: _load,
      color: _kBlue,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 290,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xFF061F5C),
                          Color(0xFF0A3D91),
                          Color(0xFF1260B5),
                        ],
                        stops: [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                            4, MediaQuery.of(context).padding.top + 14, 4, 16),
                        child: Row(
                          children: [
                            _buildLogo(),
                            const Spacer(),
                            const HeaderActions(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Pengelolaan Perusahaan',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Kelola informasi perusahaan, lowongan, dan lamaran',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 20),

                      _buildCompanyCard(p, isApproved),
                    ],
                  ),
                ),
              ],
            ),

            if (!isApproved) ...[
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildWarningSection(status),
              ),
            ] else ...[
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildQuickActions(),
              ),
              const SizedBox(height: 24),
              _buildTabHeaders(),
              const Divider(height: 1, color: Color(0xFFEEF1F8)),
              _buildTabContent(),
            ],

            const SizedBox(height: 32),
            Center(
              child: TextButton.icon(
                onPressed: _deletePerusahaan,
                icon: const Icon(Icons.delete_outline, color: Colors.red, size: 16),
                label: const Text(
                  'Hapus Perusahaan',
                  style: TextStyle(
                      color: Colors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanyCard(Map<String, dynamic> p, bool isApproved) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFF061F5C),
              Color(0xFF0B3A8E),
              Color(0xFF1158AC),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF3B78E7).withOpacity(0.5), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A73E8).withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Dekorasi cahaya pojok kanan atas
            Positioned(
              top: -24,
              right: -24,
              child: Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.07),
                ),
              ),
            ),
            // Konten card
            Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: p['logo_url'] != null
                            ? Image.network(
                                p['logo_url'],
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _logoInitial(p),
                              )
                            : _logoInitial(p),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  p['nama'] ?? '-',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isApproved) ...[
                                const SizedBox(width: 4),
                                const Icon(Icons.verified, color: Color(0xFF64B5F6), size: 17),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p['industri'] ?? '-',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.75), fontSize: 12),
                          ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Icon(Icons.location_on_outlined,
                                  size: 12, color: Colors.white.withOpacity(0.55)),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  p['lokasi'] ?? '-',
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.55),
                                      fontSize: 11),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if ((p['website'] ?? '').toString().isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Icon(Icons.language,
                                    size: 12, color: Colors.white.withOpacity(0.55)),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    p['website'] ?? '',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.55),
                                        fontSize: 11),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _showCompanyPreview,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: Colors.white30),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Lihat Profil',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.open_in_new, color: Colors.white, size: 11),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Divider(height: 1, color: Colors.white.withOpacity(0.15)),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: _statItem(
                          Icons.work_outline,
                          _lokerList.length.toString(),
                          'Lowongan Aktif',
                        ),
                      ),
                    ),
                    _statDivider(),
                    Expanded(
                      child: Center(
                        child: _statItem(
                          Icons.people_outline,
                          _pelamarList.length.toString(),
                          'Lamaran Masuk',
                        ),
                      ),
                    ),
                    _statDivider(),
                    Expanded(
                      child: Center(
                        child: _statItem(
                          Icons.description_outlined,
                          'Info',
                          'Deskripsi',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white.withOpacity(0.15),
    );
  }

  Widget _statItem(IconData icon, String value, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: _kBlueL, size: 16),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 9,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWarningSection(String status) {
    if (status == 'pending') {
      return _infoCard(
        Icons.hourglass_top,
        Colors.orange,
        'Menunggu Verifikasi Admin',
        'Perusahaan Anda sedang ditinjau. Anda akan mendapat notifikasi saat proses selesai.',
      );
    } else if (status == 'rejected') {
      return _infoCard(
        Icons.cancel_outlined,
        Colors.red,
        'Pendaftaran Ditolak',
        'Silakan hapus perusahaan ini dan daftarkan ulang dengan data yang sesuai.',
      );
    } else if (status == 'suspended') {
      return _infoCard(
        Icons.pause_circle_outline,
        Colors.orange,
        'Perusahaan Dinonaktifkan',
        'Perusahaan Anda dinonaktifkan sementara oleh admin. Hubungi support untuk info lebih lanjut.',
      );
    }
    return const SizedBox.shrink();
  }

  Widget _infoCard(
      IconData icon, Color color, String title, String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 4),
                Text(message,
                    style: TextStyle(
                        color: color.withOpacity(0.8),
                        fontSize: 12,
                        height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Aksi Cepat',
          style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: _kNavy),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _quickActionItem(
              icon: Icons.add_circle_outline,
              label: 'Buat Lowongan\nBaru',
              onTap: () => Get.to(() => const FormLokerScreen())?.then((_) => _load()),
            ),
            const SizedBox(width: 12),
            _quickActionItem(
              icon: Icons.people_alt_outlined,
              label: 'Kelola\nLamaran',
              onTap: () => Get.to(() => const SayaPelamarScreen())?.then((_) => _load()),
            ),
            const SizedBox(width: 12),
            _quickActionItem(
              icon: Icons.business_outlined,
              label: 'Edit Profil\nPerusahaan',
              onTap: () => Get.toNamed(AppRoutes.daftarPerusahaan, arguments: _perusahaan)
                  ?.then((value) {
                if (value == true) _load();
              }),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: const Color(0xFFEEF1F8)),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _kBlue, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _kNavy,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabHeaders() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          _tabHeaderItem(0, 'Lowongan'),
          _tabHeaderItem(1, 'Lamaran'),
          _tabHeaderItem(2, 'Deskripsi'),
        ],
      ),
    );
  }

  Widget _tabHeaderItem(int index, String title) {
    final isActive = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
        },
        behavior: HitTestBehavior.opaque,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? _kBlue : const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 2.5,
              width: 60,
              decoration: BoxDecoration(
                color: isActive ? _kBlue : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildLokerTab();
      case 1:
        return _buildLamaranTab();
      case 2:
        return _buildDeskripsiTab();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildLokerTab() {
    final list = _lokerList;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Lowongan Aktif (${list.length})',
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _kNavy),
              ),
              GestureDetector(
                onTap: () {
                  // Standard detail action or just a toast
                },
                child: const Row(
                  children: [
                    Text(
                      'Lihat semua',
                      style: TextStyle(
                          color: _kBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.bold),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios, size: 8, color: _kBlue),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    const Icon(Icons.work_outline, size: 48, color: Color(0xFFD1D5DB)),
                    const SizedBox(height: 12),
                    const Text('Belum ada lowongan', style: TextStyle(color: Color(0xFF9CA3AF))),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => Get.to(() => const FormLokerScreen())?.then((_) => _load()),
                      icon: const Icon(Icons.add),
                      label: const Text('Buat Lowongan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final job = list[i];
                final count = _pelamarList.where((p) => p['loker_id'] == job['id']).length;
                return _lokerCard(job, count);
              },
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Get.to(() => const FormLokerScreen())?.then((_) => _load()),
              icon: const Icon(Icons.add, color: _kBlue, size: 18),
              label: const Text(
                'Buat Lowongan Baru',
                style: TextStyle(color: _kBlue, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: _kBlue),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lokerCard(Map<String, dynamic> job, int count) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailLokerScreen(loker: job, dariPerusahaan: true),
        ),
      ).then((_) => _load()),
      child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF1F8)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: const Color(0xFFE8F0FF),
                borderRadius: BorderRadius.circular(12)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: job['gambar'] != null
                  ? Image.network(job['gambar'],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.business, color: _kBlue))
                  : const Icon(Icons.business, color: _kBlue, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(job['jabatan'] ?? '-',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: _kNavy)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                            color: Colors.green, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Text('Aktif  ·  ${_timeAgo(job['created_at'])}',
                        style: const TextStyle(
                            color: Color(0xFF6B7280), fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 12, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 2),
                    Text('${job['wilayah'] ?? '-'}  ·  ${job['tipe'] ?? '-'}',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF9CA3AF))),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(count.toString(),
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _kBlue)),
              const Text('Lamaran',
                  style: TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
            ],
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Color(0xFF9CA3AF), size: 20),
            onSelected: (v) {
              if (v == 'edit') {
                Get.to(() => FormLokerScreen(lokerData: job))?.then((_) => _load());
              }
              if (v == 'delete') _deleteLoker(job['id']);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(
                  value: 'delete',
                  child: Text('Hapus', style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildLamaranTab() {
    final list = _pelamarList;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lamaran Masuk (${list.length})',
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: _kNavy),
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text('Belum ada lamaran', style: TextStyle(color: Color(0xFF9CA3AF))),
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final p = list[i];
                final status = p['status'] ?? 'menunggu';
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFEEF1F8)),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.01),
                          blurRadius: 8,
                          offset: const Offset(0, 2))
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage: p['avatar_url'] != null
                            ? NetworkImage(p['avatar_url'])
                            : null,
                        backgroundColor: const Color(0xFFE8F0FF),
                        child: p['avatar_url'] == null
                            ? Text(
                                (p['nama'] ?? 'P').substring(0, 1).toUpperCase(),
                                style: const TextStyle(
                                    color: _kBlue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p['nama'] ?? '-',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: _kNavy),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              p['loker']?['jabatan'] ?? '-',
                              style: const TextStyle(
                                  color: Color(0xFF6B7280), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      _statusBadge(status),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _statusBadge(String s) {
    Color c;
    String l;
    switch (s.toLowerCase()) {
      case 'diterima':
        c = Colors.green;
        l = 'Diterima';
        break;
      case 'ditolak':
        c = Colors.red;
        l = 'Ditolak';
        break;
      case 'reviewed':
        c = Colors.orange;
        l = 'Reviewed';
        break;
      case 'withdrawn':
        c = Colors.grey;
        l = 'Ditarik';
        break;
      default:
        c = _kBlue;
        l = 'Pending';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(
        l,
        style: TextStyle(
            color: c, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildDeskripsiTab() {
    final deskripsi = _perusahaan?['deskripsi'] ?? 'Tidak ada deskripsi perusahaan.';
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F8)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.description_outlined, color: _kBlue, size: 20),
                SizedBox(width: 8),
                Text(
                  'Tentang Perusahaan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _kNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              deskripsi,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF4B5563),
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
