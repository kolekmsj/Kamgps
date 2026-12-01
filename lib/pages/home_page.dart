import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/foto_lokasi.dart';
import '../services/simpan_service.dart';
import '../services/upload_service.dart';
import 'riwayat_page.dart';

class HomePage extends StatefulWidget {
  final List<CameraDescription> cameras;
  const HomePage({super.key, required this.cameras});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  CameraController? _controller;
  Position? _pos;
  File? _fotoTerakhir;
  FotoLokasi? _dataTerakhir;

  String _status = 'Siap. Tekan tombol untuk aktifkan Kamera & GPS.';
  bool _busy = false;
  int _jumlahRiwayat = 0;

  @override
  void initState() {
    super.initState();
    _hitungRiwayat();
  }

  Future<void> _hitungRiwayat() async {
    final list = await SimpanService.bacaRiwayat();
    if (mounted) {
      setState(() => _jumlahRiwayat = list.length);
    }
  }

  Future<void> _startAll() async {
    setState(() {
      _busy = true;
      _status = 'Meminta izin kamera…';
    });

    if (!await Permission.camera.request().isGranted) {
      setState(() {
        _status = 'Izin kamera ditolak.';
        _busy = false;
      });
      return;
    }
    try {
      if (widget.cameras.isEmpty) {
        setState(() {
          _status = 'Kamera tidak ditemukan pada perangkat.';
          _busy = false;
        });
        return;
      }
      final desc = widget.cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => widget.cameras.first,
      );
      await _controller?.dispose();
      _controller = CameraController(desc, ResolutionPreset.medium);
      await _controller!.initialize();
    } catch (e) {
      setState(() {
        _status = 'Gagal buka kamera: $e';
        _busy = false;
      });
      return;
    }

    setState(() => _status = 'Kamera aktif ✅\nMeminta izin lokasi GPS…');
    if (!await Permission.location.request().isGranted) {
      setState(() {
        _status = 'Izin lokasi ditolak.';
        _busy = false;
      });
      return;
    }
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      setState(() {
        _pos = p;
        _status =
            'Kamera & GPS aktif ✅ (${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)})';
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Gagal ambil lokasi: $e';
        _busy = false;
      });
    }
  }

  Future<void> _ambilFotoDanSimpan() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_pos == null) {
      setState(() => _status = 'Lokasi belum siap.');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Mengambil foto & menyimpan JSON…';
    });

    try {
      final xfile = await _controller!.takePicture();
      final fotoSementara = File(xfile.path);
      final ts = DateTime.now().millisecondsSinceEpoch;
      final namaFile = 'KAMGPS_$ts.jpg';

      await SimpanService.simpanFotoDanJson(
        fotoSementara: fotoSementara,
        namaFile: namaFile,
        latitude: _pos!.latitude,
        longitude: _pos!.longitude,
        akurasi: _pos!.accuracy,
      );

      final riwayat = await SimpanService.bacaRiwayat();
      final terbaru = riwayat.first;

      setState(() {
        _fotoTerakhir = File(terbaru.pathFoto);
        _dataTerakhir = terbaru;
        _jumlahRiwayat = riwayat.length;
        _status = 'Tersimpan ✅ ($namaFile)';
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Gagal ambil/simpan: $e';
        _busy = false;
      });
    }
  }

  Future<void> _upload() async {
    if (_fotoTerakhir == null || _dataTerakhir == null) return;
    setState(() {
      _busy = true;
      _status = 'Mengunggah ke server…';
    });
    try {
      final ok = await UploadService.upload(_dataTerakhir!, _fotoTerakhir!);
      if (ok) {
        await SimpanService.tandaiSudahUpload(_dataTerakhir!.namaFile);
      }
      setState(() {
        _status = ok ? 'Upload berhasil ✅' : 'Upload gagal (server menolak).';
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Upload error: $e';
        _busy = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kameraSiap =
        _controller != null && _controller!.value.isInitialized;
    final lokasiSiap = _pos != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('KamGPS'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RiwayatPage()),
              );
              _hitungRiwayat();
            },
            icon: const Icon(Icons.history),
            label: Text('Riwayat ($_jumlahRiwayat)'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_status, style: const TextStyle(fontSize: 13)),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _busy ? null : _startAll,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Aktifkan Kamera & GPS'),
            ),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_busy || !kameraSiap || !lokasiSiap)
                        ? null
                        : _ambilFotoDanSimpan,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Ambil Foto'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: (_busy || _fotoTerakhir == null) ? null : _upload,
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Upload'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (kameraSiap)
              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio,
                    child: CameraPreview(_controller!),
                  ),
                ),
              ),
            if (_fotoTerakhir != null) ...[
              const SizedBox(height: 6),
              Expanded(
                flex: 2,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(_fotoTerakhir!, fit: BoxFit.cover),
                ),
              ),
            ],
            if (_pos != null) ...[
              const SizedBox(height: 6),
              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(_pos!.latitude, _pos!.longitude),
                      initialZoom: 16,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'id.kamgps.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(_pos!.latitude, _pos!.longitude),
                            width: 40,
                            height: 40,
                            child: const Icon(
                              Icons.location_pin,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
