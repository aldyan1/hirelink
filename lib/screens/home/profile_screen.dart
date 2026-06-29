import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/certificate_model.dart';
import '../../models/education_model.dart';
import '../../models/experience_model.dart';
import '../../models/language_model.dart';
import '../../models/skill_model.dart';
import '../../services/supabase_service.dart';
import '../../utils/app_feedback.dart';
import '../../utils/app_routes.dart';
import 'profile_bottom_sheet.dart';
import 'experience_bottom_sheet.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;
  final bool readOnly;
  final String appBarTitle;

  const ProfileScreen({
    super.key,
    this.userId,
    this.readOnly = false,
    this.appBarTitle = 'Profil Saya',
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _sb = Supabase.instance.client;
  final _service = SupabaseService();

  Map<String, dynamic>? profile;
  List<Experience> experiences = [];
  List<Education> educations = [];
  List<Skill> skills = [];
  List<Language> languages = [];
  List<Certificate> certificates = [];
  int lamaranCount = 0;
  bool isLoading = true;
  String? expandedInfo;

  bool get _readOnly => widget.readOnly;
  String? get _profileId => widget.userId ?? _sb.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profileId = _profileId;
    if (profileId == null) {
      if (mounted) setState(() => isLoading = false);
      return;
    }

    setState(() => isLoading = true);

    try {
      final futures = <Future<dynamic>>[
        _sb.from('profiles').select().eq('id', profileId).single(),
        _sb.from('experience').select().eq('profile_id', profileId).order('created_at', ascending: false),
        _sb.from('education').select().eq('profile_id', profileId).order('created_at', ascending: false),
        _service.getSkills(profileId),
        _service.getLanguages(profileId),
        _service.getCertificates(profileId),
      ];

      if (!_readOnly) {
        futures.add(_sb.from('pelamar').select('id').eq('user_id', profileId));
      }

      final results = await Future.wait(futures);

      if (mounted) {
        setState(() {
          profile = results[0] as Map<String, dynamic>;
          experiences = ((results[1] as List).map((e) => Experience.fromJson(e)).toList());
          educations = ((results[2] as List).map((e) => Education.fromJson(e)).toList());
          skills = (results[3] as List).map((e) => Skill.fromJson(e)).toList();
          languages = (results[4] as List).map((e) => Language.fromJson(e)).toList();
          certificates = (results[5] as List).map((e) => Certificate.fromJson(e)).toList();
          lamaranCount = _readOnly ? 0 : (results[6] as List).length;
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _logout() async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Keluar',
      message: 'Yakin ingin keluar dari akun Anda?',
      confirmText: 'Keluar',
      danger: true,
    );
    if (ok) {
      await _sb.auth.signOut();
      Get.offAllNamed(AppRoutes.splash);
    }
  }

  Future<void> _deleteExperience(String id) async {
    final confirm = await showAppConfirmDialog(
      context,
      title: 'Hapus Pengalaman',
      message: 'Apakah Anda yakin ingin menghapus pengalaman kerja ini?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;

    try {
      await _sb.from('experience').delete().eq('id', id);
      _load();
      showAppSnack('Berhasil', 'Pengalaman kerja berhasil dihapus',
          type: AppFeedbackType.success);
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus: $e',
          type: AppFeedbackType.error);
    }
  }

  Future<void> _deleteEducation(String id) async {
    final confirm = await showAppConfirmDialog(
      context,
      title: 'Hapus Pendidikan',
      message: 'Apakah Anda yakin ingin menghapus data pendidikan ini?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;

    try {
      await _sb.from('education').delete().eq('id', id);
      _load();
      showAppSnack('Berhasil', 'Pendidikan berhasil dihapus',
          type: AppFeedbackType.success);
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus: $e',
          type: AppFeedbackType.error);
    }
  }

  Future<void> _deleteSkill(String id) async {
    if (_readOnly) return;
    final confirm = await showAppConfirmDialog(
      context,
      title: 'Hapus Keahlian',
      message: 'Apakah Anda yakin ingin menghapus keahlian ini?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;
    try {
      await _service.deleteSkill(id);
      _load();
      showAppSnack('Berhasil', 'Keahlian berhasil dihapus', type: AppFeedbackType.success);
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus: $e', type: AppFeedbackType.error);
    }
  }

  Future<void> _deleteLanguage(String id) async {
    if (_readOnly) return;
    final confirm = await showAppConfirmDialog(
      context,
      title: 'Hapus Bahasa',
      message: 'Apakah Anda yakin ingin menghapus bahasa ini?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;
    try {
      await _service.deleteLanguage(id);
      _load();
      showAppSnack('Berhasil', 'Bahasa berhasil dihapus', type: AppFeedbackType.success);
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus: $e', type: AppFeedbackType.error);
    }
  }

  Future<void> _deleteCertificate(String id) async {
    if (_readOnly) return;
    final confirm = await showAppConfirmDialog(
      context,
      title: 'Hapus Sertifikat',
      message: 'Apakah Anda yakin ingin menghapus sertifikat ini?',
      confirmText: 'Hapus',
      danger: true,
    );
    if (!confirm) return;
    try {
      await _service.deleteCertificate(id);
      _load();
      showAppSnack('Berhasil', 'Sertifikat berhasil dihapus', type: AppFeedbackType.success);
    } catch (e) {
      showAppSnack('Gagal', 'Gagal menghapus: $e', type: AppFeedbackType.error);
    }
  }

  int _calculateCompleteness() {
    final checks = <bool>[
      _profileText('username').trim() != '-',
      _profileText('title').trim() != '-',
      _birthdateText().trim() != '-',
      _profileText('lokasi').trim() != '-',
      _profileText('no_telp').trim() != '-',
      _profileText('email_pesan').trim() != '-',
      _profileText('deskripsi').trim() != '-',
      profile?['avatar_url'] != null && profile!['avatar_url'].toString().trim().isNotEmpty,
      educations.isNotEmpty,
      experiences.isNotEmpty,
      skills.isNotEmpty,
      languages.isNotEmpty,
      certificates.isNotEmpty,
    ];

    final filled = checks.where((item) => item).length;
    return ((filled / checks.length) * 100).round();
  }

  void _showExperienceBottomSheet({Experience? exp}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExperienceBottomSheet(
        experience: exp,
        onSaved: _load,
      ),
    );
  }

  void _showEducationBottomSheet({Education? education}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EducationBottomSheet(
        education: education,
        onSaved: _load,
      ),
    );
  }

  void _toggleInfo(String key) {
    setState(() {
      expandedInfo = expandedInfo == key ? null : key;
    });
  }

  void _showProfileBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ProfileBottomSheet(onProfileUpdated: _load),
    );
  }

  String _profileText(String key, {String fallback = '-'}) {
    final value = profile?[key];
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _birthdateText() {
    final raw = profile?['birthdate'] ?? profile?['tanggal_lahir'];
    if (raw == null) return '-';
    final text = raw.toString().trim();
    if (text.isEmpty) return '-';
    return text.contains('T') ? text.split('T').first : text;
  }

  void _showComingSoon(String title) {
    Get.snackbar(
      title,
      'Menu ini belum tersedia.',
      backgroundColor: const Color(0xFF1565C0),
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && profile == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Color(0xFF1565C0))),
      );
    }

    if (profile == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Get.back(),
          ),
          title: const Text('Profil'),
        ),
        body: const Center(
          child: Text('Silakan login untuk melihat profil.'),
        ),
      );
    }

    final avatarUrl = profile?['avatar_url'] as String?;
    final username = profile?['username'] ?? '-';
    final title = _profileText('title', fallback: 'Belum ditambahkan');
    final lokasi = _profileText('lokasi', fallback: 'Belum ditambahkan');
    final deskripsi = _profileText('deskripsi', fallback: 'Belum ditambahkan');
    final completeness = _calculateCompleteness();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: CustomScrollView(
        slivers: [
          // ── HEADER WITH SOFT GRADIENT ────────────────────────
          SliverToBoxAdapter(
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
              padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 16, 24),
              child: Column(
                children: [
                  // App Bar Row
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Get.back(),
                      ),
                      const Spacer(),
                      Text(
                        widget.appBarTitle,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Avatar, Name, Title, Location
                  Row(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 40,
                            backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                            backgroundColor: Colors.white,
                            child: avatarUrl == null
                                ? const Icon(Icons.person, size: 40, color: Color(0xFF1565C0))
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  username,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.verified, color: Color(0xFF64B5F6), size: 16),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, color: Colors.white54, size: 14),
                                const SizedBox(width: 3),
                                Text(
                                  lokasi,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  if (!_readOnly)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF3B78E7).withOpacity(0.3)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1A73E8).withOpacity(0.25),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lengkapi Profil',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.black.withOpacity(0.4),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$completeness%',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: completeness / 100,
                                    backgroundColor: const Color(0xFFE5E7EB),
                                    valueColor: const AlwaysStoppedAnimation(Color(0xFF1565C0)),
                                    minHeight: 4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _statDivider(),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Dilihat Perusahaan',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.black.withOpacity(0.4),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  '124',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _statDivider(),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'Lamaran',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.black.withOpacity(0.4),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$lamaranCount',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // ── TENTANG SAYA ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.01),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tentang Saya',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      if (!_readOnly)
                        GestureDetector(
                          onTap: _showProfileBottomSheet,
                          child: const Text(
                            'Edit Profil',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1565C0),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    deskripsi,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── INFORMASI LIST ───────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.01),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Text(
                      'Informasi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  // Item 1: Data Diri
                  _buildInfoItem(
                    icon: Icons.person_outline,
                    title: 'Data Diri',
                    subtitle: 'Nama, tanggal lahir, alamat, dll',
                    hasContent: true,
                    isExpanded: expandedInfo == 'personal',
                    onTap: () => _toggleInfo('personal'),
                  ),
                  if (expandedInfo == 'personal') _buildPersonalDataList(),
                  // Item 2: Pendidikan
                  _buildInfoItem(
                    icon: Icons.school_outlined,
                    title: 'Pendidikan',
                    subtitle: educations.isNotEmpty
                        ? '${educations.length} pendidikan'
                        : 'Belum ditambahkan',
                    hasContent: educations.isNotEmpty,
                    isExpanded: expandedInfo == 'education',
                    onAddTap: _readOnly ? null : () => _showEducationBottomSheet(),
                    onTap: educations.isEmpty
                        ? (_readOnly ? null : () => _showEducationBottomSheet())
                        : () => _toggleInfo('education'),
                  ),
                  if (expandedInfo == 'education' && educations.isNotEmpty)
                    _buildEducationList(),
                  _buildInfoItem(
                    icon: Icons.work_outline,
                    title: 'Pengalaman Kerja',
                    subtitle: experiences.isNotEmpty
                        ? '${experiences.length} pengalaman'
                        : 'Belum ditambahkan',
                    hasContent: experiences.isNotEmpty,
                    isExpanded: expandedInfo == 'experience',
                    onAddTap: _readOnly ? null : () => _showExperienceBottomSheet(),
                    onTap: experiences.isEmpty
                        ? (_readOnly ? null : () => _showExperienceBottomSheet())
                        : () => _toggleInfo('experience'),
                  ),
                  if (expandedInfo == 'experience' && experiences.isNotEmpty)
                    _buildExperienceList(compact: true),
                  _buildInfoItem(
                    icon: Icons.star_outline,
                    title: 'Keahlian',
                    subtitle: skills.isNotEmpty
                        ? '${skills.length} keahlian'
                        : 'Belum ditambahkan',
                    hasContent: skills.isNotEmpty,
                    isExpanded: expandedInfo == 'skills',
                    onAddTap: _readOnly ? null : () => _showSimpleInfoSheet('Tambah Keahlian', isSkill: true),
                    onTap: skills.isEmpty
                        ? (_readOnly ? null : () => _showSimpleInfoSheet('Tambah Keahlian', isSkill: true))
                        : () => _toggleInfo('skills'),
                  ),
                  if (expandedInfo == 'skills' && skills.isNotEmpty) _buildSkillsList(),
                  _buildInfoItem(
                    icon: Icons.language_outlined,
                    title: 'Bahasa',
                    subtitle: languages.isNotEmpty
                        ? '${languages.length} bahasa'
                        : 'Belum ditambahkan',
                    hasContent: languages.isNotEmpty,
                    isExpanded: expandedInfo == 'languages',
                    onAddTap: _readOnly ? null : () => _showSimpleInfoSheet('Tambah Bahasa', isSkill: false),
                    onTap: languages.isEmpty
                        ? (_readOnly ? null : () => _showSimpleInfoSheet('Tambah Bahasa', isSkill: false))
                        : () => _toggleInfo('languages'),
                  ),
                  if (expandedInfo == 'languages' && languages.isNotEmpty) _buildLanguagesList(),
                  _buildInfoItem(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Sertifikat',
                    subtitle: certificates.isNotEmpty
                        ? '${certificates.length} sertifikat'
                        : 'Belum ditambahkan',
                    hasContent: certificates.isNotEmpty,
                    isExpanded: expandedInfo == 'certificates',
                    onAddTap: _readOnly ? null : _showCertificateSheet,
                    onTap: certificates.isEmpty
                        ? (_readOnly ? null : _showCertificateSheet)
                        : () => _toggleInfo('certificates'),
                  ),
                  if (expandedInfo == 'certificates' && certificates.isNotEmpty) _buildCertificatesList(),
                ],
              ),
            ),
          ),

          if (!_readOnly)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.01),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Text(
                        'Pengaturan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    _buildSettingsItem(Icons.help_outline, 'FAQ', () => _showComingSoon('FAQ')),
                    _buildSettingsItem(Icons.support_agent_outlined, 'Pusat Bantuan', () => _showComingSoon('Pusat Bantuan')),
                    _buildSettingsItem(Icons.admin_panel_settings_outlined, 'Hubungi Admin', () => _showComingSoon('Hubungi Admin')),
                    _buildSettingsItem(Icons.description_outlined, 'Syarat & Ketentuan', () => _showComingSoon('Syarat & Ketentuan')),
                    _buildSettingsItem(Icons.privacy_tip_outlined, 'Kebijakan Privasi', () => _showComingSoon('Kebijakan Privasi')),
                    _buildSettingsItem(Icons.logout, 'Logout', _logout, isDanger: true),
                  ],
                ),
              ),
            ),

          // ── PENGALAMAN KERJA DEDICATED CARD ──────────────────
          if (experiences.isNotEmpty && expandedInfo == '__legacy_experience')
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.01),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pengalaman Kerja',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: experiences.length,
                      separatorBuilder: (_, __) => const Divider(color: Color(0xFFF3F4F6), height: 20),
                      itemBuilder: (context, idx) {
                        final exp = experiences[idx];
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Logo Placeholder
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F0FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.business, color: Color(0xFF1565C0), size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    exp.jabatan,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    exp.tempat,
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_today_outlined, size: 12, color: Colors.black38),
                                      const SizedBox(width: 4),
                                      Text(
                                        exp.waktu,
                                        style: const TextStyle(
                                          color: Colors.black38,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Badge Sekarang or Popup Menu Button
                            if (exp.isCurrent)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F5E9),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'Sekarang',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_horiz, color: Colors.black45, size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onSelected: (val) {
                                if (val == 'edit') {
                                  _showExperienceBottomSheet(exp: exp);
                                } else if (val == 'delete') {
                                  _deleteExperience(exp.id);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit', style: TextStyle(fontSize: 13, color: Colors.black87)),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus', style: TextStyle(fontSize: 13, color: Colors.red)),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Button Tambah Pengalaman Kerja
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: () => _showExperienceBottomSheet(),
                        icon: const Icon(Icons.add, size: 16, color: Color(0xFF1565C0)),
                        label: const Text(
                          'Tambah Pengalaman Kerja',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1565C0),
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: Color(0xFFE5E7EB)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _statDivider() {
    return Container(
      width: 1,
      height: 36,
      color: Colors.black.withOpacity(0.08),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String subtitle,
    bool hasContent = false,
    bool isExpanded = false,
    VoidCallback? onAddTap,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: const Color(0xFF6B7280), size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Colors.black45,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (!hasContent && !_readOnly)
              GestureDetector(
                onTap: onAddTap ?? onTap,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFF1565C0)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.add, color: Color(0xFF1565C0), size: 16),
                ),
              )
            else ...[
              Icon(
                isExpanded ? Icons.keyboard_arrow_up : Icons.format_list_bulleted,
                color: const Color(0xFF1565C0),
                size: 19,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalDataList() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EEF8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _personalDataRow('Nama', _profileText('username')),
          _personalDataRow('Tanggal Lahir', _birthdateText()),
          _personalDataRow('Posisi', _profileText('title')),
          _personalDataRow('No. Telepon', _profileText('no_telp')),
          _personalDataRow('Email Pesan', _profileText('email_pesan')),
          _personalDataRow('Lokasi', _profileText('lokasi')),
        ],
      ),
    );
  }

  Widget _personalDataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: Colors.black45, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87, fontSize: 12, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem(IconData icon, String title, VoidCallback onTap, {bool isDanger = false}) {
    final color = isDanger ? Colors.red : const Color(0xFF6B7280);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDanger ? Colors.red.withOpacity(0.08) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isDanger ? Colors.red : Colors.black87,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: isDanger ? Colors.red.withOpacity(0.5) : Colors.black26, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildEducationList() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EEF8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          ...educations.map((edu) => _educationTile(edu)),
          if (!_readOnly) ...[
            const SizedBox(height: 8),
            _addInlineButton('Tambah Pendidikan', () => _showEducationBottomSheet()),
          ],
        ],
      ),
    );
  }

  Widget _educationTile(Education edu) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.school_outlined, color: Color(0xFF1565C0), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(edu.jurusan,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                const SizedBox(height: 3),
                Text(edu.namaTempat, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 11, color: Colors.black38),
                    const SizedBox(width: 4),
                    Text(edu.waktu, style: const TextStyle(color: Colors.black38, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          if (!_readOnly)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, color: Colors.black45, size: 20),
              padding: EdgeInsets.zero,
              onSelected: (val) {
                if (val == 'edit') {
                  _showEducationBottomSheet(education: edu);
                } else if (val == 'delete') {
                  _deleteEducation(edu.id);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit', style: TextStyle(fontSize: 13))),
                PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(fontSize: 13, color: Colors.red))),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildExperienceList({bool compact = false}) {
    return Container(
      margin: EdgeInsets.fromLTRB(compact ? 16 : 0, 0, compact ? 16 : 0, compact ? 12 : 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EEF8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          ...experiences.map((exp) => _experienceTile(exp)),
          if (!_readOnly) ...[
            const SizedBox(height: 8),
            _addInlineButton('Tambah Pengalaman Kerja', () => _showExperienceBottomSheet()),
          ],
        ],
      ),
    );
  }

  Widget _experienceTile(Experience exp) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.business, color: Color(0xFF1565C0), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(exp.jabatan,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                    ),
                    if (exp.isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text('Sekarang',
                            style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(exp.tempat, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 11, color: Colors.black38),
                    const SizedBox(width: 4),
                    Text(exp.waktu, style: const TextStyle(color: Colors.black38, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          if (!_readOnly)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, color: Colors.black45, size: 20),
              padding: EdgeInsets.zero,
              onSelected: (val) {
                if (val == 'edit') {
                  _showExperienceBottomSheet(exp: exp);
                } else if (val == 'delete') {
                  _deleteExperience(exp.id);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit', style: TextStyle(fontSize: 13))),
                PopupMenuItem(value: 'delete', child: Text('Hapus', style: TextStyle(fontSize: 13, color: Colors.red))),
              ],
            ),
        ],
      ),
    );
  }

  Widget _addInlineButton(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add, size: 16, color: Color(0xFF1565C0)),
        label: Text(label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
      ),
    );
  }

  Widget _buildSimpleListContainer({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EEF8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSkillsList() {
    return _buildSimpleListContainer(
      children: [
        ...skills.map((skill) => _simpleListTile(
              icon: Icons.star_outline,
              title: skill.nama,
              onDelete: _readOnly ? null : () => _deleteSkill(skill.id),
            )),
        if (!_readOnly) ...[
          const SizedBox(height: 8),
          _addInlineButton('Tambah Keahlian', () => _showSimpleInfoSheet('Tambah Keahlian', isSkill: true)),
        ],
      ],
    );
  }

  Widget _buildLanguagesList() {
    return _buildSimpleListContainer(
      children: [
        ...languages.map((lang) => _simpleListTile(
              icon: Icons.language_outlined,
              title: lang.nama,
              onDelete: _readOnly ? null : () => _deleteLanguage(lang.id),
            )),
        if (!_readOnly) ...[
          const SizedBox(height: 8),
          _addInlineButton('Tambah Bahasa', () => _showSimpleInfoSheet('Tambah Bahasa', isSkill: false)),
        ],
      ],
    );
  }

  Widget _buildCertificatesList() {
    return _buildSimpleListContainer(
      children: [
        ...certificates.map((cert) => _simpleListTile(
              icon: Icons.workspace_premium_outlined,
              title: cert.displayName,
              onTap: () async {
                final uri = Uri.tryParse(cert.fileUrl);
                if (uri != null && await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              onDelete: _readOnly ? null : () => _deleteCertificate(cert.id),
            )),
        if (!_readOnly) ...[
          const SizedBox(height: 8),
          _addInlineButton('Tambah Sertifikat', _showCertificateSheet),
        ],
      ],
    );
  }

  Widget _simpleListTile({
    required IconData icon,
    required String title,
    VoidCallback? onTap,
    VoidCallback? onDelete,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF1565C0), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
            ),
          ),
          if (onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
              onPressed: onDelete,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }

  void _showCertificateSheet() {
    if (_readOnly) return;
    List<PlatformFile> selectedFiles = [];
    final namaController = TextEditingController();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          Future<void> pickFiles() async {
            final result = await FilePicker.platform.pickFiles(
              allowMultiple: true,
              type: FileType.custom,
              allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
              withData: true,
            );
            if (result == null) return;
            setSheetState(() => selectedFiles = result.files);
          }

          Future<void> save() async {
            final profileId = _profileId;
            if (profileId == null || selectedFiles.isEmpty) return;
            setSheetState(() => isSaving = true);
            try {
              for (final file in selectedFiles) {
                final url = await _service.uploadCertificateFile(file, profileId);
                await _service.addCertificate(
                  profileId: profileId,
                  fileUrl: url,
                  nama: namaController.text.trim().isEmpty ? file.name : namaController.text.trim(),
                );
              }
              if (context.mounted) Navigator.pop(sheetContext);
              _load();
              showAppSnack('Berhasil', '${selectedFiles.length} sertifikat disimpan',
                  type: AppFeedbackType.success);
            } catch (e) {
              showAppSnack('Gagal', 'Gagal menyimpan sertifikat: $e', type: AppFeedbackType.error);
            } finally {
              if (context.mounted) setSheetState(() => isSaving = false);
            }
          }

          return Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Tambah Sertifikat',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.black54),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nama Sertifikat (opsional)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: namaController,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Sertifikat Flutter',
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
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: pickFiles,
                      icon: const Icon(Icons.upload_file, size: 18),
                      label: Text(selectedFiles.isEmpty
                          ? 'Pilih File (bisa lebih dari 1)'
                          : 'Ganti File (${selectedFiles.length})'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1565C0),
                        side: const BorderSide(color: Color(0xFF1565C0)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  if (selectedFiles.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ...selectedFiles.map(
                      (file) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.insert_drive_file_outlined, color: Color(0xFF1565C0), size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.black87),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: isSaving ? null : () => Navigator.pop(sheetContext),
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
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: selectedFiles.isEmpty || isSaving ? null : save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1565C0),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xFFE5E7EB),
                              disabledForegroundColor: Colors.black38,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            child: isSaving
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
          );
        },
      ),
    ).whenComplete(namaController.dispose);
  }

  void _showSimpleInfoSheet(String title, {required bool isSkill}) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.black54),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Nama / Keterangan *',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'Tulis informasi di sini',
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
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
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
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () async {
                          final nama = controller.text.trim();
                          if (nama.isEmpty) {
                            showAppSnack('Perhatian', 'Nama wajib diisi', type: AppFeedbackType.warning);
                            return;
                          }
                          final profileId = _profileId;
                          if (profileId == null) return;
                          try {
                            if (isSkill) {
                              await _service.addSkill(profileId, nama);
                            } else {
                              await _service.addLanguage(profileId, nama);
                            }
                            if (context.mounted) Navigator.pop(context);
                            _load();
                            showAppSnack('Berhasil', '$title berhasil disimpan',
                                type: AppFeedbackType.success);
                          } catch (e) {
                            showAppSnack('Gagal', 'Gagal menyimpan: $e', type: AppFeedbackType.error);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EducationBottomSheet extends StatefulWidget {
  final Education? education;
  final VoidCallback onSaved;

  const EducationBottomSheet({super.key, this.education, required this.onSaved});

  @override
  State<EducationBottomSheet> createState() => _EducationBottomSheetState();
}

class _EducationBottomSheetState extends State<EducationBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _sb = Supabase.instance.client;
  late final TextEditingController jurusanController;
  late final TextEditingController tempatController;
  late final TextEditingController waktuController;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    final edu = widget.education;
    jurusanController = TextEditingController(text: edu?.jurusan ?? '');
    tempatController = TextEditingController(text: edu?.namaTempat ?? '');
    waktuController = TextEditingController(text: edu?.waktu ?? '');
  }

  @override
  void dispose() {
    jurusanController.dispose();
    tempatController.dispose();
    waktuController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);

    try {
      final user = _sb.auth.currentUser;
      if (user == null) throw 'User tidak teridentifikasi';

      final payload = {
        'jurusan': jurusanController.text.trim(),
        'nama_tempat': tempatController.text.trim(),
        'waktu': waktuController.text.trim(),
        'profile_id': user.id,
      };

      if (widget.education == null) {
        await _sb.from('education').insert(payload);
      } else {
        await _sb.from('education').update(payload).eq('id', widget.education!.id);
      }

      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.black38, fontSize: 13),
      prefixIcon: icon == null ? null : Icon(icon, color: Colors.black45, size: 20),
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
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
                Row(
                  children: [
                    Text(
                      widget.education == null ? 'Tambah Pendidikan' : 'Edit Pendidikan',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.black54),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _fieldLabel('Jurusan / Program Studi *'),
                TextFormField(
                  controller: jurusanController,
                  decoration: _inputDecoration('Contoh: S1 Teknik Informatika'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Jurusan wajib diisi' : null,
                ),
                const SizedBox(height: 14),
                _fieldLabel('Nama Institusi *'),
                TextFormField(
                  controller: tempatController,
                  decoration: _inputDecoration('Contoh: Universitas Sebelas Maret'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Nama institusi wajib diisi' : null,
                ),
                const SizedBox(height: 14),
                _fieldLabel('Periode Pendidikan *'),
                TextFormField(
                  controller: waktuController,
                  decoration: _inputDecoration('Contoh: 2019 - 2023', icon: Icons.calendar_today_outlined),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Periode wajib diisi' : null,
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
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

