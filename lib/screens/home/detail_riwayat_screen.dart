import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class DetailRiwayatScreen extends StatefulWidget {
  const DetailRiwayatScreen({super.key});

  @override
  State<DetailRiwayatScreen> createState() => _DetailRiwayatScreenState();
}

class _DetailRiwayatScreenState extends State<DetailRiwayatScreen> {
  Map<String, dynamic>? pelamar;
  String tempat = '';
  String jabatan = '';
  String status = '';
  bool isLoading = true;
  bool initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!initialized) {
      pelamar = Get.arguments as Map<String, dynamic>?;
      status = pelamar?['status']?.toString().toLowerCase().trim() ?? 'menunggu';
      fetchLokerInfo();
      initialized = true;
    }
  }

  Future<void> fetchLokerInfo() async {
    if (pelamar == null) return;
    final response = await Supabase.instance.client
        .from('loker')
        .select('tempat, jabatan')
        .eq('id', pelamar!['loker_id'])
        .maybeSingle();

    if (response != null) {
      setState(() {
        tempat = response['tempat'] ?? '';
        jabatan = response['jabatan'] ?? '';
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
    }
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
      case 'withdrawn':
        return const Color(0xFF6B7280);
      default:
        return _kBlue;
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'diterima':
      case 'accepted':
        return 'Diterima';
      case 'ditolak':
      case 'rejected':
        return 'Ditolak';
      case 'reviewed':
        return 'Reviewed';
      case 'withdrawn':
        return 'Ditarik';
      default:
        return 'Pending';
    }
  }

  Widget buildFileCard(String url) {
    final fileName = Uri.parse(url).pathSegments.last;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEF1F8)),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F0FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.insert_drive_file_outlined, color: _kBlue),
        ),
        title: Text(fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, color: _kNavy)),
        trailing: const Icon(Icons.open_in_new, color: Color(0xFF9CA3AF), size: 18),
        onTap: () async {
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
      ),
    );
  }

  Widget buildFileSection(String title, List<dynamic>? files) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kNavy)),
        const SizedBox(height: 8),
        if (files == null || files.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFEEF1F8)),
            ),
            child: const Text('Tidak ada file.',
                style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
          )
        else
          ...files.map((f) => buildFileCard(f.toString())),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget buildTextRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF6B7280)))),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: _kNavy, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (pelamar == null) {
      return const Scaffold(
        body: Center(child: Text("Data tidak ditemukan.")),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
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
            title: const Text('Detail Lamaran Saya',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: _kBlue))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F0FF),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.assignment_turned_in_outlined, color: _kBlue, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(jabatan.isEmpty ? '-' : jabatan,
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kNavy)),
                                  const SizedBox(height: 3),
                                  Text(tempat.isEmpty ? '-' : tempat,
                                      style: const TextStyle(color: Color(0xFF6B7280), fontSize: 13)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        buildTextRow('Nama', pelamar!['nama'] ?? '-'),
                        buildTextRow('Tanggal Lahir', pelamar!['tanggal_lahir']?.toString().split('T').first ?? '-'),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: _statusColor(status).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text('Status: ${_statusLabel(status)}',
                              style: TextStyle(color: _statusColor(status), fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  buildFileSection("Portofolio", pelamar!['portofolio']),
                  buildFileSection("Resume", pelamar!['resume']),
                ],
              ),
            ),
    );
  }
}
