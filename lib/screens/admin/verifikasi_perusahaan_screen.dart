import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/app_feedback.dart';
import 'admin_sidebar.dart';

class VerifikasiPerusahaanScreen extends StatefulWidget {
  const VerifikasiPerusahaanScreen({super.key});

  @override
  State<VerifikasiPerusahaanScreen> createState() =>
      _VerifikasiPerusahaanScreenState();
}

class _VerifikasiPerusahaanScreenState
    extends State<VerifikasiPerusahaanScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final data = await supabase
          .from('perusahaan')
          .select('*, profiles:user_id(username, email)')
          .order('created_at', ascending: false);
      setState(() {
        _list = List<Map<String, dynamic>>.from(data);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String id, String status) async {
    await supabase
        .from('perusahaan')
        .update({'status': status}).eq('id', id);
    showAppSnack(
      'Berhasil',
      'Status perusahaan diubah ke $status',
      type: status == 'approved'
          ? AppFeedbackType.success
          : AppFeedbackType.warning,
    );
    _fetch();
  }

  Color _statusColor(String? s) {
    switch (s) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  String _statusLabel(String? s) {
    switch (s) {
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      drawer: const AdminSidebar(),
      appBar: AppBar(
        title: const Text('Verifikasi Perusahaan'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? const Center(child: Text('Tidak ada perusahaan.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _list.length,
                  itemBuilder: (_, i) {
                    final item = _list[i];
                    final status = item['status'] ?? 'pending';
                    final profile = item['profiles'] ?? {};

                    return Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: item['logo_url'] != null
                                      ? Image.network(item['logo_url'],
                                          width: 44,
                                          height: 44,
                                          fit: BoxFit.cover)
                                      : Container(
                                          width: 44,
                                          height: 44,
                                          color: Colors.blue.shade100,
                                          child: const Icon(Icons.business,
                                              color: Colors.blue),
                                        ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['nama'] ?? '-',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15),
                                      ),
                                      Text(item['industri'] ?? '-',
                                          style: const TextStyle(
                                              color: Colors.black54,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color:
                                        _statusColor(status).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _statusLabel(status),
                                    style: TextStyle(
                                        color: _statusColor(status),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Owner: ${profile['username'] ?? '-'} (${profile['email'] ?? '-'})',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black45),
                            ),
                            if (item['lokasi'] != null)
                              Text('Lokasi: ${item['lokasi']}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black45)),
                            if (item['website'] != null &&
                                item['website'].toString().isNotEmpty)
                              Text('Website: ${item['website']}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.blue)),
                            const SizedBox(height: 12),
                            if (status == 'pending')
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _updateStatus(
                                          item['id'], 'approved'),
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          )),
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _updateStatus(
                                          item['id'], 'rejected'),
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          )),
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                ],
                              )
                            else
                              Row(
                                children: [
                                  if (status == 'approved')
                                    TextButton(
                                      onPressed: () => _updateStatus(
                                          item['id'], 'rejected'),
                                      child: const Text('Cabut Verifikasi',
                                          style:
                                              TextStyle(color: Colors.red)),
                                    )
                                  else
                                    TextButton(
                                      onPressed: () => _updateStatus(
                                          item['id'], 'approved'),
                                      child: const Text('Approve Ulang',
                                          style:
                                              TextStyle(color: Colors.green)),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
