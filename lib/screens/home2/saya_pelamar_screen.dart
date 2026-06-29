import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import 'detail_pelamar_screen.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class SayaPelamarScreen extends StatefulWidget {
  const SayaPelamarScreen({super.key});
  @override
  State<SayaPelamarScreen> createState() => _SayaPelamarScreenState();
}

class _SayaPelamarScreenState extends State<SayaPelamarScreen> {
  final _sb = Supabase.instance.client;
  List<Map<String, dynamic>> _list = [];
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
      if (user == null) return;

      final data = await _sb
          .from('pelamar')
          .select('*, loker:loker_id(id, jabatan, tempat, gambar, user_id)')
          .order('created_at', ascending: false);

      final filtered = (data as List).where((item) {
        final loker = item['loker'];
        return loker != null && loker['user_id'] == user.id;
      }).cast<Map<String, dynamic>>().toList();

      setState(() { _list = filtered; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'diterima': return Colors.green;
      case 'ditolak':  return Colors.red;
      case 'reviewed':  return Colors.orange;
      default: return _kBlue;
    }
  }

  String _statusLabel(String s) {
    switch (s.toLowerCase()) {
      case 'diterima': return 'Diterima';
      case 'ditolak':  return 'Ditolak';
      case 'reviewed':  return 'Reviewed';
      default: return 'Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: _kNavy,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Pelamar Masuk',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetch,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _kBlue))
          : _list.isEmpty
              ? Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(color: const Color(0xFFE8F0FF), borderRadius: BorderRadius.circular(20)),
                      child: const Icon(Icons.people_outline, color: _kBlue, size: 40)),
                    const SizedBox(height: 16),
                    const Text('Belum ada pelamar',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _kNavy)),
                    const SizedBox(height: 6),
                    const Text('Pelamar akan muncul setelah ada yang melamar lowongan Anda',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
                  ]),
                )
              : RefreshIndicator(
                  onRefresh: _fetch,
                  color: _kBlue,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _list.length,
                    itemBuilder: (_, i) => _buildCard(_list[i]),
                  ),
                ),
    );
  }

  Widget _buildCard(Map<String, dynamic> item) {
    final loker = item['loker'] ?? {};
    final status = item['status'] ?? 'menunggu';
    final color = _statusColor(status);
    final tanggal = item['created_at'] != null
        ? DateFormat('dd MMM yyyy').format(DateTime.parse(item['created_at']))
        : '-';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailPelamarScreen(pelamar: item)),
      ).then((_) => _fetch()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEEF1F8)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            // Avatar pelamar
            CircleAvatar(
              radius: 26,
              backgroundImage: item['avatar_url'] != null ? NetworkImage(item['avatar_url']) : null,
              backgroundColor: const Color(0xFFE8F0FF),
              child: item['avatar_url'] == null
                  ? Text(
                      (item['nama'] ?? 'P').substring(0, 1).toUpperCase(),
                      style: const TextStyle(color: _kBlue, fontWeight: FontWeight.bold, fontSize: 16))
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['nama'] ?? 'Tanpa Nama',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _kNavy),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('${loker['jabatan'] ?? '-'} · ${loker['tempat'] ?? '-'}',
                      style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.calendar_today_outlined, size: 11, color: Color(0xFF9CA3AF)),
                    const SizedBox(width: 3),
                    Text(tanggal, style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11)),
                  ]),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_statusLabel(status),
                      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 6),
                const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF), size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
