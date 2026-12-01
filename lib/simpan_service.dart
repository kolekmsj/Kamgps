import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/foto_lokasi.dart';

class SimpanService {
  static Future<File> _getJsonFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/riwayat_foto.json');
  }

  /// Simpan foto permanen ke folder dokumen aplikasi + simpan metadata ke JSON
  static Future<File> simpanFotoDanJson({
    required File fotoSementara,
    required String namaFile,
    required double latitude,
    required double longitude,
    required double akurasi,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final folderFoto = Directory('${dir.path}/foto_kamgps');
    if (!await folderFoto.exists()) {
      await folderFoto.create(recursive: true);
    }

    final filePermanen = await fotoSementara.copy('${folderFoto.path}/$namaFile');

    final data = FotoLokasi(
      namaFile: namaFile,
      pathFoto: filePermanen.path,
      latitude: latitude,
      longitude: longitude,
      akurasi: akurasi,
      waktu: DateTime.now(),
      sudahUpload: false,
    );

    final fileJson = await _getJsonFile();
    final list = await bacaRiwayat();
    list.insert(0, data); // terbaru di urutan teratas

    await _tulisSemua(fileJson, list);
    return fileJson;
  }

  static Future<void> _tulisSemua(File file, List<FotoLokasi> list) async {
    final raw = list.map((e) => e.toJson()).toList();
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(raw));
  }

  /// Baca semua riwayat dari riwayat_foto.json
  static Future<List<FotoLokasi>> bacaRiwayat() async {
    final file = await _getJsonFile();
    if (!await file.exists()) return [];
    final isi = await file.readAsString();
    if (isi.trim().isEmpty) return [];
    final list = jsonDecode(isi) as List<dynamic>;
    return list
        .map((e) => FotoLokasi.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Baca isi mentah riwayat_foto.json untuk ditampilkan
  static Future<String> bacaRawJson() async {
    final file = await _getJsonFile();
    if (!await file.exists()) return '[]';
    return await file.readAsString();
  }

  /// Tandai item sudah berhasil di-upload
  static Future<void> tandaiSudahUpload(String namaFile) async {
    final file = await _getJsonFile();
    final list = await bacaRiwayat();
    final updated = list
        .map((e) => e.namaFile == namaFile ? e.copyWith(sudahUpload: true) : e)
        .toList();
    await _tulisSemua(file, updated);
  }

  /// Hapus satu item riwayat beserta file fotonya
  static Future<void> hapusItem(FotoLokasi item) async {
    final file = await _getJsonFile();
    final list = await bacaRiwayat();
    list.removeWhere((e) => e.namaFile == item.namaFile);
    await _tulisSemua(file, list);

    final f = File(item.pathFoto);
    if (await f.exists()) {
      await f.delete();
    }
  }
}
