class Language {
  final String id;
  final String profileId;
  final String nama;

  Language({
    required this.id,
    required this.profileId,
    required this.nama,
  });

  factory Language.fromJson(Map<String, dynamic> json) {
    return Language(
      id: json['id'] as String,
      profileId: json['profile_id'] as String,
      nama: json['nama'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'profile_id': profileId,
        'nama': nama,
      };
}
