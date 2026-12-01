import 'dart:convert';

class FotoLokasi {
  final String namaFile;
  final String pathFoto;
  final double latitude;
  final double longitude;
  final double akurasi;
  final DateTime waktu;
  final bool sudahUpload;

  FotoLokasi({
    required this.namaFile,
    required this.pathFoto,
    required this.latitude,
    required this.longitude,
    required this.akurasi,
    required this.waktu,
    this.sudahUpload = false,
  });

  FotoLokasi copyWith({bool? sudahUpload}) => FotoLokasi(
        namaFile: namaFile,
        pathFoto: pathFoto,
        latitude: latitude,
        longitude: longitude,
        akurasi: akurasi,
        waktu: waktu,
        sudahUpload: sudahUpload ?? this.sudahUpload,
      );

  Map<String, dynamic> toJson() => {
        'nama_file': namaFile,
        'path_foto': pathFoto,
        'latitude': latitude,
        'longitude': longitude,
        'akurasi_m': akurasi,
        'waktu': waktu.toIso8601String(),
        'sudah_upload': sudahUpload,
      };

  static FotoLokasi fromJson(Map<String, dynamic> j) => FotoLokasi(
        namaFile: j['nama_file'] ?? '',
        pathFoto: j['path_foto'] ?? '',
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        akurasi: (j['akurasi_m'] as num).toDouble(),
        waktu: DateTime.parse(j['waktu']),
        sudahUpload: j['sudah_upload'] == true,
      );

  String toJsonString() => jsonEncode(toJson());
}
