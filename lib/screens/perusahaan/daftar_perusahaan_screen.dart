import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/supabase_service.dart';
import '../../utils/app_routes.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);
const _kBlueL = Color(0xFF1E88E5);
const _kBg = Color(0xFFF4F6FA);

class DaftarPerusahaanScreen extends StatefulWidget {
  const DaftarPerusahaanScreen({super.key});

  @override
  State<DaftarPerusahaanScreen> createState() => _DaftarPerusahaanScreenState();
}

class _DaftarPerusahaanScreenState extends State<DaftarPerusahaanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _websiteController = TextEditingController();
  final _industryController = TextEditingController();
  final _lokasiController = TextEditingController();
  final _deskripsiController = TextEditingController();

  bool _isLoading = false;
  XFile? _logoFile;
  Uint8List? _webLogoBytes;
  String? _existingLogoUrl;

  final supabase = Supabase.instance.client;
  final _service = SupabaseService();
  
  Map<String, dynamic>? _editData;

  @override
  void initState() {
    super.initState();
    _editData = Get.arguments as Map<String, dynamic>?;
    if (_editData != null) {
      _namaController.text = _editData!['nama'] ?? '';
      _websiteController.text = _editData!['website'] ?? '';
      _industryController.text = _editData!['industri'] ?? '';
      _lokasiController.text = _editData!['lokasi'] ?? '';
      _deskripsiController.text = _editData!['deskripsi'] ?? '';
      _existingLogoUrl = _editData!['logo_url'];
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _websiteController.dispose();
    _industryController.dispose();
    _lokasiController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _logoFile = picked);
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        setState(() => _webLogoBytes = bytes);
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw 'User belum login';

      Get.offAllNamed(AppRoutes.perusahaanSaya);

      String? logoUrl = _existingLogoUrl;
      if (_logoFile != null) {
        final fileName =
            'company-logos/${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        logoUrl = kIsWeb && _webLogoBytes != null
            ? await _service.uploadImageBytes(_webLogoBytes!, fileName, 'company-logos')
            : await _service.uploadImage(File(_logoFile!.path), fileName, 'company-logos');
      }

      final data = {
        'nama': _namaController.text.trim(),
        'website': _websiteController.text.trim(),
        'industri': _industryController.text.trim(),
        'lokasi': _lokasiController.text.trim(),
        'deskripsi': _deskripsiController.text.trim(),
        'logo_url': logoUrl,
      };

      if (_editData != null) {
        await supabase
            .from('perusahaan')
            .update(data)
            .eq('id', _editData!['id']);
      } else {
        data['user_id'] = user.id;
        data['status'] = 'pending';
        await supabase.from('perusahaan').insert(data);
      }

      Get.offAllNamed(AppRoutes.perusahaanSaya);
      Get.snackbar(
        'Berhasil',
        _editData != null
            ? 'Profil perusahaan diperbarui.'
            : 'Pendaftaran perusahaan dikirim. Menunggu verifikasi admin.',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar('Error', 'Gagal menyimpan data: $e',
          backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputStyle(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
      prefixIcon: Icon(icon, color: _kBlue, size: 20),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE5E7EB))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _kBlue, width: 1.8)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red)),
      filled: true,
      fillColor: const Color(0xFFFAFAFB),
    );
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? logoPreview;
    if (_webLogoBytes != null) {
      logoPreview = MemoryImage(_webLogoBytes!);
    } else if (_logoFile != null && !kIsWeb) {
      logoPreview = FileImage(File(_logoFile!.path));
    } else if (_existingLogoUrl != null) {
      logoPreview = NetworkImage(_existingLogoUrl!);
    }

    final isEdit = _editData != null;

    return Scaffold(
      backgroundColor: _kBg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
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
          child: AppBar(
            title: Text(isEdit ? 'Edit Profil Perusahaan' : 'Daftarkan Perusahaan Baru',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            centerTitle: true,
            elevation: 0,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _kBlue))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Logo Picker UI
                    GestureDetector(
                      onTap: _pickLogo,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            width: 110,
                            height: 110,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFD1E0FF), width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.06),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                )
                              ],
                              image: logoPreview != null
                                  ? DecorationImage(image: logoPreview, fit: BoxFit.cover)
                                  : null,
                            ),
                            child: logoPreview == null
                                ? const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_photo_alternate_outlined, color: _kBlue, size: 32),
                                      SizedBox(height: 4),
                                      Text('Logo Perusahaan',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(color: _kBlue, fontSize: 9, fontWeight: FontWeight.bold)),
                                    ],
                                  )
                                : null,
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: _kBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Section Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ],
                        border: Border.all(color: const Color(0xFFEEF1F8)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Informasi Perusahaan',
                              style: TextStyle(color: _kNavy, fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _namaController,
                            decoration: _inputStyle('Nama Perusahaan', Icons.business, hint: 'Contoh: PT. Akara Technology'),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama perusahaan wajib diisi' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _industryController,
                            decoration: _inputStyle('Kategori Industri', Icons.category_outlined, hint: 'Contoh: IT & Software / Kreatif'),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Kategori industri wajib diisi' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _lokasiController,
                            decoration: _inputStyle('Lokasi Kantor Pusat', Icons.location_on_outlined, hint: 'Contoh: Jakarta Pusat, Indonesia'),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Lokasi wajib diisi' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _websiteController,
                            decoration: _inputStyle('Website Perusahaan', Icons.language, hint: 'Contoh: www.akara.co.id'),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _deskripsiController,
                            maxLines: 4,
                            decoration: _inputStyle('Deskripsi Singkat Perusahaan', Icons.description_outlined,
                                hint: 'Tulis deskripsi visi misi atau bidang kerja perusahaan Anda...'),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Deskripsi perusahaan wajib diisi' : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Info pending verifikasi
                    if (!isEdit) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline, color: Colors.orange.shade700, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Perusahaan akan diverifikasi oleh admin terlebih dahulu sebelum Anda dapat memasang lowongan pekerjaan.',
                                style: TextStyle(color: Colors.orange.shade900, fontSize: 12, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _kBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: Text(isEdit ? 'Simpan Perubahan' : 'Daftarkan Perusahaan Sekarang',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
