import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../utils/app_feedback.dart';
import '../../utils/notification_helper.dart';
import 'pesan_screen.dart';
import 'profile_lamar_screen.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class DetailPelamarScreen extends StatefulWidget {
  final Map<String, dynamic> pelamar;
  const DetailPelamarScreen({super.key, required this.pelamar});

  @override
  State<DetailPelamarScreen> createState() => _DetailPelamarScreenState();
}

class _DetailPelamarScreenState extends State<DetailPelamarScreen> {
  String tempat = '';
  String jabatan = '';
  String status = '';
  Map<String, dynamic>? _perusahaan;
  String? _perusahaanUserId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    status = (widget.pelamar['status'] ?? 'menunggu').toString().toLowerCase().trim();
    _fetchLokerInfo();
  }

  Future<void> _fetchLokerInfo() async {
    final res = await Supabase.instance.client
        .from('loker')
        .select('tempat, jabatan, user_id')
        .eq('id', widget.pelamar['loker_id'])
        .maybeSingle();

    Map<String, dynamic>? perusahaan;
    final perusahaanUserId = res?['user_id'];
    if (perusahaanUserId != null) {
      perusahaan = await Supabase.instance.client
          .from('perusahaan')
          .select('nama, industri, lokasi, logo_url')
          .eq('user_id', perusahaanUserId)
          .maybeSingle();
    }

    if (!mounted) return;
    setState(() {
      tempat = res?['tempat'] ?? '';
      jabatan = res?['jabatan'] ?? '';
      _perusahaan = perusahaan;
      _perusahaanUserId = perusahaanUserId?.toString();
      _loading = false;
    });
  }

  Future<void> _updateStatus(String newStatus) async {
    String? customMessage;
    if (newStatus == 'diterima' || newStatus == 'ditolak') {
      customMessage = await _promptDecisionMessage(newStatus);
      if (customMessage == null) return;
    }

    setState(() => _loading = true);
    try {
      await Supabase.instance.client
          .from('pelamar')
          .update({'status': newStatus})
          .eq('id', widget.pelamar['id']);

      if (newStatus == 'diterima' || newStatus == 'ditolak') {
        await _sendDecisionNotification(newStatus, customMessage ?? '');
      }

      if (mounted) {
        setState(() {
          status = newStatus;
          _loading = false;
        });
        showAppSnack('Berhasil', 'Status lamaran diperbarui', type: AppFeedbackType.success);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showAppSnack('Gagal', 'Gagal mengubah status: $e', type: AppFeedbackType.error);
      }
    }
  }

  Future<String?> _promptDecisionMessage(String statusValue) async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          statusValue == 'diterima' ? 'Tulis Pesan Diterima' : 'Tulis Pesan Ditolak',
          style: const TextStyle(fontWeight: FontWeight.bold, color: _kNavy),
        ),
        content: TextField(
          controller: controller,
          maxLines: 5,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Tulis pesan untuk pelamar...',
            alignLabelWithHint: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, null),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) {
                showAppSnack('Perhatian', 'Pesan tidak boleh kosong', type: AppFeedbackType.warning);
                return;
              }
              Navigator.pop(dialogContext, text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _kBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _sendDecisionNotification(String newStatus, String customMessage) async {
    final userIdPelamar = widget.pelamar['user_id'];
    if (userIdPelamar == null) return;

    final companyName = (_perusahaan?['nama'] ?? tempat).toString();
    final industry = (_perusahaan?['industri'] ?? '-').toString();
    final address = (_perusahaan?['lokasi'] ?? '-').toString();
    final companyProfile = _perusahaanUserId == null
        ? null
        : await Supabase.instance.client
            .from('profiles')
            .select('email, email_pesan')
            .eq('id', _perusahaanUserId!)
            .maybeSingle();
    final email = (companyProfile?['email_pesan'] ??
            companyProfile?['email'] ??
            Supabase.instance.client.auth.currentUser?.email ??
            '-')
        .toString();

    final judul = 'Lamaran Anda ${newStatus == 'diterima' ? 'Diterima' : 'Ditolak'}';
    final isi = 'Perusahaan: $companyName\n'
        'Kategori Industri: $industry\n'
        'Alamat: $address\n'
        'Email: $email\n\n'
        'Pesan: $customMessage\n\n'
        'Status lamaran: ${newStatus == 'diterima' ? 'diterima' : 'ditolak'}.';

    await NotificationHelper.sendToPelamar(
      judul: judul,
      isi: isi,
      pelamarUserId: userIdPelamar.toString(),
      gambarUrl: _perusahaan?['logo_url']?.toString(),
    );
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'diterima':
      case 'accepted':
        return Colors.green;
      case 'ditolak':
      case 'rejected':
        return Colors.red;
      case 'reviewed':
        return Colors.orange;
      default:
        return _kBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pelamar;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF061F5C), Color(0xFF0A3D91), Color(0xFF1260B5)],
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text('Detail Pelamar',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            elevation: 0,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _kBlue))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundImage: p['avatar_url'] != null ? NetworkImage(p['avatar_url']) : null,
                              backgroundColor: const Color(0xFFE8F0FF),
                              child: p['avatar_url'] == null
                                  ? Text((p['nama'] ?? 'P').substring(0, 1).toUpperCase(),
                                      style: const TextStyle(color: _kBlue, fontWeight: FontWeight.bold, fontSize: 20))
                                  : null,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p['nama'] ?? '-',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: _kNavy)),
                                  const SizedBox(height: 3),
                                  if ((p['title'] ?? '').isNotEmpty)
                                    Text(p['title'], style: const TextStyle(color: _kBlue, fontSize: 13)),
                                  Text('$jabatan - $tempat',
                                      style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _statusColor(status).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(status.toUpperCase(),
                                  style: TextStyle(color: _statusColor(status), fontSize: 11, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _infoRow(Icons.cake_outlined, 'Tgl Lahir',
                            p['tanggal_lahir']?.toString().split('T').first ?? '-'),
                        if ((p['no_telp'] ?? '').isNotEmpty)
                          _infoRow(Icons.phone_outlined, 'Telepon', p['no_telp']),
                        if ((p['email_pesan'] ?? '').isNotEmpty)
                          _infoRow(Icons.email_outlined, 'Email', p['email_pesan']),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _sectionTitle('Dokumen'),
                  const SizedBox(height: 10),
                  _fileSection('Portofolio', p['portofolio']),
                  _fileSection('Resume / CV', p['resume']),
                  const SizedBox(height: 16),
                  _sectionTitle('Ubah Status Lamaran'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                    child: Column(
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _statusBtn('reviewed', 'Reviewed', Colors.orange),
                            _statusBtn('diterima', 'Diterima', Colors.green),
                            _statusBtn('ditolak', 'Ditolak', Colors.red),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PesanScreen(
                            lokerId: p['loker_id'].toString(),
                            pelamar: p,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text('Kirim Pesan / Chat',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _kBlue,
                        side: const BorderSide(color: _kBlue),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => ProfileLamarScreen(pelamar: p))),
                      icon: const Icon(Icons.person_outlined),
                      label: const Text('Lihat Profil Pelamar',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Icon(icon, size: 14, color: const Color(0xFF9CA3AF)),
        const SizedBox(width: 6),
        Text('$label: ', style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
        Expanded(child: Text(value, style: const TextStyle(color: _kNavy, fontSize: 12, fontWeight: FontWeight.w500))),
      ]),
    );
  }

  Widget _sectionTitle(String t) =>
      Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _kNavy));

  Widget _fileSection(String title, List<dynamic>? files) {
    if (files == null || files.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        ...files.map((f) => _fileCard(f.toString())),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _fileCard(String url) {
    final name = Uri.parse(url).pathSegments.last;
    return GestureDetector(
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFEEF1F8)),
        ),
        child: Row(children: [
          const Icon(Icons.insert_drive_file_outlined, color: _kBlue, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(name, style: const TextStyle(fontSize: 13, color: _kNavy), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const Icon(Icons.open_in_new, color: Color(0xFF9CA3AF), size: 16),
        ]),
      ),
    );
  }

  Widget _statusBtn(String value, String label, Color color) {
    final active = status == value;
    return GestureDetector(
      onTap: active ? null : () => _updateStatus(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? color : color.withOpacity(0.3)),
        ),
        child: Text(label,
            style: TextStyle(
              color: active ? Colors.white : color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            )),
      ),
    );
  }
}
