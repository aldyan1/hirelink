import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../main.dart';
import '../../models/profile_model.dart';
import '../../services/supabase_service.dart';

class ProfileBottomSheet extends StatefulWidget {
  final VoidCallback onProfileUpdated;

  const ProfileBottomSheet({super.key, required this.onProfileUpdated});

  @override
  State<ProfileBottomSheet> createState() => _ProfileBottomSheetState();
}

class _ProfileBottomSheetState extends State<ProfileBottomSheet> {
  final SupabaseService _supabaseService = SupabaseService();
  Profile? _profile;
  bool _isLoading = true;

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _noTelpController = TextEditingController();
  final TextEditingController _emailPesanController = TextEditingController();
  final TextEditingController _lokasiController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();
  final TextEditingController _birthdateController = TextEditingController();

  XFile? _selectedImage;
  Uint8List? _webImageBytes;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabaseService.getProfile();
      if (mounted && data != null) {
        _profile = Profile.fromJson(data);
        _usernameController.text = _profile?.username ?? '';
        _titleController.text = _profile?.title ?? '';
        _noTelpController.text = _profile?.noTelp ?? '';
        _emailPesanController.text = _profile?.emailPesan ?? '';
        _lokasiController.text = _profile?.lokasi ?? '';
        _deskripsiController.text = _profile?.deskripsi ?? '';
        _birthdateController.text = _profile?.birthdate ?? '';
      }
    } catch (e) {
      Get.snackbar('Error', 'Gagal memuat profil: $e',
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final imageFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 300,
      maxHeight: 300,
    );

    if (imageFile != null) {
      setState(() => _selectedImage = imageFile);
      if (kIsWeb) {
        final bytes = await imageFile.readAsBytes();
        setState(() => _webImageBytes = bytes);
      }
    }
  }

  Future<void> _updateProfile() async {
    if (_usernameController.text.isEmpty) {
      Get.snackbar('Error', 'Username tidak boleh kosong',
          backgroundColor: Colors.red, colorText: Colors.white);
      return;
    }

    setState(() => _isLoading = true);
    String? avatarUrl;

    try {
      if (_selectedImage != null) {
        final fileName =
            '${supabase.auth.currentUser!.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';

        avatarUrl = kIsWeb && _webImageBytes != null
            ? await _supabaseService.uploadImageBytes(
                _webImageBytes!, fileName, 'avatars')
            : await _supabaseService.uploadImage(
                File(_selectedImage!.path), fileName, 'avatars');
      }

      await _supabaseService.updateProfile(
        username: _usernameController.text,
        avatarUrl: avatarUrl ?? _profile?.avatarUrl,
        title: _titleController.text,
        noTelp: _noTelpController.text,
        emailPesan: _emailPesanController.text,
        lokasi: _lokasiController.text,
        deskripsi: _deskripsiController.text,
        birthdate: _birthdateController.text,
      );

      if (mounted) {
        Navigator.pop(context);
        widget.onProfileUpdated();
      }
    } catch (e) {
      Get.snackbar('Error', 'Gagal memperbarui profil: $e',
          backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _titleController.dispose();
    _noTelpController.dispose();
    _emailPesanController.dispose();
    _lokasiController.dispose();
    _deskripsiController.dispose();
    _birthdateController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthdate() async {
    DateTime initialDate = DateTime(2000);
    if (_birthdateController.text.isNotEmpty) {
      initialDate = DateTime.tryParse(_birthdateController.text) ?? initialDate;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      _birthdateController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? avatarPreview;

    if (_selectedImage != null) {
      avatarPreview = kIsWeb && _webImageBytes != null
          ? MemoryImage(_webImageBytes!)
          : FileImage(File(_selectedImage!.path));
    } else if (_profile?.avatarUrl != null) {
      avatarPreview = NetworkImage(_profile!.avatarUrl!);
    }

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.blue))
          : SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Edit Profil',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.black54),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: GestureDetector(
                        onTap: _pickAvatar,
                        child: CircleAvatar(
                          radius: 44,
                          backgroundImage: avatarPreview,
                          backgroundColor: const Color(0xFFE8F0FF),
                          child: avatarPreview == null
                              ? const Icon(Icons.person,
                                  size: 44, color: Color(0xFF1565C0))
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: _pickAvatar,
                        icon: const Icon(Icons.camera_alt_outlined,
                            color: Color(0xFF1565C0)),
                        label: const Text(
                          'Ganti Foto Profil',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1565C0),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildInput(_usernameController, 'Username / Nama Lengkap'),
                    const SizedBox(height: 14),
                    _buildInput(_titleController, 'Title (Contoh: Flutter Developer)'),
                    const SizedBox(height: 14),
                    _buildDateInput(_birthdateController, 'Tanggal Lahir'),
                    const SizedBox(height: 14),
                    _buildInput(_lokasiController, 'Lokasi (Contoh: Surakarta, Jawa Tengah)'),
                    const SizedBox(height: 14),
                    _buildInput(_deskripsiController, 'Tentang Saya (Deskripsi Diri)', maxLines: 3),
                    const SizedBox(height: 14),
                    _buildInput(_noTelpController, 'No. Telepon'),
                    const SizedBox(height: 14),
                    _buildInput(_emailPesanController, 'Email Pesan'),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _updateProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInput(TextEditingController controller, String label, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(color: Colors.black87, fontSize: 13),
          decoration: InputDecoration(
            hintText: label,
            hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF1565C0), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateInput(TextEditingController controller, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        TextField(
          controller: controller,
          readOnly: true,
          onTap: _pickBirthdate,
          style: const TextStyle(color: Colors.black87, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Pilih tanggal lahir',
            hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
            suffixIcon: const Icon(Icons.calendar_today_outlined, color: Color(0xFF1565C0), size: 20),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF1565C0), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
      ),
    );
  }
}
