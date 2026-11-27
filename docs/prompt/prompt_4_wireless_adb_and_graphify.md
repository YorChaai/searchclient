# Prompt 4: Build Web & APK, Wireless Debugging ADB, Git Aman & Update Graphify

Gunakan prompt ini untuk rilis ke Web lokal & HP lewat Wireless Debugging, mengamankan repository Git, dan membangun/memperbarui Graphify.

---

```text
Lakukan rilis aplikasi dan sinkronisasi Graphify dengan langkah berikut:

1. Akses Jaringan Android & Fallback LAN (`android/app/src/main/AndroidManifest.xml` & `lib/services/excel_http_io.dart`):
   - Pastikan izin `INTERNET` dan `android:usesCleartextTraffic="true"` aktif di `AndroidManifest.xml`.
   - Di `excel_http_io.dart`, coba `http://localhost:8080` (untuk `adb reverse`) lalu fallback ke `--dart-define=EXCEL_API_URL=http://<IP_PC>:8080` (untuk koneksi Wi-Fi LAN).

2. Build & Deploy ke Web + HP (Wireless Debugging):
   - Jalankan `flutter analyze` dan `flutter test`.
   - Jalankan `flutter build web` dan pastikan `excel_local_server.py 8080` aktif.
   - Jalankan `flutter build apk --release --dart-define=EXCEL_API_URL=http://<IP_PC>:8080`.
   - Hubungkan HP lewat `adb connect <IP_HP>:<PORT>`, aktifkan `adb -s <IP_HP>:<PORT> reverse tcp:8080 tcp:8080`, install dengan `adb -s <IP_HP>:<PORT> install -r "build/app/outputs/flutter-apk/app-release.apk"`, lalu buka aplikasinya.

3. Keamanan Git (Tanpa Data Pribadi / Excel):
   - Pastikan `.gitignore` mengecualikan `*.xlsx`, `*.xls`, `*.csv`, `*.tsv`, `.env`, `*.env`, `*.jks`, `*.keystore`, `/graphify-out/`, dan skrip lokal yang berisi data pribadi.
   - Cek tidak ada URL SharePoint/OneDrive pribadi atau data asli orang di kode/test sebelum `git commit` dan `git push`.

4. Build / Update Graphify (`graphify-out/`):
   - Jalankan deteksi file proyek (kecualikan `build/`, `.dart_tool/`, `ios/`, `windows/`, `android/`, `web/`, dan file sensitif), ekstraksi AST + semantik dokumen, clustering komunitas, serta generate `graphify-out/graph.json`, `graphify-out/GRAPH_REPORT.md`, dan `graphify-out/graph.html`.
   - Setiap selesai mengubah kode, jalankan update Graphify kembali agar graf arsitektur tetap sinkron.
```
