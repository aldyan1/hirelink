import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/app_feedback.dart';

class FormNotifikasiScreen extends StatefulWidget {
  const FormNotifikasiScreen({super.key});

  @override
  State<FormNotifikasiScreen> createState() => _FormNotifikasiScreenState();
}

class _FormNotifikasiScreenState extends State<FormNotifikasiScreen> {
  final supabase = Supabase.instance.client;
  final _judulCtrl = TextEditingController();
  final _isiCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  bool _isPersonalMode = false;
  String? _targetUserId;
  List<Map<String, dynamic>> _users = [];
  bool _loadingUsers = false;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _judulCtrl.dispose();
    _isiCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() => _loadingUsers = true);
    try {
      final data = await supabase
          .from('profiles')
          .select('id, username, email')
          .order('username');
      setState(() {
        _users = List<Map<String, dynamic>>.from(data);
        _loadingUsers = false;
      });
    } catch (_) {
      setState(() => _loadingUsers = false);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isPersonalMode && _targetUserId == null) {
      showAppSnack(
        'Perhatian',
        'Pilih pengguna terlebih dahulu',
        type: AppFeedbackType.warning,
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final payload = <String, dynamic>{
        'judul': _judulCtrl.text.trim(),
        'isi': _isiCtrl.text.trim(),
        'admin_only': false,
      };

      if (_isPersonalMode && _targetUserId != null) {
        payload['user_id'] = _targetUserId;
      }

      await supabase.from('notifikasi').insert(payload);

      if (!mounted) return;

      await showAppSuccessDialog(
        context,
        title: 'Berhasil',
        message: _isPersonalMode
            ? 'Notifikasi personal berhasil terkirim.'
            : 'Notifikasi broadcast berhasil terkirim ke semua pengguna.',
      );

      if (!mounted) return;
      Get.back(result: true);
    } catch (e) {
      if (mounted) {
        showAppSnack(
          'Gagal',
          'Gagal mengirim notifikasi. Pastikan koneksi stabil dan coba lagi.\n\nDetail: $e',
          type: AppFeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        title: const Text('Kirim Notifikasi'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type selector
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kirim ke',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF1A1A2E))),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _typeButton(
                          label: '📢  Semua Pengguna',
                          selected: !_isPersonalMode,
                          onTap: () => setState(() {
                            _isPersonalMode = false;
                            _targetUserId = null;
                          }),
                        ),
                        const SizedBox(width: 10),
                        _typeButton(
                          label: '👤  User Tertentu',
                          selected: _isPersonalMode,
                          onTap: () {
                            if (_users.isEmpty) {
                              showAppSnack(
                                'Perhatian',
                                'Belum ada pengguna terdaftar',
                                type: AppFeedbackType.warning,
                              );
                              return;
                            }
                            setState(() {
                              _isPersonalMode = true;
                              _targetUserId ??= _users.first['id'];
                            });
                          },
                        ),
                      ],
                    ),

                    // Dropdown user jika mode personal
                    if (_isPersonalMode && _users.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _targetUserId,
                        decoration: InputDecoration(
                          labelText: 'Pilih Pengguna',
                          filled: true,
                          fillColor: const Color(0xFFF5F8FF),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                        items: _users
                            .map((u) => DropdownMenuItem<String>(
                                  value: u['id'],
                                  child: Text(
                                    '${u['username']} (${u['email']})',
                                    style: const TextStyle(fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _targetUserId = v),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Form fields
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                    )
                  ],
                ),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _judulCtrl,
                      decoration: _inputDeco('Judul Notifikasi', Icons.title),
                      validator: (v) =>
                          v!.isEmpty ? 'Judul wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _isiCtrl,
                      maxLines: 5,
                      decoration: _inputDeco('Isi Pesan', Icons.message_outlined),
                      validator: (v) =>
                          v!.isEmpty ? 'Isi pesan wajib diisi' : null,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: !_isPersonalMode
                      ? const Color(0xFFE8EEFF)
                      : const Color(0xFFFFF3E8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      !_isPersonalMode
                          ? Icons.campaign_rounded
                          : Icons.person_rounded,
                      color: !_isPersonalMode
                          ? const Color(0xFF1565C0)
                          : const Color(0xFFFF6D00),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        !_isPersonalMode
                            ? 'Notifikasi akan dikirim ke semua pengguna terdaftar.'
                            : 'Notifikasi hanya akan dikirim ke pengguna yang dipilih.',
                        style: TextStyle(
                          fontSize: 12,
                          color: !_isPersonalMode
                              ? const Color(0xFF1565C0)
                              : const Color(0xFFFF6D00),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _simpan,
                  icon: const Icon(Icons.send_rounded),
                  label: _isSaving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text('Kirim Notifikasi',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF1565C0) : const Color(0xFFF5F8FF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? const Color(0xFF1565C0)
                  : const Color(0xFFE4E9F2),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Colors.black54,
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.black45, fontSize: 14),
      prefixIcon: Icon(icon, color: const Color(0xFF1565C0), size: 20),
      filled: true,
      fillColor: const Color(0xFFF5F8FF),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF1565C0), width: 1.5),
      ),
    );
  }
}

