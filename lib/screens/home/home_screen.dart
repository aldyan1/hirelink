import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import '../../utils/app_routes.dart';
import '../../widgets/header_actions.dart';
import '../../widgets/hirelink_logo.dart';
import 'detail_loker_screen.dart';
import 'menu.dart';

// ── Warna tema ───────────────────────────────────────────────
const _kNavy    = Color(0xFF0A1628);
const _kBlue    = Color(0xFF1565C0);
const _kBlueL   = Color(0xFF1E88E5);
const _kBg      = Color(0xFFF4F6FA);
const _kCard    = Colors.white;

class HomeScreen extends StatefulWidget {
  final VoidCallback? onProfileUpdated;
  const HomeScreen({super.key, this.onProfileUpdated});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _sb = Supabase.instance.client;

  List<dynamic> _allJobs = [];
  List<dynamic> _filtered = [];
  Set<String> _savedLokerIds = {};
  bool _loading = true;
  String? _username;

  // Tab kategori
  final _tabs = ['Lowongan Pekerjaan', 'On-site', 'Remote', 'Hybride'];
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _fetchLoker();
    _fetchSavedJobs();
  }

  Future<void> _loadProfile() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      final d = await _sb.from('profiles').select('username')
          .eq('id', user.id).maybeSingle();
      if (mounted && d != null) {
        setState(() { _username = d['username']; });
      }
    } catch (_) {}
  }

  Future<void> _fetchLoker() async {
    setState(() => _loading = true);
    try {
      final data = await _sb.from('loker')
          .select('*, kategori(nama)')
          .order('created_at', ascending: false);
      if (mounted) setState(() { _allJobs = data; _applyTab(); _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetchSavedJobs() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      final data = await _sb.from('saved_jobs')
          .select('loker_id')
          .eq('user_id', user.id);
      if (mounted) {
        setState(() {
          _savedLokerIds = Set<String>.from(
            (data as List).map((e) => e['loker_id'].toString()),
          );
        });
      }
    } catch (e) {
      debugPrint('Error fetching saved jobs: $e');
    }
  }

  Future<void> _toggleSave(String lokerId) async {
    final user = _sb.auth.currentUser;
    if (user == null) {
      Get.snackbar('Error', 'Silakan login terlebih dahulu',
          backgroundColor: Colors.red, colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2));
      return;
    }

    try {
      if (_savedLokerIds.contains(lokerId)) {
        await _sb.from('saved_jobs')
            .delete()
            .eq('user_id', user.id)
            .eq('loker_id', lokerId);
        if (mounted) {
          setState(() => _savedLokerIds.remove(lokerId));
          Get.snackbar('Dihapus', 'Lowongan dihapus dari simpanan',
              backgroundColor: Colors.orange, colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM,
              duration: const Duration(seconds: 2));
        }
      } else {
        await _sb.from('saved_jobs').insert({
          'user_id': user.id,
          'loker_id': lokerId,
        });
        if (mounted) {
          setState(() => _savedLokerIds.add(lokerId));
          Get.snackbar('Disimpan', 'Lowongan berhasil disimpan',
              backgroundColor: Colors.green, colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM,
              duration: const Duration(seconds: 2));
        }
      }
    } catch (e) {
      debugPrint('Error toggling save: $e');
      if (mounted) {
        Get.snackbar('Gagal', 'Tidak dapat menyimpan lowongan. Coba lagi.',
            backgroundColor: Colors.red, colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 2));
      }
    }
  }

  void _applyTab() {
    if (_selectedTab == 0) {
      _filtered = List.from(_allJobs);
    } else if (_selectedTab == 1) {
      _filtered = _allJobs.where((j) => j['tipe']?.toLowerCase() == 'onsite').toList();
    } else if (_selectedTab == 2) {
      _filtered = _allJobs.where((j) => j['tipe']?.toLowerCase() == 'remote').toList();
    } else {
      _filtered = _allJobs.where((j) => j['tipe']?.toLowerCase() == 'hybrid' || j['tipe']?.toLowerCase() == 'hybride').toList();
    }
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    try {
      final diff = DateTime.now().difference(DateTime.parse(iso));
      if (diff.inMinutes < 60) return '${diff.inMinutes} menit yang lalu';
      if (diff.inHours < 24)   return '${diff.inHours} jam yang lalu';
      return '${diff.inDays} hari yang lalu';
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    final name = (_username ?? 'Pengguna');
    return Scaffold(
      backgroundColor: _kBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF061F5C), // Navy gelap (sama dgn perusahaan)
              Color(0xFF0A3D91), // Biru tengah
              Color(0xFF1260B5), // Biru cerah (sama dgn perusahaan)
              Color(0xFFF4F6FA), // Light background
              Color(0xFFF4F6FA),
            ],
            stops: [0.0, 0.15, 0.28, 0.45, 1.0],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: RefreshIndicator(
          color: _kBlue,
          onRefresh: () async { await _fetchLoker(); await _loadProfile(); await _fetchSavedJobs(); },
          child: CustomScrollView(
            slivers: [
              // ── HEADER dark navy ──────────────────────────────
              SliverToBoxAdapter(child: _buildHeader(name)),

              // ── SEARCH BAR ────────────────────────────────────
              SliverToBoxAdapter(child: _buildSearchBar()),

              // ── HERO BANNER ───────────────────────────────────
              SliverToBoxAdapter(child: _buildHeroBanner()),

              // ── KATEGORI TABS ─────────────────────────────────
              SliverToBoxAdapter(child: _buildCategoryTabs()),

              // ── SECTION HEADER ────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Lowongan Pekerjaan',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _kNavy)),
                      GestureDetector(
                        onTap: () => Get.toNamed(AppRoutes.cari),
                        child: Row(
                          children: const [
                            Text('Lihat semua', style: TextStyle(color: _kBlue, fontSize: 13, fontWeight: FontWeight.w500)),
                            SizedBox(width: 2),
                            Icon(Icons.chevron_right, color: _kBlue, size: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── JOB LIST ──────────────────────────────────────
              if (_loading)
                const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(color: _kBlue))))
              else if (_filtered.isEmpty)
                const SliverToBoxAdapter(child: Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Belum ada lowongan.', style: TextStyle(color: Colors.black45)))))
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                      child: _buildJobCard(_filtered[i]),
                    ),
                    childCount: _filtered.length > 6 ? 6 : _filtered.length,
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const Menu(currentIndex: 0),
    );
  }

  // ── WIDGETS ──────────────────────────────────────────────

  Widget _buildLogo() {
    return const HireLinkLogo();
  }

  Widget _buildHeader(String name) {
    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 16),
      child: Row(
        children: [
          _buildLogo(),
          const Spacer(),
          const HeaderActions(),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.cari),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            children: [
              Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
              SizedBox(width: 10),
              Text('Cari pekerjaan, perusahaan, atau kata kunci',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      height: 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: const DecorationImage(
          image: AssetImage('assets/hero_banner.jpg'),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 20,
            bottom: 20,
            child: GestureDetector(
              onTap: () => Get.toNamed(AppRoutes.cari),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1565C0).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ],
                ),
                child: const Text(
                  'Cari Lowongan',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      color: _kCard,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final active = i == _selectedTab;
                return GestureDetector(
                  onTap: () { setState(() { _selectedTab = i; _applyTab(); }); },
                  child: Container(
                    margin: const EdgeInsets.only(right: 24),
                    padding: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: active ? _kBlue : Colors.transparent, width: 2.5)),
                    ),
                    child: Text(
                      _tabs[i],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.bold : FontWeight.normal,
                        color: active ? _kBlue : const Color(0xFF9CA3AF),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(Map<String, dynamic> job) {
    final tipe = (job['tipe'] ?? 'onsite').toString();
    final timeAgo = _timeAgo(job['created_at']);
    final lokerId = job['id']?.toString() ?? '';
    final isSaved = _savedLokerIds.contains(lokerId);

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailLokerScreen(loker: job))).then((_) => _fetchSavedJobs()),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F8)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            // Logo
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F0FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: job['gambar'] != null
                    ? Image.network(job['gambar'], fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(Icons.business, color: _kBlue, size: 26))
                    : const Icon(Icons.business, color: _kBlue, size: 26),
              ),
            ),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(job['jabatan'] ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _kNavy),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(job['tempat'] ?? '-', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                      const SizedBox(width: 4),
                      const Icon(Icons.verified, color: _kBlueL, size: 14),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 12, color: Color(0xFF9CA3AF)),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          job['wilayah'] ?? '-',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(width: 3, height: 3, decoration: const BoxDecoration(color: Color(0xFF9CA3AF), shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(
                        tipe == 'onsite' ? 'On-site' : tipe == 'remote' ? 'Remote' : 'Hybrid',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Right: time + bookmark
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(timeAgo, style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _toggleSave(lokerId),
                  child: Icon(
                    isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: isSaved ? _kBlue : const Color(0xFF9CA3AF),
                    size: 20,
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
