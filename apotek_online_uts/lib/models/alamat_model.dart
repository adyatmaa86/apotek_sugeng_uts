class AlamatModel {
  final String id;
  final String namaPenerima;
  final String noHp;
  final String alamatDetail;
  final String kodePos;
  final Map<String, dynamic>? provinsi;
  final Map<String, dynamic>? kota;
  final Map<String, dynamic>? kecamatan;
  final Map<String, dynamic>? desa;
  final double? latitude;
  final double? longitude;
  final bool isUtama;

  const AlamatModel({
    required this.id,
    required this.namaPenerima,
    required this.noHp,
    required this.alamatDetail,
    required this.kodePos,
    this.provinsi,
    this.kota,
    this.kecamatan,
    this.desa,
    this.latitude,
    this.longitude,
    this.isUtama = false,
  });

  String get wilayahRingkas {
    final bagian = <String>[
      if (kecamatan?['name'] != null) kecamatan!['name'].toString(),
      if (kota?['name'] != null) kota!['name'].toString(),
      if (provinsi?['name'] != null) provinsi!['name'].toString(),
      if (kodePos.trim().isNotEmpty) 'ID ${kodePos.trim()}',
    ];
    return bagian.join(', ');
  }

  String get alamatBarisLengkap {
    final bagian = <String>[
      if (alamatDetail.trim().isNotEmpty) alamatDetail.trim(),
      if (desa?['name'] != null) desa!['name'].toString(),
      if (kecamatan?['name'] != null) kecamatan!['name'].toString(),
    ];
    return bagian.join(', ');
  }

  AlamatModel copyWith({
    String? id,
    String? namaPenerima,
    String? noHp,
    String? alamatDetail,
    String? kodePos,
    Map<String, dynamic>? provinsi,
    Map<String, dynamic>? kota,
    Map<String, dynamic>? kecamatan,
    Map<String, dynamic>? desa,
    double? latitude,
    double? longitude,
    bool? isUtama,
  }) {
    return AlamatModel(
      id: id ?? this.id,
      namaPenerima: namaPenerima ?? this.namaPenerima,
      noHp: noHp ?? this.noHp,
      alamatDetail: alamatDetail ?? this.alamatDetail,
      kodePos: kodePos ?? this.kodePos,
      provinsi: provinsi ?? this.provinsi,
      kota: kota ?? this.kota,
      kecamatan: kecamatan ?? this.kecamatan,
      desa: desa ?? this.desa,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isUtama: isUtama ?? this.isUtama,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama_penerima': namaPenerima,
      'no_hp': noHp,
      'alamat_detail': alamatDetail,
      'kode_pos': kodePos,
      'provinsi': provinsi,
      'kota': kota,
      'kecamatan': kecamatan,
      'desa': desa,
      'latitude': latitude,
      'longitude': longitude,
      'is_utama': isUtama,
    };
  }

  factory AlamatModel.fromJson(Map<String, dynamic> json) {
    return AlamatModel(
      id: json['id']?.toString() ?? '',
      namaPenerima: json['nama_penerima']?.toString() ?? '',
      noHp: json['no_hp']?.toString() ?? '',
      alamatDetail: json['alamat_detail']?.toString() ?? '',
      kodePos: json['kode_pos']?.toString() ?? '',
      provinsi: json['provinsi'] is Map
          ? Map<String, dynamic>.from(json['provinsi'] as Map)
          : null,
      kota: json['kota'] is Map
          ? Map<String, dynamic>.from(json['kota'] as Map)
          : null,
      kecamatan: json['kecamatan'] is Map
          ? Map<String, dynamic>.from(json['kecamatan'] as Map)
          : null,
      desa: json['desa'] is Map
          ? Map<String, dynamic>.from(json['desa'] as Map)
          : null,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isUtama: json['is_utama'] == true,
    );
  }
}
