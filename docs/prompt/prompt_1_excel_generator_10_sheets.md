# Prompt 1: Generator Excel 10 Sheet (Standalone Python + Aman Privasi)

Gunakan prompt ini jika ingin membuat atau memperbarui generator file Excel utama (`.xlsx`) berbasis Python yang terstruktur rapi dan aman dari kebocoran data pribadi.

---

```text
Buatkan skrip Python standalone (`generate_pegawai_client.py`) menggunakan `xlsxwriter` dan `openpyxl` dengan referensi gaya visual `generate_monitoring_esp.py` (banner judul `#1F4E78`, subtitle, header tabel `#1F4E78`, `Table Style Medium 2`, freeze panes, rumus `No.` otomatis, dan format teks `@` untuk nomor telepon).

Ketentuan:
1. Path output utama dibaca dari file `.env` (`EXCEL_MAIN_PATH=...`) atau environment variable, bukan hardcoded path pribadi di kode yang di-commit.
2. Buat 10 sheet sesuai 10 modul pencarian di `lib/services/excel_export_service.dart` (`PEGAWAI_CLIENT`, `2_KARYAWAN_PT`, `3_INSTRUKTUR`, `4_DECISION_MAKER`, `5_PERUSAHAAN`, `6_SUPPLIER_VENDOR`, `7_PRODUK_ALAT`, `8_HOTEL_VENUE`, `9_TRAINING_SERTIFIKASI`, `10_TENDER_PROYEK`).
3. Setiap sheet berisi 1 Excel Table (`tblPegawaiClient`, `tblModul2`..`tblModul10`) dengan kapasitas 500+ baris siap pakai.
4. Jika file Excel tujuan sudah ada dan berisi data, baca dulu baris yang sudah ada lalu pertahankan seluruh datanya saat workbook di-generate ulang (tidak boleh menimpa/menghapus data lama).
5. Pastikan `*.xlsx`, `.env`, dan file data pribadi masuk ke `.gitignore`.
6. Jalankan skripnya dan verifikasi jumlah sheet serta header kolomnya.
```
