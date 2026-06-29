import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import '../../utils/app_routes.dart';
import '../home2/form_loker_screen.dart';
import '../home2/saya_pelamar_screen.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);
const _kBlueL = Color(0xFF1E88E5);

class DashboardPerusahaanScreen extends StatefulWidget {
  const DashboardPerusahaanScreen({super.key});
  @override
  State<DashboardPerusahaanScreen> createState() => _DashboardState();
}

class _DashboardState extends State<DashboardPerusahaanScreen>
    with SingleTickerProviderStateMixin {
  final _sb = Supabase.instance.client;
  Map<String, dynamic>? _perusahaan;
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _lokerList = [];
  List<Map<String, dynamic>> _pelamarList = [];
  bool _loading = true;
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { _tabCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      final results = await Future.wait([
        _sb.from('profiles').select().eq('id', user.id).maybeSingle(),
        _sb.from('perusahaan').select().eq('user_id', user.id).maybeSingle(),
        _sb.from('loker').select('*, kategori(nama)').eq('user_id', user.id).order('created_at', ascending: false),
        _sb.from('pelamar').select('*, loker:loker_id(jabatan, tempat, user_id)').order('created_at', ascending: false),
      ]);
      final allPelamar = (results[3] as List)
          .where((p) => p['loker']?['user_id'] == user.id)
          .cast<Map<String, dynamic>>().toList();
      if (!mounted) return;
      setState(() {
        _profile    = results[0] as Map<String, dynamic>?;
        _perusahaan = results[1] as Map<String, dynamic>?;
        _lokerList  = (results[2] as List).cast<Map<String, dynamic>>();
        _pelamarList = allPelamar;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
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
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor: _kNavy, body: Center(child: CircularProgressIndicator(color: Colors.white)));
    if (_perusahaan == null) return _buildNoCompany();
    return _buildDashboard();
  }

  Widget _buildNoCompany() {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: Column(children: [
        _buildTopBar(),
        Expanded(child: Center(
          child: Padding(padding: const EdgeInsets.all(32), child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 80, height: 80,
                decoration: BoxDecoration(color: const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(20)),
                child: const Icon(Icons.business_outlined, color: _kBlue, size: 40)),
              const SizedBox(height: 20),
              const Text('Belum ada perusahaan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kNavy)),
              const SizedBox(height: 8),
              const Text('Daftarkan perusahaan untuk mulai memasang lowongan', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B7280))),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Get.toNamed(AppRoutes.daftarPerusahaan)?.then((_) => _load()),
                icon: const Icon(Icons.add_business),
                label: const Text('Daftarkan Perusahaan'),
                style: ElevatedButton.styleFrom(backgroundColor: _kBlue, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14)),
              ),
            ],
          )),
        )),
      ]),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: _kNavy,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 16),
      child: Row(children: [
        RichText(text: const TextSpan(children: [
          TextSpan(text: 'H', style: TextStyle(color: _kBlue, fontSize: 26, fontWeight: FontWeight.w900)),
          TextSpan(text: ' hirelink', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        ])),
        const Spacer(),
        Stack(clipBehavior: Clip.none, children: [
          const Icon(Icons.notifications_outlined, color: Colors.white, size: 24),
          Positioned(top: -3, right: -3, child: Container(width: 8, height: 8,
            decoration: const BoxDecoration(color: _kBlue, shape: BoxShape.circle))),
        ]),
        const SizedBox(width: 14),
        CircleAvatar(radius: 17,
          backgroundImage: _profile?['avatar_url'] != null ? NetworkImage(_profile!['avatar_url']) : null,
          backgroundColor: const Color(0xFF1E3A5F),
          child: _profile?['avatar_url'] == null ? const Icon(Icons.person, color: Colors.white60, size: 18) : null),
      ]),
    );
  }

  Widget _buildDashboard() {
    final p = _perusahaan!;
    final isPending = (p['status'] ?? 'pending') == 'pending';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      floatingActionButton: isPending ? null : GestureDetector(
        onTap: () => Get.to(() => const FormLokerScreen())?.then((_) => _load()),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: _kBlue,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: _kBlue.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.add, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text('Buat Lowongan Baru', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
          ]),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(child: _buildHeaderSection(p, isPending)),
        ],
        body: Column(children: [
          // TabBar — putih, border bawah
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabCtrl,
              labelColor: _kBlue,
              unselectedLabelColor: const Color(0xFF9CA3AF),
              indicatorColor: _kBlue,
              indicatorWeight: 2.5,
              indicatorSize: TabBarIndicatorSize.label,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 14),
              tabs: const [Tab(text: 'Lowongan'), Tab(text: 'Lamaran'), Tab(text: 'Tim Rekruter')],
            ),
          ),
          Expanded(child: TabBarView(controller: _tabCtrl, children: [
            _buildLokerTab(isPending),
            _buildLamaranTab(isPending),
            _buildTimTab(),
          ])),
        ]),
      ),
    );
  }

  Widget _buildHeaderSection(Map<String, dynamic> p, bool isPending) {
    return Container(
      color: _kNavy,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 12, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Top bar ──
        Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          RichText(text: const TextSpan(children: [
            TextSpan(text: 'H', style: TextStyle(color: _kBlue, fontSize: 26, fontWeight: FontWeight.w900)),
            TextSpan(text: ' hirelink', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ])),
          const Spacer(),
          Stack(clipBehavior: Clip.none, children: [
            const Icon(Icons.notifications_outlined, color: Colors.white, size: 24),
            Positioned(top: -3, right: -3, child: Container(width: 8, height: 8,
              decoration: const BoxDecoration(color: _kBlue, shape: BoxShape.circle))),
          ]),
          const SizedBox(width: 14),
          CircleAvatar(radius: 17,
            backgroundImage: _profile?['avatar_url'] != null ? NetworkImage(_profile!['avatar_url']) : null,
            backgroundColor: const Color(0xFF1E3A5F),
            child: _profile?['avatar_url'] == null ? const Icon(Icons.person, color: Colors.white60, size: 18) : null),
        ]),
        const SizedBox(height: 20),
        const Text('Pengelolaan Perusahaan',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        const Text('Kelola informasi perusahaan, lowongan, dan lamaran',
            style: TextStyle(color: Colors.white54, fontSize: 13)),
        const SizedBox(height: 20),

        // ── Company card (putih, sudut bulat) ──
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF112240),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            // Baris logo + info + tombol
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Logo kotak putih
              Container(
                width: 60, height: 60,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: p['logo_url'] != null
                      ? Image.network(p['logo_url'], fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _logoInitial(p))
                      : _logoInitial(p),
                ),
              ),
              const SizedBox(width: 14),
              // Nama + verified + industri + lokasi + website
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Text(p['nama'] ?? '-',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 5),
                  if (p['status'] == 'approved')
                    const Icon(Icons.verified, color: _kBlueL, size: 16),
                ]),
                const SizedBox(height: 3),
                // Industri — format "Desain • Teknologi"
                Text(p['industri'] ?? '-',
                    style: const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 5),
                // Lokasi
                Row(children: [
                  const Icon(Icons.location_on_outlined, color: Colors.white38, size: 12),
                  const SizedBox(width: 3),
                  Text(p['lokasi'] ?? '-', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  if ((p['website'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.language, color: Colors.white38, size: 12),
                    const SizedBox(width: 3),
                    Flexible(child: Text(p['website'] ?? '',
                        style: const TextStyle(color: Colors.white38, fontSize: 11),
                        overflow: TextOverflow.ellipsis)),
                  ],
                ]),
              ])),
              const SizedBox(width: 10),
              // Tombol Lihat Profil
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Lihat Profil', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                  SizedBox(width: 4),
                  Icon(Icons.open_in_new, color: Colors.white70, size: 12),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            // Stats row — 3 bubble
            Row(children: [
              _statBubble(Icons.work_outline, _lokerList.length.toString(), 'Lowongan Aktif'),
              const SizedBox(width: 10),
              _statBubble(Icons.people_outline, _pelamarList.length.toString(), 'Lamaran Masuk'),
              const SizedBox(width: 10),
              _statBubble(Icons.verified_user_outlined, '8', 'Tim Rekruter'),
            ]),
          ]),
        ),
        const SizedBox(height: 20),

        // ── Aksi Cepat ──
        const Text('Aksi Cepat',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 12),
        Row(children: [
          _quickAction(Icons.add_circle_outline, 'Buat Lowongan\nBaru',
              () => Get.to(() => const FormLokerScreen())?.then((_) => _load())),
          const SizedBox(width: 12),
          _quickAction(Icons.people_outline, 'Kelola\nLamaran',
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SayaPelamarScreen()))),
          const SizedBox(width: 12),
          _quickAction(Icons.business_center_outlined, 'Edit Profil\nPerusahaan', () {}),
        ]),
      ]),
    );
  }

  Widget _logoInitial(Map<String, dynamic> p) {
    return Center(child: Text(
      (p['nama'] ?? 'P').substring(0, 1).toUpperCase(),
      style: const TextStyle(color: _kBlue, fontSize: 26, fontWeight: FontWeight.bold),
    ));
  }

  Widget _statBubble(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Icon(icon, color: Colors.white60, size: 18),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10), textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1E3A5F),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: _kBlue.withOpacity(0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, height: 1.3), textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }

  Widget _buildLokerTab(bool isPending) {
    if (isPending) return _pendingWarning();
    if (_lokerList.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.work_outline, size: 48, color: Color(0xFFD1D5DB)),
          const SizedBox(height: 12),
          const Text('Belum ada lowongan', style: TextStyle(color: Color(0xFF9CA3AF))),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Get.to(() => const FormLokerScreen())?.then((_) => _load()),
            icon: const Icon(Icons.add),
            label: const Text('Buat Lowongan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kBlue, foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ]),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: _lokerList.length,
      itemBuilder: (_, i) {
        final job = _lokerList[i];
        final count = _pelamarList.where((p) => p['loker_id'] == job['id']).length;
        return _lokerCard(job, count);
      },
    );
  }

  Widget _lokerCard(Map<String, dynamic> job, int count) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF1F8)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(12)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: job['gambar'] != null
                ? Image.network(job['gambar'], fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.business, color: _kBlue))
                : const Icon(Icons.business, color: _kBlue, size: 22),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(job['jabatan'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _kNavy)),
          const SizedBox(height: 3),
          Row(children: [
            Container(width: 7, height: 7, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text('Aktif  ·  ${_timeAgo(job['created_at'])}', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 11)),
          ]),
          const SizedBox(height: 3),
          Row(children: [
            const Icon(Icons.location_on_outlined, size: 11, color: Color(0xFF9CA3AF)),
            const SizedBox(width: 2),
            Text('${job['wilayah'] ?? '-'}  ·  ${job['tipe'] ?? '-'}',
                style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
          ]),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(count.toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _kBlue)),
          const Text('Lamaran', style: TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
        ]),
        const SizedBox(width: 4),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Color(0xFF9CA3AF), size: 20),
          onSelected: (v) {
            if (v == 'edit') Get.to(() => FormLokerScreen(lokerData: job))?.then((_) => _load());
            if (v == 'delete') _deleteLoker(job['id']);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(color: Colors.red))),
          ],
        ),
      ]),
    );
  }

  Future<void> _deleteLoker(String id) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Hapus Lowongan'),
      content: const Text('Yakin ingin menghapus?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red))),
      ],
    ));
    if (ok == true) { await _sb.from('loker').delete().eq('id', id); _load(); }
  }

  Widget _buildLamaranTab(bool isPending) {
    if (isPending) return _pendingWarning();
    if (_pelamarList.isEmpty) {
      return const Center(child: Text('Belum ada lamaran', style: TextStyle(color: Color(0xFF9CA3AF))));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pelamarList.length,
      itemBuilder: (_, i) {
        final p = _pelamarList[i];
        final status = p['status'] ?? 'menunggu';
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEEF1F8)),
          ),
          child: Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundImage: p['avatar_url'] != null ? NetworkImage(p['avatar_url']) : null,
              backgroundColor: const Color(0xFFE8F0FF),
              child: p['avatar_url'] == null
                  ? Text((p['nama'] ?? 'P').substring(0, 1).toUpperCase(),
                      style: const TextStyle(color: _kBlue, fontWeight: FontWeight.bold))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p['nama'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(p['loker']?['jabatan'] ?? '-', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
            ])),
            _statusBadge(status),
          ]),
        );
      },
    );
  }

  Widget _statusBadge(String s) {
    Color c;
    String l;
    switch (s.toLowerCase()) {
      case 'diterima': c = Colors.green;  l = 'Diterima';  break;
      case 'ditolak':  c = Colors.red;    l = 'Ditolak';   break;
      case 'reviewed':  c = Colors.orange; l = 'Reviewed';  break;
      default:          c = _kBlue;        l = 'Pending';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(l, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildTimTab() {
    return const Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.group_outlined, size: 48, color: Color(0xFFD1D5DB)),
        SizedBox(height: 12),
        Text('Fitur tim rekruter segera hadir', style: TextStyle(color: Color(0xFF9CA3AF))),
      ]),
    );
  }

  Widget _pendingWarning() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.hourglass_top, color: Colors.orange, size: 32),
          ),
          const SizedBox(height: 16),
          const Text('Menunggu Verifikasi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kNavy)),
          const SizedBox(height: 8),
          const Text('Fitur ini tersedia setelah perusahaan Anda diverifikasi oleh admin.',
              textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF6B7280))),
        ]),
      ),
    );
  }
}
