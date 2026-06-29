class Certificate {
  final String id;
  final String profileId;
  final String? nama;
  final String fileUrl;

  Certificate({
    required this.id,
    required this.profileId,
    this.nama,
    required this.fileUrl,
  });

  factory Certificate.fromJson(Map<String, dynamic> json) {
    return Certificate(
      id: json['id'] as String,
      profileId: json['profile_id'] as String,
      nama: json['nama'] as String?,
      fileUrl: json['file_url'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'profile_id': profileId,
        'nama': nama,
        'file_url': fileUrl,
      };

  String get displayName {
    if (nama != null && nama!.trim().isNotEmpty) return nama!;
    final segments = Uri.tryParse(fileUrl)?.pathSegments;
    if (segments != null && segments.isNotEmpty) return segments.last;
    return 'Sertifikat';
  }
}
