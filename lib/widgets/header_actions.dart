import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/app_routes.dart';

const _kBlueL = Color(0xFF1E88E5);

/// Reusable header actions widget yang berisi icon notifikasi (dengan badge
/// jumlah belum dibaca) dan avatar profile user. Dipakai di semua 5 menu utama.
class HeaderActions extends StatefulWidget {
  const HeaderActions({super.key});

  @override
  State<HeaderActions> createState() => HeaderActionsState();
}

class HeaderActionsState extends State<HeaderActions> {
  final _sb = Supabase.instance.client;
  int _unreadCount = 0;
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([_fetchUnreadCount(), _fetchAvatar()]);
  }

  Future<void> _fetchUnreadCount() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;

      // Ambil tanggal dibuatnya akun user
      final profile = await _sb
          .from('profiles')
          .select('created_at')
          .eq('id', user.id)
          .maybeSingle();

      if (profile == null || profile['created_at'] == null) return;

      final createdAt = DateTime.parse(profile['created_at']).toLocal();

      // Ambil semua notifikasi untuk user ini
      final allNotifs = await _sb
          .from('notifikasi')
          .select('id, admin_only')
          .or('user_id.eq.${user.id},user_id.is.null')
          .gte('created_at', createdAt.toIso8601String());

      // Ambil notifikasi yang sudah dibaca
      final readNotifs = await _sb
          .from('read_notifications')
          .select('notif_id')
          .eq('user_id', user.id);

      final readIds = Set<String>.from(
        (readNotifs as List).map((e) => e['notif_id'].toString()),
      );

      final unread = (allNotifs as List)
          .where((n) => n['admin_only'] != true)
          .where((n) => !readIds.contains(n['id'].toString()))
          .length;

      if (mounted) {
        setState(() => _unreadCount = unread < 0 ? 0 : unread);
      }
    } catch (e) {
      debugPrint('Error fetching unread count: $e');
    }
  }

  Future<void> _fetchAvatar() async {
    try {
      final user = _sb.auth.currentUser;
      if (user == null) return;
      final d = await _sb
          .from('profiles')
          .select('avatar_url')
          .eq('id', user.id)
          .maybeSingle();
      if (mounted && d != null) {
        setState(() => _avatarUrl = d['avatar_url']);
      }
    } catch (_) {}
  }

  /// Panggil method ini dari luar untuk refresh badge count
  void refresh() {
    _fetchUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Notifikasi icon + badge
        GestureDetector(
          onTap: () async {
            await Get.toNamed(AppRoutes.notifikasi);
            // Refresh badge setelah kembali dari halaman notifikasi
            _fetchUnreadCount();
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_outlined,
                  color: Colors.white, size: 24),
              if (_unreadCount > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: _kBlueL,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      _unreadCount > 99 ? '99+' : '$_unreadCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        // Avatar profile
        GestureDetector(
          onTap: () => Get.toNamed(AppRoutes.profile),
          child: CircleAvatar(
            radius: 17,
            backgroundImage:
                _avatarUrl != null ? NetworkImage(_avatarUrl!) : null,
            backgroundColor: const Color(0xFF1E3A5F),
            child: _avatarUrl == null
                ? const Icon(Icons.person, color: Colors.white60, size: 18)
                : null,
          ),
        ),
      ],
    );
  }
}
