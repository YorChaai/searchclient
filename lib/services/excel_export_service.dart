import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'table_parser_service.dart';

class ExcelModuleSchema {
  const ExcelModuleSchema({
    required this.number,
    required this.sheetName,
    required this.titleId,
    required this.titleEn,
    required this.headers,
    required this.columnAliases,
    required this.urlKeyIndices,
    required this.fallbackKeyIndices,
    required this.filterableIndices,
    required this.distinctiveAliases,
  });

  final int number;
  final String sheetName;
  final String titleId;
  final String titleEn;
  final List<String> headers;
  final List<List<String>> columnAliases;
  final List<int> urlKeyIndices;
  final List<int> fallbackKeyIndices;
  final List<int> filterableIndices;
  final Set<String> distinctiveAliases;

  String label(bool isId) => isId ? titleId : titleEn;
}

class MergeSummary {
  const MergeSummary({
    required this.mergedRows,
    required this.addedCount,
    required this.updatedCount,
    required this.skippedCount,
  });

  final List<List<String>> mergedRows;
  final int addedCount;
  final int updatedCount;
  final int skippedCount;
}

class ModulePrediction {
  const ModulePrediction({
    required this.moduleNumber,
    required this.matchedColumns,
    required this.totalInputColumns,
  });

  final int moduleNumber;
  final int matchedColumns;
  final int totalInputColumns;
}

class ExcelExportService {
  static const List<ExcelModuleSchema> modules = [
    // 1. People & Professional Search
    ExcelModuleSchema(
      number: 1,
      sheetName: 'PEGAWAI_CLIENT',
      titleId: '1. Profesional & Pegawai Client',
      titleEn: '1. People & Professional Search',
      headers: [
        'No.',
        'Perusahaan',
        'Nama Peserta',
        'Posisi',
        'Keahlian',
        'Pengalaman',
        'Lokasi',
        'Nomor Telepon / WA',
        'Email',
        'LinkedIn URL',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['company', 'perusahaan'],
        ['name', 'nama', 'nama peserta'],
        ['profession', 'profesi', 'position', 'posisi', 'jabatan'],
        ['expertise', 'keahlian', 'skill', 'expertise / skill'],
        ['experience', 'pengalaman'],
        ['location', 'lokasi'],
        ['phone', 'telp', 'nomor telepon', 'nomor telepon / wa'],
        ['email'],
        ['linkedin', 'linkedin url'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [9],
      fallbackKeyIndices: [2, 1],
      filterableIndices: [1, 3, 6],
      distinctiveAliases: {'profession', 'profesi', 'phone', 'email', 'nama peserta'},
    ),

    // 2. Company Employee Search
    ExcelModuleSchema(
      number: 2,
      sheetName: '2_KARYAWAN_PT',
      titleId: '2. Karyawan Perusahaan',
      titleEn: '2. Company Employee Search',
      headers: [
        'No.',
        'Perusahaan',
        'Nama',
        'Jabatan',
        'Departemen',
        'Lokasi',
        'Status Kerja',
        'LinkedIn URL',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['company', 'perusahaan'],
        ['name', 'nama'],
        ['position', 'jabatan', 'posisi'],
        ['department', 'departemen'],
        ['location', 'lokasi'],
        ['employment status', 'status kerja'],
        ['linkedin', 'linkedin url'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [7],
      fallbackKeyIndices: [2, 1],
      filterableIndices: [1, 3, 4, 6],
      distinctiveAliases: {'employment status', 'status kerja'},
    ),

    // 3. Instructor, Trainer & Expert Search
    ExcelModuleSchema(
      number: 3,
      sheetName: '3_INSTRUKTUR',
      titleId: '3. Instruktur, Trainer & Ahli',
      titleEn: '3. Instructor, Trainer & Expert',
      headers: [
        'No.',
        'Nama',
        'Keahlian',
        'Topik Training',
        'Jabatan',
        'Perusahaan',
        'Pengalaman Training',
        'Sertifikasi',
        'Lokasi',
        'LinkedIn URL',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['name', 'nama'],
        ['expertise', 'keahlian'],
        ['training subject', 'topik training'],
        ['position', 'jabatan', 'posisi'],
        ['company', 'perusahaan'],
        ['training experience', 'pengalaman training'],
        ['certification', 'sertifikasi'],
        ['location', 'lokasi'],
        ['linkedin', 'linkedin url'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [9],
      fallbackKeyIndices: [1, 5],
      filterableIndices: [5, 3, 7, 8],
      distinctiveAliases: {'training subject', 'topik training', 'training experience', 'certification'},
    ),

    // 4. Client & Decision Maker Search
    ExcelModuleSchema(
      number: 4,
      sheetName: '4_DECISION_MAKER',
      titleId: '4. Klien & Decision Maker',
      titleEn: '4. Client & Decision Maker',
      headers: [
        'No.',
        'Perusahaan',
        'Nama',
        'Jabatan',
        'Departemen',
        'Relevansi Bisnis',
        'Lokasi',
        'Kontak Bisnis',
        'LinkedIn URL',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['company', 'perusahaan'],
        ['name', 'nama'],
        ['position', 'jabatan', 'posisi'],
        ['department', 'departemen'],
        ['business relevance', 'relevansi bisnis'],
        ['location', 'lokasi'],
        ['public business contact', 'kontak bisnis'],
        ['linkedin', 'linkedin url'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [8],
      fallbackKeyIndices: [2, 1],
      filterableIndices: [1, 3, 4, 6],
      distinctiveAliases: {'business relevance', 'relevansi bisnis', 'public business contact'},
    ),

    // 5. Company Discovery & Industry Mapping
    ExcelModuleSchema(
      number: 5,
      sheetName: '5_PERUSAHAAN',
      titleId: '5. Pemetaan Perusahaan & Industri',
      titleEn: '5. Company Discovery & Industry',
      headers: [
        'No.',
        'Perusahaan',
        'Industri',
        'Deskripsi Bisnis',
        'Lokasi',
        'Sektor Bisnis',
        'Website',
        'LinkedIn Company Page',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['company', 'perusahaan'],
        ['industry', 'industri'],
        ['business description', 'deskripsi bisnis'],
        ['location', 'lokasi'],
        ['business sector', 'sektor bisnis'],
        ['website'],
        ['linkedin company page'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [7, 6],
      fallbackKeyIndices: [1],
      filterableIndices: [2, 5, 4],
      distinctiveAliases: {'business description', 'business sector', 'linkedin company page'},
    ),

    // 6. Supplier, Vendor & Service Provider
    ExcelModuleSchema(
      number: 6,
      sheetName: '6_SUPPLIER_VENDOR',
      titleId: '6. Supplier, Vendor & Penyedia Jasa',
      titleEn: '6. Supplier, Vendor & Service Provider',
      headers: [
        'No.',
        'Vendor',
        'Tipe Supplier',
        'Produk / Jasa',
        'Spesifikasi',
        'Harga',
        'Lokasi',
        'Website',
        'Kontak Bisnis',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['vendor'],
        ['supplier type', 'tipe supplier'],
        ['product / service', 'produk / jasa'],
        ['specification', 'spesifikasi'],
        ['price', 'harga'],
        ['location', 'lokasi'],
        ['website'],
        ['business contact', 'kontak bisnis'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [7],
      fallbackKeyIndices: [1, 3],
      filterableIndices: [2, 6],
      distinctiveAliases: {'vendor', 'supplier type', 'product / service'},
    ),

    // 7. Product & Equipment Search
    ExcelModuleSchema(
      number: 7,
      sheetName: '7_PRODUK_ALAT',
      titleId: '7. Produk & Peralatan',
      titleEn: '7. Product & Equipment Search',
      headers: [
        'No.',
        'Produk',
        'Merek',
        'Model',
        'Spesifikasi',
        'Harga',
        'Penjual / Merchant',
        'Lokasi',
        'Link Produk',
        'Alternatif',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['product', 'produk'],
        ['brand', 'merek'],
        ['model'],
        ['specification', 'spesifikasi'],
        ['price', 'harga'],
        ['merchant', 'penjual / merchant'],
        ['location', 'lokasi'],
        ['product link', 'link produk'],
        ['alternative', 'alternatif'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [8],
      fallbackKeyIndices: [1, 2, 3, 6],
      filterableIndices: [2, 6, 7],
      distinctiveAliases: {'brand', 'model', 'merchant', 'product link', 'alternative'},
    ),

    // 8. Hotel, Venue & Event Location
    ExcelModuleSchema(
      number: 8,
      sheetName: '8_HOTEL_VENUE',
      titleId: '8. Hotel, Venue & Lokasi Acara',
      titleEn: '8. Hotel, Venue & Event Location',
      headers: [
        'No.',
        'Hotel / Venue',
        'Lokasi',
        'Kapasitas',
        'Paket',
        'Harga',
        'Fasilitas',
        'Akomodasi',
        'Website',
        'Kontak',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['hotel / venue', 'hotel', 'venue'],
        ['location', 'lokasi'],
        ['capacity', 'kapasitas'],
        ['package', 'paket'],
        ['price', 'harga'],
        ['facilities', 'fasilitas'],
        ['accommodation', 'akomodasi'],
        ['website'],
        ['contact', 'kontak'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [8],
      fallbackKeyIndices: [1, 2],
      filterableIndices: [2, 7],
      distinctiveAliases: {'hotel / venue', 'capacity', 'package', 'facilities', 'accommodation'},
    ),

    // 9. Training, Certification & Regulation
    ExcelModuleSchema(
      number: 9,
      sheetName: '9_TRAINING_SERTIFIKASI',
      titleId: '9. Training, Sertifikasi & Regulasi',
      titleEn: '9. Training, Certification & Regulation',
      headers: [
        'No.',
        'Training',
        'Penyedia / Provider',
        'Lembaga Sertifikasi',
        'Skema',
        'Persyaratan',
        'Durasi',
        'Jadwal',
        'Harga',
        'Regulasi / Standar',
        'Website',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['training'],
        ['provider', 'penyedia / provider'],
        ['certification body', 'lembaga sertifikasi'],
        ['scheme', 'skema'],
        ['requirements', 'persyaratan'],
        ['duration', 'durasi'],
        ['schedule', 'jadwal'],
        ['price', 'harga'],
        ['regulation / standard', 'regulasi / standar'],
        ['website'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [],
      fallbackKeyIndices: [1, 2, 4],
      filterableIndices: [2, 3],
      distinctiveAliases: {'provider', 'certification body', 'scheme', 'duration', 'regulation / standard'},
    ),

    // 10. Business Opportunity & Tender
    ExcelModuleSchema(
      number: 10,
      sheetName: '10_TENDER_PROYEK',
      titleId: '10. Peluang Bisnis, Tender & Proyek',
      titleEn: '10. Business Opportunity & Tender',
      headers: [
        'No.',
        'Peluang / Tender',
        'Perusahaan',
        'Jenis Peluang',
        'Industri',
        'Lokasi',
        'Status',
        'Deadline',
        'Persyaratan',
        'Link Resmi',
        'Source URL',
      ],
      columnAliases: [
        ['no', 'no.'],
        ['opportunity', 'peluang / tender'],
        ['company', 'perusahaan'],
        ['type', 'jenis peluang'],
        ['industry', 'industri'],
        ['location', 'lokasi'],
        ['status'],
        ['deadline'],
        ['requirements', 'persyaratan'],
        ['official link', 'link resmi'],
        ['source', 'source url'],
      ],
      urlKeyIndices: [9],
      fallbackKeyIndices: [1, 2],
      filterableIndices: [2, 3, 6, 5],
      distinctiveAliases: {'opportunity', 'deadline', 'official link'},
    ),
  ];

  static List<String> get karyawanHeaders => modules.first.headers;

  static ExcelModuleSchema schemaFor(int moduleNumber) {
    return modules.firstWhere(
      (m) => m.number == moduleNumber,
      orElse: () => modules.first,
    );
  }

  /// Auto-predicts which module (1..10) a parsed ChatGPT table belongs to
  /// based on header overlap and distinctive column names.
  static ModulePrediction predictModule(ParsedTable table) {
    if (table.headers.isEmpty) {
      return const ModulePrediction(
        moduleNumber: 1,
        matchedColumns: 0,
        totalInputColumns: 0,
      );
    }

    final normHeaders = table.headers
        .map((h) => h.trim().toLowerCase())
        .where((h) => h.isNotEmpty && h != 'no' && h != 'no.')
        .toList();

    var bestModule = 1;
    var bestScore = -1;
    var bestMatched = 0;

    for (final mod in modules) {
      var matched = 0;
      var distinctiveHits = 0;
      for (final h in normHeaders) {
        final matchesAnyCol = mod.columnAliases
            .skip(1)
            .any((aliases) => aliases.contains(h));
        if (matchesAnyCol) matched++;
        if (mod.distinctiveAliases.contains(h)) distinctiveHits++;
      }
      // Weight distinctive columns heavily so e.g. Module 5 or Module 2
      // cleanly beats Module 1 when shared columns (Name, Company, Location) exist.
      final score = (matched * 10) + (distinctiveHits * 25) -
          (mod.headers.length - 1 - matched).abs();
      if (score > bestScore) {
        bestScore = score;
        bestModule = mod.number;
        bestMatched = matched;
      }
    }

    return ModulePrediction(
      moduleNumber: bestModule,
      matchedColumns: bestMatched,
      totalInputColumns: normHeaders.length,
    );
  }

  static List<List<String>> mapToModuleRows(
    ParsedTable table,
    int moduleNumber,
  ) {
    final mod = schemaFor(moduleNumber);
    final colIndices = mod.columnAliases
        .map((aliases) => _findCol(table.headers, aliases))
        .toList();

    final rows = <List<String>>[];
    for (var r = 0; r < table.rows.length; r++) {
      final row = table.rows[r];
      String pick(int idx) =>
          (idx >= 0 && idx < row.length && row[idx].trim() != '-')
              ? row[idx].trim()
              : '';

      final mapped = <String>['${r + 1}'];
      for (var c = 1; c < colIndices.length; c++) {
        mapped.add(pick(colIndices[c]));
      }
      if (mapped.skip(1).any((v) => v.isNotEmpty)) {
        rows.add(mapped);
      }
    }
    return rows;
  }

  static List<List<String>> mapToKaryawanRows(ParsedTable table) =>
      mapToModuleRows(table, 1);

  static bool _isPlaceholderValue(String v) {
    final s = v.trim().toLowerCase();
    return s.isEmpty ||
        s == '-' ||
        s == 'not publicly listed' ||
        s == 'needs verification' ||
        s == 'request quote' ||
        s == 'n/a' ||
        s == 'tidak tersedia';
  }

  static String normalizeUrlKey(String raw) {
    var s = raw.trim().toLowerCase();
    if (_isPlaceholderValue(s)) return '';
    s = s.replaceFirst(RegExp(r'^https?://'), '');
    s = s.replaceFirst(RegExp(r'^www\.'), '');
    // Normalize regional LinkedIn subdomains (e.g. id.linkedin.com -> linkedin.com)
    s = s.replaceFirst(RegExp(r'^[a-z]{2,3}\.linkedin\.com/'), 'linkedin.com/');
    final qIdx = s.indexOf('?');
    if (qIdx != -1) s = s.substring(0, qIdx);
    final hIdx = s.indexOf('#');
    if (hIdx != -1) s = s.substring(0, hIdx);
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return s.trim();
  }

  static String _normalizeTextKey(String raw) {
    final s = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return _isPlaceholderValue(s) ? '' : s;
  }

  /// Merges [incoming] mapped rows into [existing] rows for [moduleNumber]:
  /// - Matches duplicates by normalized URL (LinkedIn/Website/Official Link)
  ///   or fallback text composite key (e.g. Name + Company).
  /// - Fills empty/placeholder cells on existing rows when incoming has real data.
  static MergeSummary mergeModuleRows(
    List<List<String>> existing,
    List<List<String>> incoming,
    int moduleNumber,
  ) {
    final mod = schemaFor(moduleNumber);
    final colCount = mod.headers.length;

    List<String> padRow(List<String> r) {
      if (r.length >= colCount) return List<String>.from(r.take(colCount));
      return [...r, ...List.filled(colCount - r.length, '')];
    }

    final merged = existing.map(padRow).toList();
    var added = 0;
    var updated = 0;
    var skipped = 0;

    String? rowUrlKey(List<String> row) {
      for (final idx in mod.urlKeyIndices) {
        if (idx < row.length) {
          final k = normalizeUrlKey(row[idx]);
          if (k.isNotEmpty) return 'url:$idx:$k';
        }
      }
      return null;
    }

    String? rowFallbackKey(List<String> row) {
      if (mod.fallbackKeyIndices.isEmpty) return null;
      final parts = <String>[];
      for (final idx in mod.fallbackKeyIndices) {
        final v = idx < row.length ? _normalizeTextKey(row[idx]) : '';
        parts.add(v);
      }
      if (parts.first.isEmpty) return null;
      return 'txt:${parts.join('|')}';
    }

    for (final rawInc in incoming) {
      final inc = padRow(rawInc);
      final incUrl = rowUrlKey(inc);
      final incTxt = rowFallbackKey(inc);

      var matchIdx = -1;
      for (var i = 0; i < merged.length; i++) {
        final ex = merged[i];
        final exUrl = rowUrlKey(ex);
        if (incUrl != null && exUrl != null && incUrl == exUrl) {
          matchIdx = i;
          break;
        }
        // Fallback composite key when at least one side lacks a URL
        if ((incUrl == null || exUrl == null) && incTxt != null) {
          if (rowFallbackKey(ex) == incTxt) {
            matchIdx = i;
            break;
          }
        }
      }

      if (matchIdx == -1) {
        merged.add(inc);
        added++;
      } else {
        final target = merged[matchIdx];
        var changed = false;
        for (var c = 1; c < colCount; c++) {
          if (_isPlaceholderValue(target[c]) && !_isPlaceholderValue(inc[c])) {
            target[c] = inc[c];
            changed = true;
          }
        }
        if (changed) {
          updated++;
        } else {
          skipped++;
        }
      }
    }

    for (var i = 0; i < merged.length; i++) {
      merged[i][0] = '${i + 1}';
    }

    return MergeSummary(
      mergedRows: merged,
      addedCount: added,
      updatedCount: updated,
      skippedCount: skipped,
    );
  }

  /// Builds a single-sheet `.xlsx` workbook for the chosen [moduleNumber].
  static Uint8List buildWorkbook(ParsedTable table, {int moduleNumber = 1}) {
    final mod = schemaFor(moduleNumber);
    final excel = Excel.createExcel();
    final sheetName = mod.sheetName;

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != sheetName) {
      excel.rename(defaultSheet, sheetName);
    }

    final ws = excel[sheetName];
    final headerStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#1565C0'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );

    for (var c = 0; c < mod.headers.length; c++) {
      final cell = ws.cell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0),
      );
      cell.value = TextCellValue(mod.headers[c]);
      cell.cellStyle = headerStyle;
      ws.setColumnWidth(c, c == 0 ? 7.0 : 28.0);
    }

    final mappedRows = mapToModuleRows(table, moduleNumber);
    for (var r = 0; r < mappedRows.length; r++) {
      final values = mappedRows[r];
      for (var c = 0; c < values.length; c++) {
        ws
            .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r + 1))
            .value = TextCellValue(values[c]);
      }
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  static int _findCol(List<String> headers, List<String> candidates) {
    for (var i = 0; i < headers.length; i++) {
      final h = headers[i].trim().toLowerCase();
      if (candidates.contains(h)) return i;
    }
    return -1;
  }
}
