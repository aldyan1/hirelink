import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/app_feedback.dart';
import 'admin_sidebar.dart';

class KategoriScreen extends StatefulWidget {
  const KategoriScreen({super.key});

  @override
  State<KategoriScreen> createState() => _KategoriScreenState();
}

class _KategoriScreenState extends State<KategoriScreen> {
  final supabase = Supabase.instance.client;
  final _namaController = TextEditingController();
  List<Map<String, dynamic>> _list = [];
  bool _isLoading = false;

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
      final data = await supabase
          .from('kategori')
          .select()
          .order('nama', ascending: true);
      setState(() => _list = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      showAppSnack('Gagal', 'Gagal memuat: $e', type: AppFeedbackType.error);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _tambah() async {
    final nama = _namaController.text.trim();
    if (nama.isEmpty) {
      showAppSnack('Perhatian', 'Nama kategori tidak boleh kosong',
          type: AppFeedbackType.warning);
      return;
    }
    try {
      await supabase.from('kategori').insert({'nama': nama});
      _namaController.clear();
      showAppSnack('Berhasil', 'Kategori "$nama" ditambahkan',
          type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menambahkan: $e',
          type: AppFeedbackType.error);
    }
  }

  Future<void> _hapus(String id, String nama) async {
    final confirm = await showAppConfirmDialog(
      context,
      title: 'Hapus Kategori',
      message: 'Hapus kategori "$nama"?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;

    try {
      await supabase.from('kategori').delete().eq('id', id);
      showAppSnack('Berhasil', 'Kategori dihapus',
          type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus: $e',
          type: AppFeedbackType.error);
    }
  }

  Future<void> _editDialog(Map<String, dynamic> item) async {
    final ctrl = TextEditingController(text: item['nama']);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Kategori'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Nama Kategori'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0)),
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    try {
      await supabase.from('kategori').update({'nama': result}).eq('id', item['id']);
      showAppSnack('Berhasil', 'Kategori diperbarui',
          type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal update: $e',
          type: AppFeedbackType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      drawer: const AdminSidebar(),
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetch),
        ],
      ),
      body: Column(
        children: [
          // Form tambah
          Container(
            color: const Color(0xFF1565C0),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _namaController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Nama kategori baru...',
                      hintStyle: const TextStyle(color: Colors.white60),
                      prefixIcon: const Icon(Icons.category, color: Colors.white60, size: 20),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.15),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _tambah,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1565C0),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                  child: const Text('Tambah',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Text('${_list.length} kategori',
                    style: const TextStyle(color: Colors.black54, fontSize: 13)),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF1565C0)))
                : _list.isEmpty
                    ? const Center(child: Text('Belum ada kategori'))
                    : RefreshIndicator(
                        onRefresh: _fetch,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _list.length,
                          itemBuilder: (_, i) {
                            final item = _list[i];
                            return _buildCard(item);
                          },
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
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFE8EEFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.label_rounded,
                color: Color(0xFF1565C0), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item['nama'] ?? '-',
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Color(0xFF1A1A2E)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined,
                color: Color(0xFF1565C0), size: 20),
            onPressed: () => _editDialog(item),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline,
                color: Colors.redAccent, size: 20),
            onPressed: () => _hapus(item['id'], item['nama']),
          ),
        ],
      ),
    );
  }
}
