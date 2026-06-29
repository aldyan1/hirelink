import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/header_actions.dart';
import 'detail_loker_screen.dart';
import 'menu.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class CariScreen extends StatefulWidget {
  const CariScreen({super.key});
  @override
  State<CariScreen> createState() => _CariScreenState();
}

class _CariScreenState extends State<CariScreen> {
  final _sb = Supabase.instance.client;
  final _ctrl = TextEditingController();

  List<dynamic> _all = [], _filtered = [];
  Set<String> _savedLokerIds = {};
  bool _loading = false;

  // Filter state
  String? _selectedTipe;        // onsite / remote / hybrid
  String? _selectedKategoriId;
  String? _selectedJenisId;

  // Ref data
  List<Map<String, dynamic>> _kategoriList = [];
  List<Map<String, dynamic>> _jenisList = [];

  @override
  void initState() {
    super.initState();
    _fetchRef();
    _fetch();
    _fetchSavedJobs();
    _ctrl.addListener(_filter);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _fetchRef() async {
    try {
      final k = await _sb.from('kategori').select();
      final j = await _sb.from('jenis_pekerjaan').select().order('nama');
      if (mounted) setState(() {
        _kategoriList = List<Map<String, dynamic>>.from(k);
        _jenisList = List<Map<String, dynamic>>.from(j);
      });
    } catch (e) { debugPrint('Ref fetch error: $e'); }
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final d = await _sb
          .from('loker')
          .select('*, kategori(nama), jenis_pekerjaan(nama)')
          .order('created_at', ascending: false);
      setState(() { _all = d; _filtered = d; _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  Future<void> _fetchSavedJobs() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      final data = await _sb.from('saved_jobs').select('loker_id').eq('user_id', user.id);
      if (mounted) setState(() {
        _savedLokerIds = Set<String>.from((data as List).map((e) => e['loker_id'].toString()));
      });
    } catch (e) { debugPrint('Error fetching saved jobs: $e'); }
  }

  Future<void> _toggleSave(String lokerId) async {
    final user = _sb.auth.currentUser;
    if (user == null) {
      Get.snackbar('Error', 'Silakan login terlebih dahulu',
          backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    try {
      if (_savedLokerIds.contains(lokerId)) {
        await _sb.from('saved_jobs').delete().eq('user_id', user.id).eq('loker_id', lokerId);
        if (mounted) {
          setState(() => _savedLokerIds.remove(lokerId));
          Get.snackbar('Dihapus', 'Lowongan dihapus dari simpanan',
              backgroundColor: Colors.orange, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 2));
        }
      } else {
        await _sb.from('saved_jobs').insert({'user_id': user.id, 'loker_id': lokerId});
        if (mounted) {
          setState(() => _savedLokerIds.add(lokerId));
          Get.snackbar('Disimpan', 'Lowongan berhasil disimpan',
              backgroundColor: Colors.green, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 2));
        }
      }
    } catch (e) {
      Get.snackbar('Gagal', 'Tidak dapat menyimpan lowongan. Coba lagi.',
          backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
  }

  void _filter() {
    final q = _ctrl.text.toLowerCase();
    setState(() {
      _filtered = _all.where((j) {
        final textOk = q.isEmpty ||
            (j['jabatan'] ?? '').toString().toLowerCase().contains(q) ||
            (j['tempat'] ?? '').toString().toLowerCase().contains(q) ||
            (j['wilayah'] ?? '').toString().toLowerCase().contains(q);
        final tipeOk = _selectedTipe == null || j['tipe']?.toString().toLowerCase() == _selectedTipe;
        final katOk  = _selectedKategoriId == null || j['kategori_id']?.toString() == _selectedKategoriId;
        final jenisOk = _selectedJenisId == null || j['jenis_pekerjaan_id']?.toString() == _selectedJenisId;
        return textOk && tipeOk && katOk && jenisOk;
      }).toList();
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedTipe = null;
      _selectedKategoriId = null;
      _selectedJenisId = null;
    });
    _filter();
  }

  bool get _hasActiveFilter => _selectedTipe != null || _selectedKategoriId != null || _selectedJenisId != null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: Column(
        children: [
          // ── Header ──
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
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Expanded(
                    child: Text('Cari Pekerjaan',
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  ),
                  const HeaderActions(),
                ]),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(color: const Color(0xFF1A2E4A), borderRadius: BorderRadius.circular(12)),
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Cari pekerjaan, perusahaan, kata kunci...',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                      prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 20),
                      suffixIcon: _ctrl.text.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.clear, color: Colors.white38, size: 18), onPressed: () { _ctrl.clear(); _filter(); })
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Filter Panel ──
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris 1: Tipe Pekerjaan
                _filterRow(
                  label: 'Tipe Kerja',
                  icon: Icons.laptop_mac_outlined,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _chip('Semua', null, isActive: _selectedTipe == null, onTap: () { setState(() => _selectedTipe = null); _filter(); }),
                      _chip('On-site', 'onsite', isActive: _selectedTipe == 'onsite', onTap: () { setState(() => _selectedTipe = 'onsite'); _filter(); }),
                      _chip('Remote', 'remote', isActive: _selectedTipe == 'remote', onTap: () { setState(() => _selectedTipe = 'remote'); _filter(); }),
                      _chip('Hybrid', 'hybrid', isActive: _selectedTipe == 'hybrid', onTap: () { setState(() => _selectedTipe = 'hybrid'); _filter(); }),
                    ]),
                  ),
                ),

                const Divider(height: 14, thickness: 0.5, color: Color(0xFFF0F0F0)),

                // Baris 2: Kategori
                _filterRow(
                  label: 'Kategori',
                  icon: Icons.category_outlined,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _chip('Semua', null, isActive: _selectedKategoriId == null, onTap: () { setState(() => _selectedKategoriId = null); _filter(); }),
                      ..._kategoriList.map((k) => _chip(
                        k['nama'],
                        k['id'].toString(),
                        isActive: _selectedKategoriId == k['id'].toString(),
                        onTap: () { setState(() => _selectedKategoriId = k['id'].toString()); _filter(); },
                      )),
                    ]),
                  ),
                ),

                const Divider(height: 14, thickness: 0.5, color: Color(0xFFF0F0F0)),

                // Baris 3: Jenis Pekerjaan
                _filterRow(
                  label: 'Jenis',
                  icon: Icons.work_history_outlined,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      _chip('Semua', null, isActive: _selectedJenisId == null, onTap: () { setState(() => _selectedJenisId = null); _filter(); }),
                      ..._jenisList.map((j) => _chip(
                        j['nama'],
                        j['id'].toString(),
                        isActive: _selectedJenisId == j['id'].toString(),
                        onTap: () { setState(() => _selectedJenisId = j['id'].toString()); _filter(); },
                      )),
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // ── Info Bar ──
          Container(
            color: const Color(0xFFF4F6FA),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(children: [
              Text('${_filtered.length} lowongan ditemukan', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
              const Spacer(),
              if (_hasActiveFilter)
                TextButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.filter_alt_off, size: 15),
                  label: const Text('Reset Filter', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(foregroundColor: _kBlue, padding: EdgeInsets.zero),
                ),
            ]),
          ),

          // ── Hasil ──
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _kBlue))
                : _filtered.isEmpty
                    ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.search_off, size: 64, color: Color(0xFFD1D5DB)),
                        SizedBox(height: 12),
                        Text('Tidak ada hasil', style: TextStyle(color: Color(0xFF9CA3AF))),
                      ]))
                    : RefreshIndicator(
                        onRefresh: () async { await _fetch(); await _fetchSavedJobs(); },
                        color: _kBlue,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) => _card(_filtered[i] as Map<String, dynamic>),
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: const Menu(currentIndex: 1),
    );
  }

  // ── Helper: filter row ──
  Widget _filterRow({required String label, required IconData icon, required Widget child}) {
    return Row(
      children: [
        Icon(icon, size: 15, color: const Color(0xFF6B7280)),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Expanded(child: child),
      ],
    );
  }

  // ── Helper: chip ──
  Widget _chip(String label, String? value, {required bool isActive, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isActive ? _kBlue : const Color(0xFFF4F6FA),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isActive ? _kBlue : const Color(0xFFE5E7EB)),
        ),
        child: Text(label, style: TextStyle(
          color: isActive ? Colors.white : const Color(0xFF6B7280),
          fontSize: 12, fontWeight: isActive ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }

  // ── Kartu lowongan ──
  Widget _card(Map<String, dynamic> job) {
    final tipe = (job['tipe'] ?? '').toString();
    final jenisNama = (job['jenis_pekerjaan'] is Map) ? job['jenis_pekerjaan']['nama'] ?? '' : '';
    final lokerId = job['id']?.toString() ?? '';
    final isSaved = _savedLokerIds.contains(lokerId);

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailLokerScreen(loker: job))).then((_) => _fetchSavedJobs()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F8)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(color: const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(13)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: job['gambar'] != null
                  ? Image.network(job['gambar'], fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.business, color: _kBlue, size: 24))
                  : const Icon(Icons.business, color: _kBlue, size: 24),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(job['jabatan'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _kNavy), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 3),
            Text(job['tempat'] ?? '-', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
            const SizedBox(height: 5),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 11, color: Color(0xFF9CA3AF)),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  job['wilayah'] ?? '-',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              if (tipe.isNotEmpty) ...[
                Container(width: 3, height: 3, decoration: const BoxDecoration(color: Color(0xFF9CA3AF), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text(tipe == 'onsite' ? 'On-site' : tipe == 'remote' ? 'Remote' : tipe == 'hybrid' ? 'Hybrid' : tipe,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
              ],
              if (jenisNama.isNotEmpty) ...[
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(6)),
                  child: Text(jenisNama, style: const TextStyle(fontSize: 10, color: _kBlue, fontWeight: FontWeight.w600)),
                ),
              ],
            ]),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('Rp ${job['gaji'] ?? '-'}', style: const TextStyle(color: _kBlue, fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => _toggleSave(lokerId),
              child: Icon(
                isSaved ? Icons.bookmark : Icons.bookmark_border,
                color: isSaved ? _kBlue : const Color(0xFF9CA3AF),
                size: 18,
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
