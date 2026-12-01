# KamGPS — Kamera + GPS + Riwayat JSON + Upload + Peta Mini

Aplikasi Flutter lengkap dengan ikon kustom, nama APK `KamGPS.apk`, halaman riwayat foto, tampilan raw `riwayat_foto.json`, dan peta mini OpenStreetMap.

## Fitur Utama
1. **Kamera & GPS Geotagging**: Mengambil foto beserta koordinat latitude, longitude, akurasi meter, dan timestamp ISO-8601.
2. **Halaman Riwayat (`RiwayatPage`)**:
   - Daftar foto tersimpan lengkap dengan thumbnail, koordinat, dan status upload.
   - Detail foto + peta mini lokasi pengambilan foto.
   - Mode **Raw JSON** (`riwayat_foto.json`) dengan tombol **Salin JSON**.
   - Upload ulang per item atau hapus item.
3. **Custom App Name & Icon**: Menggunakan ikon kamera + pin GPS (`assets/icon/app_icon.png`) yang otomatis dipasang ke Android lewat `flutter_launcher_icons` saat build di GitHub Actions.

## Cara Build APK di GitHub
1. Buat repository baru di GitHub dan unggah seluruh isi folder ini ke branch `main`.
2. Buka tab **Actions** dan pilih **Build KamGPS Android APK** -> **Run workflow**.
3. Unduh artifact **`KamGPS-Android-APK`** yang berisi file **`KamGPS.apk`**.
