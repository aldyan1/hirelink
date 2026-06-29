import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final SupabaseClient supabase = Supabase.instance.client;

  // ------------------------ Upload Gambar ------------------------

  Future<String> uploadImage(
    File file,
    String fileName,
    String bucketName,
  ) async {
    final bytes = await file.readAsBytes();
    await supabase.storage.from(bucketName).uploadBinary(
      fileName,
      bytes,
      fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
    );
    return supabase.storage.from(bucketName).getPublicUrl(fileName);
  }

  Future<String> uploadImageBytes(
    Uint8List bytes,
    String fileName,
    String bucketName,
  ) async {
    await supabase.storage.from(bucketName).uploadBinary(
      fileName,
      bytes,
      fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
    );
    return supabase.storage.from(bucketName).getPublicUrl(fileName);
  }

  // ------------------------ Profiles ------------------------

  Future<Map<String, dynamic>?> getProfile() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;

    return await supabase.from('profiles').select().eq('id', userId).single();
  }

  Future<void> updateProfile({
    required String username,
    String? avatarUrl,
    String? title,
    String? noTelp,
    String? emailPesan,
    String? lokasi,
    String? deskripsi,
    String? birthdate,
  }) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    await supabase.from('profiles').update({
      'username': username,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (title != null) 'title': title,
      if (noTelp != null) 'no_telp': noTelp,
      if (emailPesan != null) 'email_pesan': emailPesan,
      if (lokasi != null) 'lokasi': lokasi,
      if (deskripsi != null) 'deskripsi': deskripsi,
      if (birthdate != null) 'birthdate': birthdate,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', userId);
  }

  // ------------------------ Generic CRUD ------------------------

  Future<List<Map<String, dynamic>>> getAll(String table) async {
    final data = await supabase
        .from(table)
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> insertRow(String table, Map<String, dynamic> data) async {
    await supabase.from(table).insert(data);
  }

  Future<void> updateRow(
      String table, Map<String, dynamic> data, String id) async {
    await supabase.from(table).update(data).eq('id', id);
  }

  Future<void> deleteRow(String table, String idField, String id) async {
    await supabase.from(table).delete().eq(idField, id);
  }

  Future<void> insert(String table, Map<String, dynamic> data) async {
    await supabase.from(table).insert(data);
  }

  Future<void> delete(String table, String id) async {
    await supabase.from(table).delete().match({'id': id});
  }

  // ------------------------ Skills / Languages / Certificates ------------------------

  Future<List<Map<String, dynamic>>> getSkills(String profileId) async {
    final data = await supabase
        .from('skills')
        .select()
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<List<Map<String, dynamic>>> getLanguages(String profileId) async {
    final data = await supabase
        .from('languages')
        .select()
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<List<Map<String, dynamic>>> getCertificates(String profileId) async {
    final data = await supabase
        .from('certificates')
        .select()
        .eq('profile_id', profileId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(data);
  }

  Future<void> addSkill(String profileId, String nama) async {
    await supabase.from('skills').insert({'profile_id': profileId, 'nama': nama});
  }

  Future<void> addLanguage(String profileId, String nama) async {
    await supabase.from('languages').insert({'profile_id': profileId, 'nama': nama});
  }

  Future<void> deleteSkill(String id) async {
    await supabase.from('skills').delete().eq('id', id);
  }

  Future<void> deleteLanguage(String id) async {
    await supabase.from('languages').delete().eq('id', id);
  }

  Future<void> deleteCertificate(String id) async {
    await supabase.from('certificates').delete().eq('id', id);
  }

  Future<String> uploadCertificateFile(PlatformFile file, String profileId) async {
    final fileName =
        '${profileId}/${DateTime.now().millisecondsSinceEpoch}_${file.name}';
    final bytes = file.bytes ?? await File(file.path!).readAsBytes();
    await supabase.storage.from('certificates').uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: true),
        );
    return supabase.storage.from('certificates').getPublicUrl(fileName);
  }

  Future<void> addCertificate({
    required String profileId,
    required String fileUrl,
    String? nama,
  }) async {
    await supabase.from('certificates').insert({
      'profile_id': profileId,
      'file_url': fileUrl,
      if (nama != null && nama.trim().isNotEmpty) 'nama': nama.trim(),
    });
  }
}
