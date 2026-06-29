import 'package:supabase_flutter/supabase_flutter.dart';

/// Helper untuk mengirim notifikasi hanya ke pelamar.
class NotificationHelper {
  static final _sb = Supabase.instance.client;

  static Future<void> sendToPelamar({
    required String judul,
    required String isi,
    required String pelamarUserId,
    String? gambarUrl,
  }) async {
    await _sb.from('notifikasi').insert({
      'judul': judul,
      'isi': isi,
      'gambar_url': gambarUrl,
      'user_id': pelamarUserId,
    });
  }
}
