import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../utils/app_routes.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> notifikasiList = [];
  Set<String> _readNotifIds = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchNotifikasi();
  }

  Future<void> fetchNotifikasi() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      // Ambil tanggal dibuatnya akun user
      final profile = await supabase
          .from('profiles')
          .select('created_at')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null || profile['created_at'] == null) {
        throw 'Profil tidak ditemukan atau tanggal tidak valid';
      }

      final createdAt = DateTime.parse(profile['created_at']).toLocal();

      // Ambil notifikasi berdasarkan user_id ATAU yang global (user_id null)
      final response = await supabase
          .from('notifikasi')
          .select()
          .or('user_id.eq.${user.id},user_id.is.null')
          .gte('created_at', createdAt.toIso8601String())
          .order('created_at', ascending: false);

      // Ambil notifikasi yang sudah dibaca
      final readResponse = await supabase
          .from('read_notifications')
          .select('notif_id')
          .eq('user_id', user.id);

      setState(() {
        notifikasiList = List<Map<String, dynamic>>.from(response)
            .where((n) => n['admin_only'] != true)
            .toList();
        _readNotifIds = Set<String>.from(
          (readResponse as List).map((e) => e['notif_id'].toString()),
        );
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Gagal mengambil notifikasi: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  /// Tandai satu notifikasi sebagai sudah dibaca
  Future<void> _markAsRead(String notifId) async {
    if (_readNotifIds.contains(notifId)) return; // Sudah dibaca
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;
      await supabase.from('read_notifications').insert({
        'user_id': user.id,
        'notif_id': notifId,
      });
      if (mounted) {
        setState(() => _readNotifIds.add(notifId));
      }
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  /// Tandai semua notifikasi sebagai sudah dibaca
  Future<void> _markAllAsRead() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final unreadNotifs = notifikasiList
          .where((n) => !_readNotifIds.contains(n['id'].toString()))
          .toList();

      if (unreadNotifs.isEmpty) return;

      final inserts = unreadNotifs.map((n) => {
        'user_id': user.id,
        'notif_id': n['id'].toString(),
      }).toList();

      await supabase.from('read_notifications').upsert(inserts,
          onConflict: 'user_id,notif_id');

      if (mounted) {
        setState(() {
          for (final n in unreadNotifs) {
            _readNotifIds.add(n['id'].toString());
          }
        });
        Get.snackbar('Berhasil', 'Semua notifikasi ditandai sudah dibaca',
            backgroundColor: Colors.green,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 2));
      }
    } catch (e) {
      debugPrint('Error marking all as read: $e');
    }
  }

  String formatTanggal(String tanggal) {
    final dateTime = DateTime.parse(tanggal).toLocal();
    return DateFormat('dd MMM yyyy • HH:mm', 'id_ID').format(dateTime);
  }

  int get _unreadCount =>
      notifikasiList
          .where((n) => !_readNotifIds.contains(n['id'].toString()))
          .length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            automaticallyImplyLeading: true,
            elevation: 0,
            title: const Text('Notifikasi',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            actions: [
              if (!isLoading && _unreadCount > 0)
                TextButton(
                  onPressed: _markAllAsRead,
                  child: const Text('Tandai Semua',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifikasiList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F0FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.notifications_off_outlined,
                            color: _kBlue, size: 40),
                      ),
                      const SizedBox(height: 16),
                      const Text('Tidak ada notifikasi',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: _kNavy)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: fetchNotifikasi,
                  color: _kBlue,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: notifikasiList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = notifikasiList[index];
                      final notifId = item['id'].toString();
                      final isRead = _readNotifIds.contains(notifId);

                      return GestureDetector(
                        onTap: () async {
                          // Tandai sebagai dibaca
                          await _markAsRead(notifId);
                          // Navigasi ke detail
                          await Get.toNamed(AppRoutes.detailNotifikasi,
                              arguments: item);
                          fetchNotifikasi();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isRead
                                ? const Color(0xFFF9FAFB)
                                : const Color(0xFFE8F0FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isRead
                                  ? const Color(0xFFEEF1F8)
                                  : _kBlue.withOpacity(0.2),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          child: Row(
                            children: [
                              // Unread indicator dot
                              if (!isRead)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: const BoxDecoration(
                                    color: _kBlue,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              item['gambar_url'] != null
                                  ? ClipOval(
                                      child: Image.network(
                                        item['gambar_url'],
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : const CircleAvatar(
                                      radius: 25,
                                      backgroundColor: Color(0xFF1565C0),
                                      child: Icon(Icons.notifications,
                                          color: Colors.white),
                                    ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['judul'] ?? 'Tanpa Judul',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: isRead
                                            ? FontWeight.w500
                                            : FontWeight.bold,
                                        color: _kNavy,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item['isi'] ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: isRead
                                            ? const Color(0xFF9CA3AF)
                                            : const Color(0xFF4B5563),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      formatTanggal(item['created_at']),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF9CA3AF),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
