import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

import '../../utils/app_feedback.dart';
import '../../utils/app_routes.dart';
import 'admin_sidebar.dart';

class ListNotifikasiScreen extends StatefulWidget {
  const ListNotifikasiScreen({super.key});

  @override
  State<ListNotifikasiScreen> createState() => _ListNotifikasiScreenState();
}

class _ListNotifikasiScreenState extends State<ListNotifikasiScreen> {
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
          .from('notifikasi')
          .select()
          .order('created_at', ascending: false);
      setState(() {
        _list = List<Map<String, dynamic>>.from(data)
            .where((n) => n['admin_only'] != true)
            .toList();
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _bukaDetail(Map<String, dynamic> notif) {
    Get.toNamed(AppRoutes.detailNotifikasi, arguments: notif);
  }

  Future<void> _hapus(String id) async {
    final confirm = await showAppConfirmDialog(
      context,
      title: 'Hapus Notifikasi',
      message: 'Yakin ingin menghapus notifikasi ini?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;

    try {
      await supabase.from('notifikasi').delete().eq('id', id);
      showAppSnack('Berhasil', 'Notifikasi dihapus',
          type: AppFeedbackType.success);
      _fetch();
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus: $e',
          type: AppFeedbackType.error);
    }
  }

  String _formatDate(String? iso) {
    if (iso == null) return '';
    try {
      return DateFormat('dd MMM yyyy • HH:mm').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      drawer: const AdminSidebar(),
      appBar: AppBar(
        title: const Text('Notifikasi'),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _fetch),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Get.toNamed(AppRoutes.formNotifikasi);
          _fetch();
        },
        backgroundColor: const Color(0xFF1565C0),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Kirim Notifikasi', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1565C0)))
          : _list.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_off_outlined, size: 64, color: Colors.black26),
                      SizedBox(height: 12),
                      Text('Belum ada notifikasi', style: TextStyle(color: Colors.black45)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetch,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _list.length,
                    itemBuilder: (_, i) => _buildCard(_list[i]),
                  ),
                ),
    );
  }

  Widget _buildCard(Map<String, dynamic> notif) {
    final isAdminOnly = notif['admin_only'] == true;
    final isGlobal = notif['user_id'] == null && !isAdminOnly;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _bukaDetail(notif),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isAdminOnly
                      ? const Color(0xFFF3E5F5)
                      : isGlobal
                          ? const Color(0xFFE8EEFF)
                          : const Color(0xFFFFF3E8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isAdminOnly
                      ? Icons.admin_panel_settings_outlined
                      : isGlobal
                          ? Icons.campaign_rounded
                          : Icons.person_rounded,
                  color: isAdminOnly
                      ? const Color(0xFF6A1B9A)
                      : isGlobal
                          ? const Color(0xFF1565C0)
                          : const Color(0xFFFF6D00),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif['judul'] ?? '-',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF1A1A2E)),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: isAdminOnly
                                ? const Color(0xFFF3E5F5)
                                : isGlobal
                                    ? const Color(0xFFE8EEFF)
                                    : const Color(0xFFFFF3E8),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isAdminOnly
                                ? 'Log Chat'
                                : isGlobal
                                    ? 'Broadcast'
                                    : 'Personal',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isAdminOnly
                                  ? const Color(0xFF6A1B9A)
                                  : isGlobal
                                      ? const Color(0xFF1565C0)
                                      : const Color(0xFFFF6D00),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif['isi'] ?? '',
                      style:
                          const TextStyle(color: Colors.black54, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDate(notif['created_at']),
                      style:
                          const TextStyle(color: Colors.black38, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _hapus(notif['id']),
                icon: const Icon(Icons.delete_outline,
                    color: Colors.redAccent, size: 20),
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// (end of file)
