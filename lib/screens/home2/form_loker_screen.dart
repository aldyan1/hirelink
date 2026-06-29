import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../main.dart';
import '../../utils/app_feedback.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);
const _kBg = Color(0xFFF4F6FA);

class FormLokerScreen extends StatefulWidget {
  final Map<String, dynamic>? lokerData;
  const FormLokerScreen({super.key, this.lokerData});

  @override
  State<FormLokerScreen> createState() => _FormLokerScreenState();
}

class _FormLokerScreenState extends State<FormLokerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _jabatanController = TextEditingController();
  final _tempatController = TextEditingController();
  final _detailController = TextEditingController();
  final _gajiController = TextEditingController();
  final _wilayahController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _pengalamanController = TextEditingController();
  final _pendidikanController = TextEditingController();
  final _jamKerjaController = TextEditingController();
  final _bahasaController = TextEditingController();

  String? _selectedKategoriId;
  String? _selectedJenisPekerjaanId;
  String? _tipe;

  List<Map<String, dynamic>> _kategoriList = [];
  List<Map<String, dynamic>> _jenisPekerjaanList = [];
  List<Map<String, dynamic>> _tipePekerjaanList = [];

  File? _imageFile;
  Uint8List? _webImage;
  String? _imageName;
  String? _existingImageUrl;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _fetchKategori();
    _fetchJenisPekerjaan();
    _fetchTipePekerjaan();

    if (widget.lokerData != null) {
      final l = widget.lokerData!;
      _jabatanController.text = l['jabatan'] ?? '';
      _tempatController.text = l['tempat'] ?? '';
      _detailController.text = l['detail'] ?? '';
      _gajiController.text = l['gaji'] ?? '';
      _wilayahController.text = l['wilayah'] ?? '';
      _deskripsiController.text = l['deskripsi'] ?? '';
      _pengalamanController.text = l['pengalaman'] ?? '';
      _pendidikanController.text = l['pendidikan'] ?? '';
      _jamKerjaController.text = l['jam_kerja'] ?? '';
      _bahasaController.text = l['bahasa'] ?? '';
      _selectedKategoriId = l['kategori_id']?.toString();
      _selectedJenisPekerjaanId = l['jenis_pekerjaan_id']?.toString();
      _tipe = l['tipe']?.toString().toLowerCase();
      _existingImageUrl = l['gambar'];
    }
  }

  @override
  void dispose() {
    _jabatanController.dispose();
    _tempatController.dispose();
    _detailController.dispose();
    _gajiController.dispose();
    _wilayahController.dispose();
    _deskripsiController.dispose();
    _pengalamanController.dispose();
    _pendidikanController.dispose();
    _jamKerjaController.dispose();
    _bahasaController.dispose();
    super.dispose();
  }

  Future<void> _fetchKategori() async {
    try {
      final data = await supabase.from('kategori').select();
      if (mounted) setState(() => _kategoriList = List<Map<String, dynamic>>.from(data));
    } catch (e) { debugPrint('Error fetch kategori: $e'); }
  }

  Future<void> _fetchJenisPekerjaan() async {
    try {
      final data = await supabase.from('jenis_pekerjaan').select().order('nama');
      if (mounted) setState(() => _jenisPekerjaanList = List<Map<String, dynamic>>.from(data));
    } catch (e) { debugPrint('Error fetch jenis pekerjaan: $e'); }
  }

  Future<void> _fetchTipePekerjaan() async {
    try {
      try {
        final data = await supabase.from('tipe_pekerjaan').select().order('nama');
        if (mounted) {
          setState(() => _tipePekerjaanList = List<Map<String, dynamic>>.from(data));
        }
      } catch (_) {
        final data = await supabase.from('jenis_pekerjaan').select().order('nama');
        if (mounted) {
          setState(() => _tipePekerjaanList = List<Map<String, dynamic>>.from(data));
        }
      }
    } catch (e) {
      debugPrint('Error fetch tipe pekerjaan: $e');
    }
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      final fileName = 'loker/${DateTime.now().millisecondsSinceEpoch}.${picked.name.split('.').last}';
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        setState(() { _webImage = bytes; _imageName = fileName; });
      } else {
        setState(() { _imageFile = File(picked.path); _imageName = fileName; });
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_tipe == null) {
      showAppSnack('Peringatan', 'Pilih tipe pekerjaan terlebih dahulu',
          type: AppFeedbackType.warning);
      return;
    }
    setState(() => _submitting = true);
    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        showAppSnack('Gagal', 'Sesi login berakhir, silakan login ulang',
            type: AppFeedbackType.error);
        return;
      }

      final perusahaan = await supabase
          .from('perusahaan')
          .select('nama')
          .eq('user_id', user.id)
          .maybeSingle();
      final namaPerusahaan = (perusahaan?['nama'] ?? _tempatController.text).toString().trim();

      String? imageUrl = _existingImageUrl;
      if (_webImage != null) {
        await supabase.storage.from('loker-images').uploadBinary(_imageName!, _webImage!);
        imageUrl = supabase.storage.from('loker-images').getPublicUrl(_imageName!);
      } else if (_imageFile != null) {
        await supabase.storage.from('loker-images').upload(_imageName!, _imageFile!);
        imageUrl = supabase.storage.from('loker-images').getPublicUrl(_imageName!);
      }

      final payload = {
        'user_id': user.id,
        'gambar': imageUrl,
        'jabatan': _jabatanController.text.trim(),
        'tempat': namaPerusahaan,
        'kategori_id': _selectedKategoriId,
        'jenis_pekerjaan_id': _selectedJenisPekerjaanId,
        'detail': _detailController.text.trim(),
        'gaji': _gajiController.text.trim(),
        'wilayah': _wilayahController.text.trim(),
        'deskripsi': _deskripsiController.text.trim(),
        'tipe': _tipe,
        'pengalaman': _pengalamanController.text.trim(),
        'pendidikan': _pendidikanController.text.trim(),
        'jam_kerja': _jamKerjaController.text.trim(),
        'bahasa': _bahasaController.text.trim(),
      };

      if (widget.lokerData != null) {
        await supabase.from('loker').update(payload).eq('id', widget.lokerData!['id']);
        showAppSnack('Berhasil', 'Lowongan berhasil diperbarui', type: AppFeedbackType.success);
      } else {
        await supabase.from('loker').insert(payload);
        showAppSnack('Berhasil', 'Lowongan berhasil ditambahkan', type: AppFeedbackType.success);
      }

      Get.back();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menyimpan: $e', type: AppFeedbackType.error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _buildImageSelector() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 180, width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD1E0FF), width: 1.5),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: _webImage != null
              ? Stack(fit: StackFit.expand, children: [Image.memory(_webImage!, fit: BoxFit.cover), _changeOverlay()])
              : _imageFile != null
                  ? Stack(fit: StackFit.expand, children: [Image.file(_imageFile!, fit: BoxFit.cover), _changeOverlay()])
                  : _existingImageUrl != null
                      ? Stack(fit: StackFit.expand, children: [Image.network(_existingImageUrl!, fit: BoxFit.cover), _changeOverlay()])
                      : Container(
                          color: const Color(0xFFF5F8FF),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: const BoxDecoration(color: Color(0xFFE8F0FF), shape: BoxShape.circle),
                              child: const Icon(Icons.add_photo_alternate_outlined, color: _kBlue, size: 28),
                            ),
                            const SizedBox(height: 10),
                            const Text('Pilih Gambar / Logo', style: TextStyle(color: _kBlue, fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 4),
                            const Text('Format JPG/PNG, Maks. 2MB', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11)),
                          ]),
                        ),
        ),
      ),
    );
  }

  Widget _changeOverlay() {
    return Positioned(
      bottom: 12, right: 12,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: Colors.black.withOpacity(0.65), borderRadius: BorderRadius.circular(20)),
        child: const Row(children: [
          Icon(Icons.edit_outlined, color: Colors.white, size: 14),
          SizedBox(width: 4),
          Text('Ubah Gambar', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _buildTipeSelector() {
    final fallbackTypes = [
      {'value': 'onsite', 'label': 'On-site', 'icon': Icons.location_city},
      {'value': 'remote', 'label': 'Remote', 'icon': Icons.home_work},
      {'value': 'hybrid', 'label': 'Hybrid', 'icon': Icons.sync_alt},
    ];
    final types = _tipePekerjaanList.isEmpty
        ? fallbackTypes
        : _tipePekerjaanList.map((t) {
            final nama = (t['nama'] ?? '').toString();
            final value = (t['value'] ?? nama).toString().toLowerCase();
            return {'value': value, 'label': nama, 'icon': Icons.workspaces_outline};
          }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tipe Kerja', style: TextStyle(color: _kNavy, fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = (constraints.maxWidth - 16) / 3;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: types.map((t) {
                final active = _tipe == t['value'];
                return SizedBox(
                  width: itemWidth.clamp(92.0, 180.0).toDouble(),
                  child: GestureDetector(
                    onTap: () => setState(() => _tipe = t['value'] as String),
                    child: Container(
                      height: 78,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      decoration: BoxDecoration(
                        color: active ? _kBlue.withOpacity(0.08) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? _kBlue : const Color(0xFFE5E7EB),
                          width: active ? 1.8 : 1,
                        ),
                      ),
                      child: Column(children: [
                        Icon(t['icon'] as IconData,
                            color: active ? _kBlue : const Color(0xFF6B7280), size: 20),
                        const SizedBox(height: 6),
                        Text(
                          t['label'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: active ? _kBlue : const Color(0xFF1F2937),
                            fontWeight: active ? FontWeight.bold : FontWeight.normal,
                            fontSize: 12,
                          ),
                        ),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: const Color(0xFFEEF1F8)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: _kNavy, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 14),
        ...children,
      ]),
    );
  }

  InputDecoration _inp(String label, IconData icon, {String? hint}) => InputDecoration(
    labelText: label, hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
    prefixIcon: Icon(icon, color: _kBlue, size: 20),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kBlue, width: 1.8)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
    filled: true, fillColor: const Color(0xFFFAFAFB),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: Text(widget.lokerData != null ? 'Edit Lowongan' : 'Tambah Lowongan Baru',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        backgroundColor: _kNavy,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: _submitting
          ? const Center(child: CircularProgressIndicator(color: _kBlue))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: Form(
                key: _formKey,
                child: Column(children: [
                  _buildImageSelector(),
                  const SizedBox(height: 16),

                  // Informasi Utama
                  _section('Informasi Utama', [
                    TextFormField(
                      controller: _jabatanController,
                      decoration: _inp('Jabatan / Posisi Kerja', Icons.work_outline, hint: 'Contoh: Mobile Developer'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Jabatan wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedKategoriId,
                      items: _kategoriList.map((k) => DropdownMenuItem<String>(
                          value: k['id'].toString(),
                          child: Text(k['nama'], style: const TextStyle(fontSize: 14)))).toList(),
                      onChanged: (v) => setState(() => _selectedKategoriId = v),
                      decoration: _inp('Kategori Lowongan', Icons.category_outlined),
                      validator: (v) => v == null ? 'Kategori wajib dipilih' : null,
                      dropdownColor: Colors.white,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedJenisPekerjaanId,
                      items: _jenisPekerjaanList.map((j) => DropdownMenuItem<String>(
                          value: j['id'].toString(),
                          child: Text(j['nama'], style: const TextStyle(fontSize: 14)))).toList(),
                      onChanged: (v) => setState(() => _selectedJenisPekerjaanId = v),
                      decoration: _inp('Jenis Pekerjaan', Icons.work_history_outlined, hint: 'Pilih jenis pekerjaan'),
                      dropdownColor: Colors.white,
                    ),
                  ]),

                  // Detail & Kompensasi
                  _section('Detail & Kompensasi', [
                    _buildTipeSelector(),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _wilayahController,
                      decoration: _inp('Wilayah / Kota', Icons.location_on_outlined, hint: 'Contoh: Jakarta Selatan'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Wilayah wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _gajiController,
                      decoration: _inp('Kisaran Gaji', Icons.monetization_on_outlined, hint: 'Contoh: 8.000.000 - 12.000.000'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Gaji wajib diisi' : null,
                    ),
                  ]),

                  // Informasi Tambahan
                  _section('Informasi Tambahan', [
                    TextFormField(
                      controller: _pengalamanController,
                      decoration: _inp('Pengalaman Kerja', Icons.work_history_outlined, hint: 'Contoh: 1-3 Tahun'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Pengalaman wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pendidikanController,
                      decoration: _inp('Pendidikan Terakhir', Icons.school_outlined, hint: 'Contoh: Minimal S1 / D3'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Pendidikan wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _jamKerjaController,
                      decoration: _inp('Jam Kerja', Icons.access_time_outlined, hint: 'Contoh: Full-time / Part-time'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Jam kerja wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _bahasaController,
                      decoration: _inp('Kemampuan Bahasa', Icons.language_outlined, hint: 'Contoh: Indonesia, Inggris'),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Bahasa wajib diisi' : null,
                    ),
                  ]),

                  // Tentang Posisi & Kualifikasi
                  _section('Tentang Posisi & Persyaratan', [
                    TextFormField(
                      controller: _deskripsiController,
                      decoration: _inp('Tentang Posisi (Deskripsi)', Icons.description_outlined,
                          hint: 'Jelaskan peran, tanggung jawab, dan tentang tim Anda...'),
                      maxLines: 4,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Deskripsi wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _detailController,
                      decoration: _inp('Kualifikasi & Persyaratan', Icons.list_alt_outlined,
                          hint: 'Pisahkan setiap poin dengan menekan ENTER/Baris Baru'),
                      maxLines: 5,
                      validator: (v) => v == null || v.trim().isEmpty ? 'Kualifikasi wajib diisi' : null,
                    ),
                  ]),

                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity, height: 52,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kBlue, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: Text(widget.lokerData != null ? 'Simpan Perubahan' : 'Pasang Lowongan Sekarang',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }
}
