import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/app_feedback.dart';
import 'admin_sidebar.dart';

class JenisPekerjaanScreen extends StatefulWidget {
  const JenisPekerjaanScreen({super.key});

  @override
  State<JenisPekerjaanScreen> createState() => _JenisPekerjaanScreenState();
}

class _JenisPekerjaanScreenState extends State<JenisPekerjaanScreen> {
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
          .from('jenis_pekerjaan')
          .select()
          .order('nama', ascending: true);
      setState(() => _list = List<Map<String, dynamic>>.from(data));
    } catch (e) {
      showAppSnack('Gagal', 'Gagal memuat jenis pekerjaan: $e',
          type: AppFeedbackType.error);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _tambah() async {
    final nama = _namaController.text.trim();
    if (nama.isEmpty) {
      showAppSnack('Perhatian', 'Nama jenis pekerjaan tidak boleh kosong',
          type: AppFeedbackType.warning);
      return;
    }
    try {
      await supabase.from('jenis_pekerjaan').insert({'nama': nama});
      _namaController.clear();
      showAppSnack('Berhasil', 'Jenis pekerjaan "$nama" ditambahkan',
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
      title: 'Hapus Jenis Pekerjaan',
      message: 'Yakin ingin menghapus jenis pekerjaan "$nama"?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;

    try {
      await supabase.from('jenis_pekerjaan').delete().eq('id', id);
      showAppSnack('Berhasil', 'Jenis pekerjaan berhasil dihapus',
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Jenis Pekerjaan'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Nama Jenis Pekerjaan'),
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
      await supabase.from('jenis_pekerjaan').update({'nama': result}).eq('id', item['id']);
      showAppSnack('Berhasil', 'Jenis pekerjaan diperbarui',
          type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal memperbarui: $e',
          type: AppFeedbackType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      drawer: const AdminSidebar(),
      appBar: AppBar(
        title: const Text('Kelola Jenis Pekerjaan'),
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
                      hintText: 'Tambah jenis pekerjaan baru...',
                      hintStyle: const TextStyle(color: Colors.white70),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.15),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _tambah,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF1565C0),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          // List data
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF1565C0)))
                : _list.isEmpty
                    ? const Center(child: Text('Belum ada data jenis pekerjaan.', style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _list.length,
                        itemBuilder: (context, index) {
                          final item = _list[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            color: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                            borderOnForeground: false,
                            child: ListTile(
                              title: Text(item['nama'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                                    onPressed: () => _editDialog(item),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _hapus(item['id'].toString(), item['nama'] ?? ''),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
