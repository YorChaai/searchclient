# Prompt 2: Sinkronisasi Excel Utama, Auto-Prediksi Modul & Anti-Duplikat

Gunakan prompt ini untuk menghubungkan aplikasi Flutter (Web & Mobile) langsung ke file Excel utama di PC tanpa download file baru setiap kali import.

---

```text
Kembangkan fitur Data Excel (`lib/screens/export_excel_tab.dart`, `lib/services/excel_export_service.dart`, `lib/services/excel_sync_service.dart`, `lib/services/table_parser_service.dart`) dan server lokal Python (`excel_local_server.py` + `run_web.bat`) dengan alur berikut:

1. Server Lokal (`excel_local_server.py`):
   - Menyajikan `build/web` di port `8080` sekaligus menyediakan endpoint `GET /api/excel?module=1..10` dan `POST /api/excel/import`.
   - Membaca & menulis langsung ke file `.xlsx` di `.env` (`EXCEL_MAIN_PATH`).
   - Jika sheet tujuan belum ada di Excel, buat otomatis dengan styling & Excel Table yang sama; jika file sedang dibuka di Microsoft Excel (`PermissionError`), kembalikan pesan error HTTP 423 yang jelas agar tidak merusak file.
   - Update `run_web.bat` untuk menjalankan `excel_local_server.py 8080`.

2. Auto-Prediksi Modul (1–10) & Mapping Kolom:
   - Saat user menempel (paste) hasil tabel Markdown/TSV/line-by-line dari ChatGPT atau Gemini di tombol "Masukin Data AI", analisis nama kolomnya dan prediksi otomatis modul asalnya (1–10), misalnya kolom `Business Description` + `LinkedIn Company Page` otomatis mengarah ke Sheet 5 (`5_PERUSAHAAN`).
   - Tampilkan preview hasil mapping beserta ringkasan penggabungan (`+Data Baru`, `Duplikat Dilengkapi`, `Duplikat Dilewati`, `Total Akhir`) sebelum tombol Simpan ditekan.

3. Penggabungan Anti-Duplikat:
   - Cek duplikat berdasarkan URL unik yang sudah dinormalisasi (LinkedIn URL tanpa `utm_source`, tanpa `www.`, `id.linkedin.com` disamakan dengan `linkedin.com`, atau Website/Link Resmi), dengan fallback kunci teks (mis. Nama + Perusahaan) bila URL kosong.
   - Jika duplikat ditemukan: jangan tambah baris baru, tetapi lengkapi kolom yang sebelumnya kosong/placeholder (`-`, `Not publicly listed`) apabila data baru punya isinya (mis. No. HP atau Email).

4. Verifikasi:
   - Tambahkan unit test untuk `predictModule` dan `mergeModuleRows` di `test/widget_test.dart`.
   - Jalankan self-check Python server, `flutter analyze`, `flutter test`, dan `flutter build web`.
```
