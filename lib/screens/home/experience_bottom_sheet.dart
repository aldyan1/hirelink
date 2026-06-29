import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/experience_model.dart';

class ExperienceBottomSheet extends StatefulWidget {
  final Experience? experience; // Jika tidak null, berarti mode Edit
  final VoidCallback onSaved;

  const ExperienceBottomSheet({super.key, this.experience, required this.onSaved});

  @override
  State<ExperienceBottomSheet> createState() => _ExperienceBottomSheetState();
}

class _ExperienceBottomSheetState extends State<ExperienceBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _sb = Supabase.instance.client;

  late TextEditingController jabatanController;
  late TextEditingController tempatController;
  late TextEditingController wilayahController;
  late TextEditingController deskripsiController;

  bool isCurrent = false;
  DateTime? startDate;
  DateTime? endDate;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    final exp = widget.experience;
    jabatanController = TextEditingController(text: exp?.jabatan ?? '');
    tempatController = TextEditingController(text: exp?.tempat ?? '');
    wilayahController = TextEditingController(text: exp?.wilayah ?? '');
    deskripsiController = TextEditingController(text: exp?.deskripsi ?? '');
    isCurrent = exp?.isCurrent ?? false;

    if (exp?.tanggalMulai != null) {
      try {
        startDate = DateFormat('dd/MM/yyyy').parse(exp!.tanggalMulai!);
      } catch (_) {}
    }
    if (exp?.tanggalSelesai != null && !isCurrent) {
      try {
        endDate = DateFormat('dd/MM/yyyy').parse(exp!.tanggalSelesai!);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    jabatanController.dispose();
    tempatController.dispose();
    wilayahController.dispose();
    deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? startDate : endDate) ?? DateTime.now(),
      firstDate: DateTime(1970),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1565C0),
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = picked;
        } else {
          endDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal Mulai wajib dipilih')),
      );
      return;
    }
    if (!isCurrent && endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal Selesai wajib dipilih')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = _sb.auth.currentUser;
      if (user == null) throw 'User tidak teridentifikasi';

      final startStr = DateFormat('dd/MM/yyyy').format(startDate!);
      final endStr = isCurrent ? 'Sekarang' : (endDate != null ? DateFormat('dd/MM/yyyy').format(endDate!) : '');
      
      // Formatter waktu: "Jan 2023 - Sekarang"
      final startFmt = DateFormat('MMM yyyy').format(startDate!);
      final endFmt = isCurrent ? 'Sekarang' : (endDate != null ? DateFormat('MMM yyyy').format(endDate!) : '');
      final waktuRange = '$startFmt - $endFmt';

      final payload = {
        'profile_id': user.id,
        'jabatan': jabatanController.text,
        'tempat': tempatController.text,
        'wilayah': wilayahController.text,
        'waktu': waktuRange,
        'deskripsi': deskripsiController.text,
        'is_current': isCurrent,
        'tanggal_mulai': startStr,
        'tanggal_selesai': isCurrent ? null : endStr,
      };

      if (widget.experience == null) {
        // TAMBAH BARU
        await _sb.from('experience').insert(payload);
      } else {
        // EDIT
        await _sb.from('experience').update(payload).eq('id', widget.experience!.id);
      }

      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showClearJabatan = jabatanController.text.isNotEmpty;
    final showClearTempat = tempatController.text.isNotEmpty;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.78),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Text(
                      widget.experience == null ? 'Tambah Pengalaman Kerja' : 'Edit Pengalaman Kerja',
                      style: const TextStyle(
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
                const SizedBox(height: 12),

                // Posisi / Jabatan
                const Text(
                  'Posisi / Jabatan *',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: jabatanController,
                  style: const TextStyle(color: Colors.black87),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Flutter Developer',
                    hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                    suffixIcon: showClearJabatan
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 16, color: Colors.black38),
                            onPressed: () => setState(() => jabatanController.clear()),
                          )
                        : null,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Posisi wajib diisi' : null,
                ),
                const SizedBox(height: 10),

                // Nama Perusahaan
                const Text(
                  'Nama Perusahaan *',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: tempatController,
                  style: const TextStyle(color: Colors.black87),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Contoh: PT Maju Teknologi',
                    hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                    suffixIcon: showClearTempat
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 16, color: Colors.black38),
                            onPressed: () => setState(() => tempatController.clear()),
                          )
                        : null,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Nama perusahaan wajib diisi' : null,
                ),
                const SizedBox(height: 10),

                // Lokasi
                const Text(
                  'Lokasi',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: wilayahController,
                  style: const TextStyle(color: Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'Contoh: Surakarta, Jawa Tengah',
                    hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    prefixIcon: const Icon(Icons.location_on_outlined, color: Colors.black45, size: 20),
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
                const SizedBox(height: 8),

                // Checkbox
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: isCurrent,
                        activeColor: const Color(0xFF1565C0),
                        onChanged: (val) {
                          setState(() {
                            isCurrent = val ?? false;
                            if (isCurrent) {
                              endDate = null;
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Saya masih bekerja di sini',
                      style: TextStyle(color: Colors.black87, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Tanggal Mulai & Tanggal Selesai
                Row(
                  children: [
                    // Tanggal Mulai
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tanggal Mulai *',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                          ),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => _selectDate(context, true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFE5E7EB)),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      startDate == null
                                          ? 'Pilih tanggal'
                                          : DateFormat('dd/MM/yyyy').format(startDate!),
                                      style: TextStyle(
                                        color: startDate == null ? Colors.black38 : Colors.black87,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.calendar_today_outlined, size: 16, color: Colors.black45),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Tanggal Selesai
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tanggal Selesai *',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                          ),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: isCurrent ? null : () => _selectDate(context, false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                color: isCurrent ? const Color(0xFFF3F4F6) : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFE5E7EB)),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      isCurrent
                                          ? 'Pilih tanggal'
                                          : (endDate == null
                                              ? 'Pilih tanggal'
                                              : DateFormat('dd/MM/yyyy').format(endDate!)),
                                      style: TextStyle(
                                        color: isCurrent || endDate == null
                                            ? Colors.black38
                                            : Colors.black87,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: isCurrent ? Colors.black26 : Colors.black45,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Deskripsi Pekerjaan
                const Text(
                  'Deskripsi Pekerjaan',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: deskripsiController,
                  maxLines: 3,
                  maxLength: 500,
                  style: const TextStyle(color: Colors.black87),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Ceritakan tanggung jawab dan pencapaian Anda...',
                    hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(12),
                    counterText: '', // Sembunyikan counter bawaan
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
                const SizedBox(height: 4),
                // Custom character counter (e.g. 138/500)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${deskripsiController.text.length}/500',
                    style: const TextStyle(color: Colors.black45, fontSize: 11),
                  ),
                ),
                const SizedBox(height: 14),

                // Buttons
                Row(
                  children: [
                    // Batal
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF1565C0)),
                            foregroundColor: const Color(0xFF1565C0),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Batal', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Simpan
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1565C0),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            elevation: 0,
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
