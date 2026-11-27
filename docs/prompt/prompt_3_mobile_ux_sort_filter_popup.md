# Prompt 3: UI Ringkas, Pop-up Sort & Filter Dinamis, Persistence & Copy-Paste

Gunakan prompt ini untuk merapikan tampilan tabel Excel agar muat di layar HP, menambahkan pop-up Sort & Filter yang persisten, serta memastikan tabel bisa di-copy-paste.

---

```text
Perbaiki UX halaman Data Excel di `lib/screens/export_excel_tab.dart` dan `lib/l10n/app_strings.dart`:

1. Copy-Paste Tabel Preview:
   - Bungkus area preview tabel (`DataTable` beserta header dan ringkasannya) dengan `SelectionArea` agar teks judul, nama kolom, dan isi sel bisa langsung diblok dan di-copy-paste di Web maupun HP.

2. Ringkas Kontrol Atas (1 Tombol Gabungan `Sort & Filter`):
   - Hilangkan deretan dropdown Sort & Filter yang memenuhi layar. Sisakan hanya dropdown `Pilih Sheet / Modul (1–10)` (default Modul 1), kotak `Cari`, dan 1 tombol `Sort & Filter` (dengan indikator jumlah pengaturan aktif + chip ringkas yang bisa dihapus satu per satu).

3. Pop-up `Sort & Filter`:
   - Saat tombol `Sort & Filter` ditekan, buka dialog dengan 2 pilihan di atas: `Sort` dan `Filter`.
   - Default tab yang terbuka pertama kali adalah `Sort` (isi: `Urutkan Kolom`, toggle `A → Z / Z → A`, dan `Prioritas Paling Atas` untuk menaikkan baris dengan kata kunci tertentu ke paling atas).
   - Pada tab `Filter`, tampilkan filter yang hanya ditambahkan oleh user melalui tombol `+ Tambah Filter` (pilih kolom + pilih nilai, bisa tambah 1, 2, atau lebih, dan hapus per baris).

4. Simpan Pengaturan Otomatis (`SharedPreferences`):
   - Simpan setelan `sortColIndex`, `sortAsc`, `pinTop`, dan `filters` per modul ke `SharedPreferences` (`excel_view_prefs_v1`), lalu muat ulang otomatis saat aplikasi dibuka kembali atau saat berpindah modul.

5. Verifikasi dengan `flutter analyze` dan `flutter test`.
```
