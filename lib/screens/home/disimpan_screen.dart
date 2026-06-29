import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/header_actions.dart';
import 'detail_loker_screen.dart';
import 'daftar_screen.dart';
import 'menu.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class DisimpanScreen extends StatefulWidget {
  const DisimpanScreen({super.key});
  @override
  State<DisimpanScreen> createState() => _DisimpanScreenState();
}

class _DisimpanScreenState extends State<DisimpanScreen> {
  final _sb = Supabase.instance.client;
  List<Map<String, dynamic>> _savedJobs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final user = _sb.auth.currentUser;
      if (user == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final data = await _sb
          .from('saved_jobs')
          .select('*, loker:loker_id(*, kategori(nama))')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _savedJobs = List<Map<String, dynamic>>.from(data);
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching saved jobs: $e');
      if (mounted) {
        setState(() => _loading = false);
        Get.snackbar('Error', 'Gagal memuat lowongan tersimpan',
            backgroundColor: Colors.red, colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 2));
      }
    }
  }

  Future<void> _removeSaved(dynamic savedJobId) async {
    if (savedJobId == null) return;
    try {
      await _sb.from('saved_jobs').delete().eq('id', savedJobId.toString());
      _fetch();
      if (mounted) {
        Get.snackbar('Dihapus', 'Lowongan dihapus dari simpanan',
            backgroundColor: Colors.orange, colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 2));
      }
    } catch (e) {
      debugPrint('Error removing saved job: $e');
      if (mounted) {
        Get.snackbar('Gagal', 'Tidak dapat menghapus simpanan. Coba lagi.',
            backgroundColor: Colors.red, colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 2));
      }
    }
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    try {
      final diff = DateTime.now().difference(DateTime.parse(iso));
      if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
      if (diff.inHours < 24) return '${diff.inHours} jam lalu';
      return '${diff.inDays} hari lalu';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: Column(
        children: [
          // Header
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
                const Expanded(
                  child: Text('Disimpan',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                ),
                const HeaderActions(),
              ],
            ),
          ),

          // Content
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: _kBlue))
                : _savedJobs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                  color: const Color(0xFFE8F0FF),
                                  borderRadius: BorderRadius.circular(20)),
                              child: const Icon(Icons.bookmark_outline,
                                  color: _kBlue, size: 40),
                            ),
                            const SizedBox(height: 16),
                            const Text('Belum ada lowongan disimpan',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: _kNavy)),
                            const SizedBox(height: 6),
                            const Text(
                                'Simpan lowongan yang menarik dari halaman Cari',
                                style: TextStyle(
                                    color: Color(0xFF9CA3AF), fontSize: 13)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetch,
                        color: _kBlue,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _savedJobs.length,
                          itemBuilder: (_, i) => _card(_savedJobs[i]),
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: const Menu(currentIndex: 3),
    );
  }

  Widget _card(Map<String, dynamic> saved) {
    final loker = saved['loker'] as Map<String, dynamic>? ?? {};
    final tipe = (loker['tipe'] ?? 'onsite').toString().toLowerCase();
    final tipeLabel =
        tipe == 'remote' ? 'Remote' : tipe == 'hybrid' ? 'Hybrid' : 'On-site';

    return GestureDetector(
      onTap: () {
        if (loker.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailLokerScreen(loker: loker),
            ),
          ).then((_) => _fetch());
        }
      },
      child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEF1F8)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          // Top row: info
          Row(
            children: [
              // Logo
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    color: const Color(0xFFE8F0FF),
                    borderRadius: BorderRadius.circular(14)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: loker['gambar'] != null
                      ? Image.network(loker['gambar'],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                              Icons.business,
                              color: _kBlue,
                              size: 26))
                      : const Icon(Icons.business, color: _kBlue, size: 26),
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loker['jabatan'] ?? '-',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: _kNavy),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Row(children: [
                      Text(loker['tempat'] ?? '-',
                          style: const TextStyle(
                              color: Color(0xFF6B7280), fontSize: 13)),
                      const SizedBox(width: 3),
                      const Icon(Icons.verified, color: _kBlue, size: 13),
                    ]),
                    const SizedBox(height: 5),
                    Row(children: [
                      const Icon(Icons.location_on_outlined,
                          size: 12, color: Color(0xFF9CA3AF)),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          loker['wilayah'] ?? '-',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                          width: 3,
                          height: 3,
                          decoration: const BoxDecoration(
                              color: Color(0xFF9CA3AF),
                              shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(tipeLabel,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF9CA3AF))),
                    ]),
                  ],
                ),
              ),
              // Gaji
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Rp ${loker['gaji'] ?? '-'}',
                      style: const TextStyle(
                          color: _kBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(_timeAgo(saved['created_at']),
                      style: const TextStyle(
                          fontSize: 10, color: Color(0xFF9CA3AF))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Bottom row: actions
          Row(
            children: [
              // Hapus simpanan
              Expanded(
                child: GestureDetector(
                  onTap: () => _removeSaved(saved['id']),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bookmark_remove_outlined,
                            color: Color(0xFF6B7280), size: 16),
                        SizedBox(width: 6),
                        Text('Hapus Simpanan',
                            style: TextStyle(
                                color: Color(0xFF6B7280),
                                fontSize: 12,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Lamar
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (loker['id'] != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DaftarScreen(
                            lokerId: loker['id'],
                            tempat: loker['tempat'] ?? '',
                            jabatan: loker['jabatan'] ?? '',
                          ),
                        ),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _kBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.send_outlined,
                            color: Colors.white, size: 14),
                        SizedBox(width: 6),
                        Text('Lamar Sekarang',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}
