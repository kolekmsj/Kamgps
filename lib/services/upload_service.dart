import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/foto_lokasi.dart';

class UploadService {
  /// Ganti dengan endpoint server Anda.
  /// Server menerima multipart/form-data:
  ///   - field "foto" : file gambar
  ///   - field "data" : string JSON
  static const String endpoint = 'https://httpbin.org/post';

  static Future<bool> upload(FotoLokasi data, File foto) async {
    final uri = Uri.parse(endpoint);
    final request = http.MultipartRequest('POST', uri)
      ..fields['data'] = data.toJsonString()
      ..files.add(await http.MultipartFile.fromPath('foto', foto.path));

    final streamed = await request.send();
    final resp = await http.Response.fromStream(streamed);
    return resp.statusCode == 200 || resp.statusCode == 201;
  }
}
