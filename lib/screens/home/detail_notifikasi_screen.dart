import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

const _kNavy = Color(0xFF0A1628);
const _kBlue = Color(0xFF1565C0);

class DetailNotifikasiScreen extends StatelessWidget {
  const DetailNotifikasiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? notif = Get.arguments;

    if (notif == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Text(
            'Data notifikasi tidak ditemukan.',
            style: TextStyle(color: Colors.red, fontSize: 16),
          ),
        ),
      );
    }

    final createdAt = DateTime.tryParse(notif['created_at'] ?? '');
    final formattedDate = createdAt != null
        ? DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(createdAt)
        : 'Tanggal tidak valid';

    final imageUrl = notif['gambar_url'] ?? '';
    final isi = (notif['isi'] ?? '').toString();
    final isAdminOnly = notif['admin_only'] == true;
    final isGlobal = notif['user_id'] == null && !isAdminOnly;
    final typeLabel = isAdminOnly
        ? 'Log Chat'
        : isGlobal
            ? 'Broadcast'
            : 'Personal';
    final typeColor = isAdminOnly
        ? const Color(0xFF6A1B9A)
        : isGlobal
            ? _kBlue
            : const Color(0xFFFF6D00);
    final typeBg = isAdminOnly
        ? const Color(0xFFF3E5F5)
        : isGlobal
            ? const Color(0xFFE8EEFF)
            : const Color(0xFFFFF3E8);

    return Scaffold(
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
            title: const Text('Detail Notifikasi',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
        ),
      ),
      backgroundColor: const Color(0xFFF4F6FA),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipOval(
                  child: imageUrl.toString().isNotEmpty
                      ? Image.network(
                          imageUrl,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 80,
                              height: 80,
                              color: const Color(0xFFE8F0FF),
                              child: const Icon(Icons.notifications,
                                  color: _kBlue, size: 40),
                            );
                          },
                        )
                      : Container(
                          width: 80,
                          height: 80,
                          color: const Color(0xFFE8F0FF),
                          child: const Icon(Icons.notifications,
                              color: _kBlue, size: 40),
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notif['judul'] ?? '',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _kNavy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: typeBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          typeLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: typeColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.access_time, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            formattedDate,
                            style: const TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEEF1F8)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: Text(
                isi,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.55,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
