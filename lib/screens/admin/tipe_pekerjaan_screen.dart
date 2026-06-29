import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/app_feedback.dart';
import 'admin_sidebar.dart';

class TipePekerjaanScreen extends StatefulWidget {
  const TipePekerjaanScreen({super.key});

  @override
  State<TipePekerjaanScreen> createState() => _TipePekerjaanScreenState();
}

class _TipePekerjaanScreenState extends State<TipePekerjaanScreen> {
  final supabase = Supabase.instance.client;
  final _namaController = TextEditingController();
  List<Map<String, dynamic>> _list = [];
  bool _isLoading = false;
  bool _useLegacyTable = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _namaController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _isLoading = true);
    try {
      try {
        final data = await supabase.from('tipe_pekerjaan').select().order('nama');
        if (mounted) {
          setState(() {
            _list = List<Map<String, dynamic>>.from(data);
            _useLegacyTable = false;
          });
        }
      } catch (_) {
        final data = await supabase.from('jenis_pekerjaan').select().order('nama');
        if (mounted) {
          setState(() {
            _list = List<Map<String, dynamic>>.from(data);
            _useLegacyTable = true;
          });
        }
      }
    } catch (e) {
      showAppSnack('Gagal', 'Gagal memuat tipe pekerjaan: $e', type: AppFeedbackType.error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _tambah() async {
    final nama = _namaController.text.trim();
    if (nama.isEmpty) {
      showAppSnack('Perhatian', 'Nama tipe pekerjaan tidak boleh kosong', type: AppFeedbackType.warning);
      return;
    }

    try {
      if (_useLegacyTable) {
        await supabase.from('jenis_pekerjaan').insert({'nama': nama});
      } else {
        await supabase.from('tipe_pekerjaan').insert({
          'nama': nama,
          'value': nama.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
        });
      }
      _namaController.clear();
      showAppSnack('Berhasil', 'Tipe pekerjaan "$nama" ditambahkan', type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menambahkan tipe pekerjaan: $e', type: AppFeedbackType.error);
    }
  }

  Future<void> _hapus(Map<String, dynamic> item) async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Hapus Tipe Pekerjaan',
      message: 'Yakin ingin menghapus tipe pekerjaan "${item['nama'] ?? '-'}"?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!ok) return;

    try {
      final table = _useLegacyTable ? 'jenis_pekerjaan' : 'tipe_pekerjaan';
      await supabase.from(table).delete().eq('id', item['id']);
      showAppSnack('Berhasil', 'Tipe pekerjaan berhasil dihapus', type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus tipe pekerjaan: $e', type: AppFeedbackType.error);
    }
  }

  Future<void> _editDialog(Map<String, dynamic> item) async {
    final ctrl = TextEditingController(text: item['nama'] ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Edit Tipe Pekerjaan',
            style: TextStyle(fontWeight: FontWeight.bold, color: kFeedbackNavy)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama Tipe Pekerjaan'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: kFeedbackBlue, foregroundColor: Colors.white),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;

    try {
      if (_useLegacyTable) {
        await supabase.from('jenis_pekerjaan').update({'nama': result}).eq('id', item['id']);
      } else {
        await supabase.from('tipe_pekerjaan').update({
          'nama': result,
          'value': result.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
        }).eq('id', item['id']);
      }
      showAppSnack('Berhasil', 'Tipe pekerjaan diperbarui', type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal memperbarui tipe pekerjaan: $e', type: AppFeedbackType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      drawer: const AdminSidebar(),
      appBar: AppBar(
        title: const Text('Kelola Tipe'),
        backgroundColor: kFeedbackBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _fetch)],
      ),
      body: Column(
        children: [
          Container(
            color: kFeedbackBlue,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _namaController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Tambah tipe pekerjaan...',
                      hintStyle: const TextStyle(color: Colors.white70),
                      prefixIcon: const Icon(Icons.workspaces_outline, color: Colors.white70, size: 20),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.15),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _tambah,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: kFeedbackBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  child: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: kFeedbackBlue))
                : _list.isEmpty
                    ? const Center(child: Text('Belum ada tipe pekerjaan'))
                    : RefreshIndicator(
                        onRefresh: _fetch,
                        color: kFeedbackBlue,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _list.length,
                          itemBuilder: (_, i) => _buildCard(_list[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: const Color(0xFFE8EEFF), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.workspaces_outline, color: kFeedbackBlue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item['nama'] ?? '-',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: kFeedbackNavy),
            ),
          ),
          IconButton(icon: const Icon(Icons.edit_outlined, color: kFeedbackBlue, size: 20), onPressed: () => _editDialog(item)),
          IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), onPressed: () => _hapus(item)),
        ],
      ),
    );
  }
}
