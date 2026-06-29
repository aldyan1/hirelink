import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dotted_border/dotted_border.dart';

import '../../utils/app_feedback.dart';
import 'lamaran_screen.dart';

class DaftarScreen extends StatefulWidget {
  final String lokerId;
  final String tempat;
  final String jabatan;

  const DaftarScreen({
    super.key,
    required this.lokerId,
    required this.tempat,
    required this.jabatan,
  });

  @override
  State<DaftarScreen> createState() => _DaftarScreenState();
}

class _DaftarScreenState extends State<DaftarScreen> {
  final namaController = TextEditingController();
  DateTime? tanggalLahir;
  List<PlatformFile> portofolioFiles = [];
  List<PlatformFile> resumeFiles = [];
  bool isLoading = false;

  Future<void> pickFiles(bool isPortofolio) async {
    final result = await FilePicker.platform
        .pickFiles(allowMultiple: true, withData: true);
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        if (isPortofolio) {
          portofolioFiles = result.files;
        } else {
          resumeFiles = result.files;
        }
      });
    }
  }

  Widget buildFileItem(PlatformFile file) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF1565C0).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.insert_drive_file_outlined,
              color: Color(0xFF1565C0), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              file.name,
              style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: Color(0xFF1A1A2E)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${(file.size / 1024).toStringAsFixed(0)} KB',
            style: const TextStyle(color: Colors.black45, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget buildUploadBox(
      String title, String subtitle, IconData icon, VoidCallback onTap) {
    return DottedBorder(
      borderType: BorderType.RRect,
      radius: const Radius.circular(16),
      dashPattern: const [8, 4],
      color: const Color(0xFF1565C0).withOpacity(0.5),
      strokeWidth: 1.5,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28),
          color: const Color(0xFFF5F7FF),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F0FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: const Color(0xFF1565C0), size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1565C0),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.black45),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String> uploadFileToStorage(PlatformFile file, String folder) async {
    final supabase = Supabase.instance.client;
    final fileName =
        '${folder}_${DateTime.now().millisecondsSinceEpoch}_${file.name}';
    final filePath = '$folder/$fileName';
    final bytes = file.bytes ?? await File(file.path!).readAsBytes();

    await supabase.storage.from('pelamar').uploadBinary(
        filePath, bytes,
        fileOptions: const FileOptions(upsert: true));

    return supabase.storage.from('pelamar').getPublicUrl(filePath);
  }

  Future<void> submit() async {
    if (namaController.text.isEmpty ||
        tanggalLahir == null ||
        portofolioFiles.isEmpty ||
        resumeFiles.isEmpty) {
      showAppSnack('Lengkapi Data', 'Semua field wajib diisi', type: AppFeedbackType.warning);
      return;
    }

    setState(() => isLoading = true);
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('User belum login');

      final profileRes = await supabase
          .from('profiles')
          .select('username, avatar_url, title, no_telp, email_pesan')
          .eq('id', user.id)
          .single();

      final expRes = await supabase
          .from('experience')
          .select('jabatan, tempat, wilayah, waktu')
          .eq('profile_id', user.id);
      final experiences = (expRes as List<dynamic>)
          .map((e) => {
                'jabatan': e['jabatan'],
                'tempat': e['tempat'],
                'wilayah': e['wilayah'],
                'waktu': e['waktu'],
              })
          .toList();

      final eduRes = await supabase
          .from('education')
          .select('jurusan, nama_tempat, waktu')
          .eq('profile_id', user.id);
      final educations = (eduRes as List<dynamic>)
          .map((e) => {
                'jurusan': e['jurusan'],
                'nama_tempat': e['nama_tempat'],
                'waktu': e['waktu'],
              })
          .toList();

      final portofolioUrls = <String>[];
      for (final file in portofolioFiles) {
        portofolioUrls.add(await uploadFileToStorage(file, 'portofolio'));
      }

      final resumeUrls = <String>[];
      for (final file in resumeFiles) {
        resumeUrls.add(await uploadFileToStorage(file, 'resume'));
      }

      await supabase.from('pelamar').insert({
        'user_id': user.id,
        'loker_id': widget.lokerId,
        'nama': namaController.text,
        'tanggal_lahir': tanggalLahir!.toIso8601String(),
        'portofolio': portofolioUrls,
        'resume': resumeUrls,
        'status': 'menunggu',
        'avatar_url': profileRes['avatar_url'],
        'username': profileRes['username'],
        'experience': experiences,
        'education': educations,
        'title': profileRes['title'],
        'no_telp': profileRes['no_telp'],
        'email_pesan': profileRes['email_pesan'],
      });

      Get.off(() => const LamaranScreen());
      showAppSnack('Berhasil', 'Lamaran kamu berhasil dikirim', type: AppFeedbackType.success);
    } catch (e) {
      showAppSnack('Gagal', 'Terjadi kesalahan: $e', type: AppFeedbackType.error);
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FF),
      appBar: AppBar(
        title: const Text('Lamar Pekerjaan'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A2E),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Data Diri',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 12),

            // Nama
            Container(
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
              child: TextField(
                controller: namaController,
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap',
                  labelStyle:
                      const TextStyle(color: Colors.black45, fontSize: 14),
                  prefixIcon: const Icon(Icons.person_outline,
                      color: Color(0xFF1565C0), size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: Color(0xFF1565C0), width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Tanggal Lahir
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(2000),
                  firstDate: DateTime(1950),
                  lastDate: DateTime.now(),
                  builder: (context, child) => Theme(
                    data: ThemeData.light().copyWith(
                      colorScheme: const ColorScheme.light(
                          primary: Color(0xFF1565C0)),
                    ),
                    child: child!,
                  ),
                );
                if (picked != null) setState(() => tanggalLahir = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 16),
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
                    const Icon(Icons.cake_outlined,
                        color: Color(0xFF1565C0), size: 20),
                    const SizedBox(width: 12),
                    Text(
                      tanggalLahir == null
                          ? 'Pilih Tanggal Lahir'
                          : tanggalLahir!
                              .toLocal()
                              .toString()
                              .split(' ')[0],
                      style: TextStyle(
                        color: tanggalLahir == null
                            ? Colors.black45
                            : const Color(0xFF1A1A2E),
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.calendar_today,
                        color: Colors.black26, size: 18),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            const Text('Dokumen',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 12),

            // Portofolio
            if (portofolioFiles.isEmpty)
              buildUploadBox(
                'Upload Portofolio',
                'PDF, DOCX, atau gambar',
                Icons.folder_open_outlined,
                () => pickFiles(true),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Portofolio (${portofolioFiles.length} file)',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1565C0)),
                      ),
                      TextButton(
                        onPressed: () => pickFiles(true),
                        child: const Text('Ganti',
                            style: TextStyle(
                                color: Color(0xFF1565C0), fontSize: 13)),
                      ),
                    ],
                  ),
                  ...portofolioFiles.map(buildFileItem),
                ],
              ),
            const SizedBox(height: 16),

            // Resume
            if (resumeFiles.isEmpty)
              buildUploadBox(
                'Upload Resume / CV',
                'Format PDF atau DOCX',
                Icons.description_outlined,
                () => pickFiles(false),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Resume (${resumeFiles.length} file)',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1565C0)),
                      ),
                      TextButton(
                        onPressed: () => pickFiles(false),
                        child: const Text('Ganti',
                            style: TextStyle(
                                color: Color(0xFF1565C0), fontSize: 13)),
                      ),
                    ],
                  ),
                  ...resumeFiles.map(buildFileItem),
                ],
              ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: isLoading ? null : submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1565C0),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: isLoading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5),
                  )
                : const Text(
                    'Kirim Lamaran',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
      ),
    );
  }
}
