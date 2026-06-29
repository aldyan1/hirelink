class Experience {
  final String id;
  final String tempat;
  final String waktu;
  final String jabatan;
  final String wilayah;
  final String profileId;
  final String? deskripsi;
  final bool isCurrent;
  final String? tanggalMulai;
  final String? tanggalSelesai;

  Experience({
    required this.id,
    required this.tempat,
    required this.waktu,
    required this.jabatan,
    required this.wilayah,
    required this.profileId,
    this.deskripsi,
    this.isCurrent = false,
    this.tanggalMulai,
    this.tanggalSelesai,
  });

  factory Experience.fromJson(Map<String, dynamic> json) {
    return Experience(
      id: json['id'] as String,
      tempat: json['tempat'] as String,
      waktu: json['waktu'] as String,
      jabatan: json['jabatan'] as String,
      wilayah: json['wilayah'] as String,
      profileId: json['profile_id'] as String,
      deskripsi: json['deskripsi'] as String?,
      isCurrent: json['is_current'] as bool? ?? false,
      tanggalMulai: json['tanggal_mulai'] as String?,
      tanggalSelesai: json['tanggal_selesai'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tempat': tempat,
      'waktu': waktu,
      'jabatan': jabatan,
      'wilayah': wilayah,
      'profile_id': profileId,
      'deskripsi': deskripsi,
      'is_current': isCurrent,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
    };
  }
}
