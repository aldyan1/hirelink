import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import '../../widgets/header_actions.dart';
import 'detail_riwayat_screen.dart';
import 'menu.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class LamaranScreen extends StatefulWidget {
  const LamaranScreen({super.key});
  @override
  State<LamaranScreen> createState() => _LamaranScreenState();
}

class _LamaranScreenState extends State<LamaranScreen> {
  final _sb = Supabase.instance.client;
  List<Map<String, dynamic>> _list = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      final d = await _sb.from('pelamar')
          .select('*, loker:loker_id(jabatan, tempat, gambar)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      setState(() { _list = List<Map<String, dynamic>>.from(d); _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'diterima': case 'accepted': return Colors.green;
      case 'ditolak':  case 'rejected': return Colors.red;
      case 'reviewed':  return Colors.orange;
      case 'withdrawn': return const Color(0xFF6B7280);
      default: return _kBlue;
    }
  }

  String _statusLabel(String s) {
    switch (s.toLowerCase()) {
      case 'diterima': case 'accepted': return 'Diterima';
      case 'ditolak':  case 'rejected': return 'Ditolak';
      case 'reviewed':  return 'Reviewed';
      case 'withdrawn': return 'Ditarik';
      default: return 'Pending';
    }
  }

  String _formatDate(String? iso) {
    if (iso == null) return '';
    try { return DateFormat('dd MMM yyyy').format(DateTime.parse(iso)); } catch (_) { return iso; }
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
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, 20),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Lamaran Saya', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ),
                const HeaderActions(),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _kBlue))
                : _list.isEmpty
                    ? Center(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Container(width: 80, height: 80,
                            decoration: BoxDecoration(color: const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(20)),
                            child: const Icon(Icons.description_outlined, color: _kBlue, size: 40)),
                          const SizedBox(height: 16),
                          const Text('Belum ada lamaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kNavy)),
                          const SizedBox(height: 6),
                          const Text('Mulai lamar pekerjaan dari halaman Cari', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
                        ]),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetch, color: _kBlue,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _list.length,
                          itemBuilder: (_, i) => _card(_list[i]),
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: const Menu(currentIndex: 2),
    );
  }

  Widget _card(Map<String, dynamic> item) {
    final loker = item['loker'] ?? {};
    final status = item['status'] ?? 'menunggu';
    final color = _statusColor(status);

    return GestureDetector(
      onTap: () => Get.to(() => const DetailRiwayatScreen(), arguments: item),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F8)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(color: const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(14)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: loker['gambar'] != null
                    ? Image.network(loker['gambar'], fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.business, color: _kBlue))
                    : const Icon(Icons.business, color: _kBlue, size: 26),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(loker['jabatan'] ?? '-', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _kNavy), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Row(children: [
                    Text(loker['tempat'] ?? '-', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                    const SizedBox(width: 3),
                    const Icon(Icons.verified, color: _kBlue, size: 13),
                  ]),
                  const SizedBox(height: 5),
                  Text('Dilamar: ${_formatDate(item['created_at'])}', style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(_statusLabel(status), style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}
