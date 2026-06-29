import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'daftar_screen.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);
const _kBg   = Color(0xFFF4F6FA);

class DetailLokerScreen extends StatefulWidget {
  final Map<String, dynamic> loker;
  final bool dariPerusahaan;
  const DetailLokerScreen({super.key, required this.loker, this.dariPerusahaan = false});

  @override
  State<DetailLokerScreen> createState() => _DetailLokerScreenState();
}

class _DetailLokerScreenState extends State<DetailLokerScreen>
    with SingleTickerProviderStateMixin {
  final _sb = Supabase.instance.client;
  late TabController _tabCtrl;
  bool _isSaved = false;
  Map<String, dynamic>? _perusahaanData;
  List<Map<String, dynamic>> _otherJobs = [];

  Map<String, dynamic> get loker => widget.loker;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _checkSaved();
    _loadPerusahaan();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkSaved() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      final lokerId = loker['id'];
      if (lokerId == null) return;
      final data = await _sb
          .from('saved_jobs')
          .select('id')
          .eq('user_id', user.id)
          .eq('loker_id', lokerId.toString())
          .maybeSingle();
      if (mounted) setState(() => _isSaved = data != null);
    } catch (e) {
      debugPrint('Error checking saved status: $e');
    }
  }

  Future<void> _toggleSave() async {
    final user = _sb.auth.currentUser;
    if (user == null) {
      Get.snackbar('Error', 'Silakan login terlebih dahulu',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2));
      return;
    }
    final lokerId = loker['id'];
    if (lokerId == null) return;
    try {
      if (_isSaved) {
        await _sb
            .from('saved_jobs')
            .delete()
            .eq('user_id', user.id)
            .eq('loker_id', lokerId.toString());
        if (mounted) {
          setState(() => _isSaved = false);
          Get.snackbar('Dihapus', 'Lowongan dihapus dari simpanan',
              backgroundColor: Colors.orange,
              colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM,
              duration: const Duration(seconds: 2));
        }
      } else {
        await _sb.from('saved_jobs').insert({
          'user_id': user.id,
          'loker_id': lokerId.toString(),
        });
        if (mounted) {
          setState(() => _isSaved = true);
          Get.snackbar('Disimpan', 'Lowongan berhasil disimpan',
              backgroundColor: Colors.green,
              colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM,
              duration: const Duration(seconds: 2));
        }
      }
    } catch (e) {
      debugPrint('Error toggling save: $e');
      if (mounted) {
        Get.snackbar('Gagal', 'Tidak dapat menyimpan lowongan. Coba lagi.',
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 2));
      }
    }
  }

  Future<void> _loadPerusahaan() async {
    try {
      final userId = loker['user_id'];
      if (userId == null) return;
      
      final results = await Future.wait([
        _sb.from('perusahaan').select().eq('user_id', userId).maybeSingle(),
        _sb.from('loker').select('*, kategori(nama)').eq('user_id', userId).neq('id', loker['id']).order('created_at', ascending: false).limit(5),
      ]);
      
      if (mounted) {
        setState(() {
          _perusahaanData = results[0] as Map<String, dynamic>?;
          _otherJobs = List<Map<String, dynamic>>.from(results[1] as List);
        });
      }
    } catch (_) {}
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    try {
      final diff = DateTime.now().difference(DateTime.parse(iso));
      if (diff.inDays > 6) return DateFormat('dd MMM yyyy').format(DateTime.parse(iso));
      if (diff.inDays > 0) return 'Dipublikasikan ${diff.inDays} hari lalu';
      if (diff.inHours > 0) return 'Dipublikasikan ${diff.inHours} jam lalu';
      return 'Baru dipublikasikan';
    } catch (_) { return ''; }
  }

  List<String> _parseBullets(String? text) {
    if (text == null || text.isEmpty) return [];
    return text.split('\n').where((l) => l.trim().isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tipe = (loker['tipe'] ?? 'onsite').toString().toLowerCase();
    final tipeLabel = tipe == 'remote' ? 'Remote' : tipe == 'onsite' ? 'On-site' : 'Hybrid';
    final gaji = loker['gaji'] ?? '-';
    final wilayah = loker['wilayah'] ?? '-';
    final namaPerusahaan = loker['tempat'] ?? '-';
    final jabatan = loker['jabatan'] ?? '-';
    final waktu = _timeAgo(loker['created_at']);
    final showButtons = !widget.dariPerusahaan;
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: _kBg,
      body: Column(
        children: [
          Expanded(
            child: NestedScrollView(
              headerSliverBuilder: (_, __) => [
                // ── GRADIENT HEADER + CARD ──────────────────────
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      // Background gradient (sama seperti perusahaan)
                      Container(
                        height: 230,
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
                      // Konten di atas gradient
                      Padding(
                        padding: EdgeInsets.only(top: topPad),
                        child: Column(
                          children: [
                            // AppBar row
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                  const Spacer(),
                                  RichText(text: const TextSpan(children: [
                                    TextSpan(text: 'H', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                                    TextSpan(text: ' hirelink', style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
                                  ])),
                                  const Spacer(),
                                  if (showButtons)
                                    IconButton(
                                      icon: Icon(
                                        _isSaved ? Icons.bookmark : Icons.bookmark_border,
                                        color: _isSaved ? Colors.amber : Colors.white,
                                      ),
                                      onPressed: _toggleSave,
                                    )
                                  else
                                    const SizedBox(width: 48),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            // ── Company Card (floating) ──────────
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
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
                                    border: Border.all(
                                      color: const Color(0xFF3B78E7).withOpacity(0.4),
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF1A73E8).withOpacity(0.25),
                                        blurRadius: 20,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    children: [
                                      // Dekorasi cahaya
                                      Positioned(
                                        top: -30,
                                        right: -30,
                                        child: Container(
                                          width: 100,
                                          height: 100,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white.withOpacity(0.05),
                                          ),
                                        ),
                                      ),
                                      // Konten card
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              // Logo
                                              Container(
                                                width: 60,
                                                height: 60,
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
                                                  child: loker['gambar'] != null
                                                      ? Image.network(loker['gambar'],
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (_, __, ___) => Center(
                                                            child: Text(
                                                              namaPerusahaan.substring(0, 1).toUpperCase(),
                                                              style: const TextStyle(color: _kBlue, fontSize: 22, fontWeight: FontWeight.bold),
                                                            ),
                                                          ))
                                                      : Center(
                                                          child: Text(
                                                            namaPerusahaan.isNotEmpty ? namaPerusahaan.substring(0, 1).toUpperCase() : 'P',
                                                            style: const TextStyle(color: _kBlue, fontSize: 22, fontWeight: FontWeight.bold),
                                                          ),
                                                        ),
                                                ),
                                              ),
                                              const SizedBox(width: 14),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(jabatan,
                                                        style: const TextStyle(
                                                            fontSize: 17,
                                                            fontWeight: FontWeight.bold,
                                                            color: Colors.white)),
                                                    const SizedBox(height: 5),
                                                    Row(children: [
                                                      Flexible(
                                                        child: Text(namaPerusahaan,
                                                            style: TextStyle(
                                                                color: Colors.white.withOpacity(0.75),
                                                                fontSize: 13),
                                                            overflow: TextOverflow.ellipsis),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Icon(Icons.verified,
                                                          color: const Color(0xFF64B5F6), size: 15),
                                                    ]),
                                                    const SizedBox(height: 6),
                                                    Row(children: [
                                                      Icon(Icons.location_on_outlined,
                                                          size: 13,
                                                          color: Colors.white.withOpacity(0.5)),
                                                      const SizedBox(width: 3),
                                                      Flexible(
                                                        child: Text(wilayah,
                                                            style: TextStyle(
                                                                fontSize: 12,
                                                                color: Colors.white.withOpacity(0.5)),
                                                            overflow: TextOverflow.ellipsis),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                        decoration: BoxDecoration(
                                                          color: Colors.white.withOpacity(0.12),
                                                          borderRadius: BorderRadius.circular(20),
                                                          border: Border.all(color: Colors.white24),
                                                        ),
                                                        child: Text(tipeLabel,
                                                            style: const TextStyle(
                                                                color: Colors.white,
                                                                fontSize: 10,
                                                                fontWeight: FontWeight.w600)),
                                                      ),
                                                    ]),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (waktu.isNotEmpty) ...[
                                            const SizedBox(height: 10),
                                            Row(children: [
                                              Icon(Icons.access_time_outlined,
                                                  size: 13,
                                                  color: Colors.white.withOpacity(0.45)),
                                              const SizedBox(width: 4),
                                              Text(waktu,
                                                  style: TextStyle(
                                                      color: Colors.white.withOpacity(0.45),
                                                      fontSize: 11)),
                                            ]),
                                          ],
                                          const SizedBox(height: 16),
                                          Divider(height: 1, color: Colors.white.withOpacity(0.12)),
                                          const SizedBox(height: 14),
                                          // Info bar: Tipe / Gaji / Kategori
                                          Row(
                                            children: [
                                              _infoBarItemNew(Icons.work_outline, 'Tipe', tipeLabel),
                                              _statDividerWhite(),
                                              _infoBarItemNew(Icons.attach_money, 'Gaji', 'Rp $gaji'),
                                              _statDividerWhite(),
                                              _infoBarItemNew(Icons.category_outlined, 'Kategori', loker['kategori']?['nama'] ?? '-'),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ── TAB BAR ───────────────────────────────────
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    TabBar(
                      controller: _tabCtrl,
                      labelColor: _kBlue,
                      unselectedLabelColor: const Color(0xFF9CA3AF),
                      indicatorColor: _kBlue,
                      indicatorWeight: 2.5,
                      indicatorSize: TabBarIndicatorSize.label,
                      labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 14),
                      tabs: const [Tab(text: 'Detail'), Tab(text: 'Perusahaan')],
                    ),
                  ),
                ),
              ],
              body: TabBarView(
                controller: _tabCtrl,
                children: [
                  _buildDetailTab(),
                  _buildPerusahaanTab(),
                ],
              ),
            ),
          ),

          // ── BOTTOM CTA ────────────────────────────────────
          if (showButtons)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 16, offset: const Offset(0, -4))],
              ),
              child: Row(
                children: [
                  // Simpan button
                  GestureDetector(
                    onTap: _toggleSave,
                    child: Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(
                        color: _isSaved ? _kBlue.withOpacity(0.1) : const Color(0xFFF4F6FA),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _isSaved ? _kBlue.withOpacity(0.3) : const Color(0xFFE5E7EB)),
                      ),
                      child: Icon(
                        _isSaved ? Icons.bookmark : Icons.bookmark_border,
                        color: _isSaved ? _kBlue : _kNavy,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Lamar button
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => DaftarScreen(
                            lokerId: loker['id'],
                            tempat: loker['tempat'] ?? '',
                            jabatan: loker['jabatan'] ?? '',
                          )),
                        ),
                        icon: const Icon(Icons.send_outlined, size: 18),
                        label: const Text('Lamar Sekarang', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoBarItemNew(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF64B5F6), size: 20),
          const SizedBox(height: 5),
          Text(label,
              style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10),
              textAlign: TextAlign.center),
          const SizedBox(height: 3),
          Text(value,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _statDividerWhite() {
    return Container(
      width: 1,
      height: 38,
      color: Colors.white.withOpacity(0.12),
    );
  }

  // ── TAB: DETAIL ──────────────────────────────────────────

  Widget _buildDetailTab() {
    final deskripsi = loker['deskripsi'] ?? '';
    final detail = loker['detail'] ?? '';
    final bullets = _parseBullets(detail.isNotEmpty ? detail : deskripsi);

    final List<Map<String, dynamic>> benefits = [
      {'icon': Icons.favorite_outline, 'label': 'Asuransi\nKesehatan'},
      {'icon': Icons.card_giftcard,    'label': 'Bonus\nTahunan'},
      {'icon': Icons.trending_up,      'label': 'Pengembangan\nKarir'},
      {'icon': Icons.access_time,      'label': 'Fleksibel\nJam Kerja'},
      {'icon': Icons.emoji_people,     'label': 'Lingkungan\nKerja Nyaman'},
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Tentang Posisi
        _sectionCard(
          title: 'Tentang Posisi',
          child: Text(
            deskripsi.isNotEmpty ? deskripsi : 'Tidak ada deskripsi posisi.',
            style: const TextStyle(color: Color(0xFF4B5563), fontSize: 14, height: 1.6),
          ),
        ),
        const SizedBox(height: 16),

        // Kualifikasi
        if (bullets.isNotEmpty) ...[
          _sectionCard(
            title: 'Kualifikasi',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bullets.map((b) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 6, height: 6, margin: const EdgeInsets.only(top: 6, right: 10),
                      decoration: const BoxDecoration(color: _kBlue, shape: BoxShape.circle),
                    ),
                    Expanded(child: Text(b, style: const TextStyle(color: Color(0xFF4B5563), fontSize: 13, height: 1.5))),
                  ],
                ),
              )).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Benefit
        _sectionCard(
          title: 'Benefit',
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: benefits.map((b) => Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Column(
                  children: [
                    Container(
                      width: 52, height: 52,
                      decoration: BoxDecoration(color: const Color(0xFFF4F6FA), borderRadius: BorderRadius.circular(14)),
                      child: Icon(b['icon'] as IconData, color: _kBlue, size: 24),
                    ),
                    const SizedBox(height: 6),
                    Text(b['label'] as String,
                        style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280), height: 1.3),
                        textAlign: TextAlign.center),
                  ],
                ),
              )).toList(),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Informasi Tambahan
        _sectionCard(
          title: 'Informasi Tambahan',
          child: Column(
            children: [
              _infoRow(Icons.location_on_outlined, 'Lokasi', loker['wilayah'] ?? '-'),
              _infoRow(Icons.work_history_outlined, 'Pengalaman', loker['pengalaman'] ?? 'Tidak ditentukan'),
              _infoRow(Icons.school_outlined, 'Pendidikan', loker['pendidikan'] ?? 'Tidak ditentukan'),
              _infoRow(Icons.access_time_outlined, 'Jam Kerja', loker['jam_kerja'] ?? 'Tidak ditentukan'),
              _infoRow(Icons.language_outlined, 'Bahasa', loker['bahasa'] ?? 'Tidak ditentukan'),
              _infoRow(Icons.event_outlined, 'Deadline', _timeAgo(loker['created_at'])),
            ],
          ),
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  // ── TAB: PERUSAHAAN ──────────────────────────────────────

  Widget _buildPerusahaanTab() {
    final namaPerusahaan = loker['tempat'] ?? '-';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionCard(
          title: 'Tentang Perusahaan',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F0FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _perusahaanData?['logo_url'] != null
                          ? Image.network(_perusahaanData!['logo_url'], fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _companyInitial(namaPerusahaan))
                          : loker['gambar'] != null
                              ? Image.network(loker['gambar'], fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _companyInitial(namaPerusahaan))
                              : _companyInitial(namaPerusahaan),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(_perusahaanData?['nama'] ?? namaPerusahaan,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kNavy)),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified, color: _kBlue, size: 16),
                        ]),
                        if (_perusahaanData?['industri'] != null) ...[
                          const SizedBox(height: 4),
                          Text(_perusahaanData!['industri'],
                              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                        ],
                        if (_perusahaanData?['lokasi'] != null) ...[
                          const SizedBox(height: 4),
                          Row(children: [
                            const Icon(Icons.location_on_outlined, size: 13, color: Color(0xFF9CA3AF)),
                            const SizedBox(width: 3),
                            Text(_perusahaanData!['lokasi'],
                                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: Color(0xFFEEF1F8)),
              const SizedBox(height: 12),
              Text(
                _perusahaanData?['deskripsi'] ??
                    '$namaPerusahaan adalah perusahaan yang bergerak di bidang ${loker['kategori']?['nama'] ?? 'industri terkait'}.',
                style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13, height: 1.6),
              ),
              if (_perusahaanData?['website'] != null &&
                  _perusahaanData!['website'].toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(children: [
                  const Icon(Icons.language, size: 14, color: _kBlue),
                  const SizedBox(width: 6),
                  Text(_perusahaanData!['website'],
                      style: const TextStyle(color: _kBlue, fontSize: 13, fontWeight: FontWeight.w500)),
                ]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Lowongan lain dari perusahaan ini
        _sectionCard(
          title: 'Lowongan Lain',
          child: _otherJobs.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Belum ada lowongan lain dari perusahaan ini',
                        style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
                  ),
                )
              : Column(
                  children: _otherJobs.map((job) {
                    final tipe = (job['tipe'] ?? '').toString();
                    final waktu = _timeAgo(job['created_at']);
                    
                    return GestureDetector(
                      onTap: () {
                        // Buka lowongan lain ini
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailLokerScreen(loker: job, dariPerusahaan: widget.dariPerusahaan),
                          ),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEEF1F8)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F0FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: job['gambar'] != null
                                    ? Image.network(job['gambar'], fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const Icon(Icons.business, color: _kBlue, size: 20))
                                    : const Icon(Icons.business, color: _kBlue, size: 20),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(job['jabatan'] ?? '-',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _kNavy),
                                      maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${job['wilayah'] ?? '-'}  ·  ${tipe == 'onsite' ? 'On-site' : tipe == 'remote' ? 'Remote' : 'Hybrid'}',
                                    style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Rp ${job['gaji'] ?? '-'}',
                                    style: const TextStyle(color: _kBlue, fontWeight: FontWeight.bold, fontSize: 11)),
                                if (waktu.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(waktu, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 9)),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 100),
      ],
    );
  }

  Widget _companyInitial(String name) {
    return Center(
      child: Text(
        name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'P',
        style: const TextStyle(color: _kBlue, fontSize: 22, fontWeight: FontWeight.bold),
      ),
    );
  }

  // ── HELPERS ──────────────────────────────────────────────

  Widget _infoBarItem(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: _kBlue, size: 22),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 10), textAlign: TextAlign.center),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(color: _kNavy, fontSize: 12, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 48, color: const Color(0xFFEEF1F8));
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _kNavy)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: const Color(0xFFF4F6FA), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: _kBlue, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13))),
          Text(value, style: const TextStyle(color: _kNavy, fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }
}

// ── STICKY TAB BAR DELEGATE ─────────────────────────────────
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _TabBarDelegate(this.tabBar);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;
  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}
