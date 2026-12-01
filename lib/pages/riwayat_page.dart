import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/foto_lokasi.dart';
import '../services/simpan_service.dart';
import '../services/upload_service.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  List<FotoLokasi> _items = [];
  String _rawJson = '[]';
  bool _loading = true;
  bool _showRawJson = false;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    setState(() => _loading = true);
    final list = await SimpanService.bacaRiwayat();
    final raw = await SimpanService.bacaRawJson();
    if (!mounted) return;
    setState(() {
      _items = list;
      _rawJson = raw;
      _loading = false;
    });
  }

  Future<void> _uploadItem(FotoLokasi item) async {
    final file = File(item.pathFoto);
    if (!await file.exists()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File foto tidak ditemukan di perangkat.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Mengunggah ${item.namaFile}…')),
    );

    try {
      final ok = await UploadService.upload(item, file);
      if (ok) {
        await SimpanService.tandaiSudahUpload(item.namaFile);
        await _muatData();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Upload berhasil ✅')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Upload gagal (server menolak).')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error upload: $e')),
      );
    }
  }

  void _lihatDetail(FotoLokasi item) {
    final file = File(item.pathFoto);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.95,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              item.namaFile,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (file.existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(file, height: 220, fit: BoxFit.cover),
              ),
            const SizedBox(height: 12),
            Text('Koordinat : ${item.latitude.toStringAsFixed(6)}, ${item.longitude.toStringAsFixed(6)}'),
            Text('Akurasi   : ±${item.akurasi.toStringAsFixed(1)} meter'),
            Text('Waktu     : ${item.waktu.toLocal()}'),
            Text('Status    : ${item.sudahUpload ? "Sudah di-upload ✅" : "Belum di-upload"}'),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(item.latitude, item.longitude),
                    initialZoom: 16,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'id.kamgps.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(item.latitude, item.longitude),
                          width: 40,
                          height: 40,
                          child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Riwayat (${_items.length})'),
        actions: [
          IconButton(
            tooltip: _showRawJson ? 'Tampilan Daftar' : 'Lihat Raw JSON',
            icon: Icon(_showRawJson ? Icons.list : Icons.data_object),
            onPressed: () => setState(() => _showRawJson = !_showRawJson),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _showRawJson
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Isi riwayat_foto.json',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _rawJson));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('JSON disalin ke clipboard')),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('Salin JSON'),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade900,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              _rawJson,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: Colors.greenAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : _items.isEmpty
                  ? const Center(
                      child: Text('Belum ada foto & data GPS tersimpan.'),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final file = File(item.pathFoto);
                        return Card(
                          child: ListTile(
                            onTap: () => _lihatDetail(item),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: file.existsSync()
                                  ? Image.file(
                                      file,
                                      width: 54,
                                      height: 54,
                                      fit: BoxFit.cover,
                                    )
                                  : const SizedBox(
                                      width: 54,
                                      height: 54,
                                      child: Icon(Icons.broken_image),
                                    ),
                            ),
                            title: Text(
                              item.namaFile,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Lat: ${item.latitude.toStringAsFixed(5)}, Lng: ${item.longitude.toStringAsFixed(5)}\n'
                              '${item.waktu.toLocal().toString().split('.').first} • '
                              '${item.sudahUpload ? "Uploaded ✅" : "Lokal"}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Upload',
                                  icon: Icon(
                                    Icons.cloud_upload,
                                    color: item.sudahUpload ? Colors.green : Colors.blue,
                                  ),
                                  onPressed: () => _uploadItem(item),
                                ),
                                IconButton(
                                  tooltip: 'Hapus',
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () async {
                                    await SimpanService.hapusItem(item);
                                    await _muatData();
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
