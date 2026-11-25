import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'table_parser_service.dart';

class ExcelExportService {
  static const List<String> karyawanHeaders = [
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
  ];

  static List<List<String>> mapToKaryawanRows(ParsedTable table) {
    final idxCompany = _findCol(table.headers, ['company', 'perusahaan']);
    final idxName = _findCol(table.headers, ['name', 'nama', 'nama peserta']);
    final idxRole = _findCol(
      table.headers,
      ['profession', 'profesi', 'position', 'posisi', 'jabatan'],
    );
    final idxExpertise = _findCol(
      table.headers,
      ['expertise', 'keahlian', 'skill', 'expertise / skill'],
    );
    final idxExperience = _findCol(
      table.headers,
      ['experience', 'pengalaman'],
    );
    final idxLocation = _findCol(
      table.headers,
      ['location', 'lokasi'],
    );
    final idxPhone = _findCol(
      table.headers,
      ['phone', 'telp', 'nomor telepon', 'nomor telepon / wa'],
    );
    final idxEmail = _findCol(table.headers, ['email']);
    final idxLinkedIn = _findCol(
      table.headers,
      ['linkedin', 'linkedin url'],
    );
    final idxSource = _findCol(
      table.headers,
      ['source', 'source url'],
    );

    final rows = <List<String>>[];
    for (var r = 0; r < table.rows.length; r++) {
      final row = table.rows[r];
      String pick(int idx) =>
          (idx >= 0 && idx < row.length && row[idx] != '-') ? row[idx] : '';

      rows.add([
        '${r + 1}',
        pick(idxCompany),
        pick(idxName),
        pick(idxRole),
        pick(idxExpertise),
        pick(idxExperience),
        pick(idxLocation),
        pick(idxPhone),
        pick(idxEmail),
        pick(idxLinkedIn),
        pick(idxSource),
      ]);
    }
    return rows;
  }

  /// Builds a single-sheet `.xlsx` workbook matching the `DATA_KARYAWAN`
  /// sheet structure with full research columns.
  static Uint8List buildWorkbook(ParsedTable table) {
    final excel = Excel.createExcel();
    const sheetKaryawan = 'DATA_KARYAWAN';

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != sheetKaryawan) {
      excel.rename(defaultSheet, sheetKaryawan);
    }

    final wsKar = excel[sheetKaryawan];

    final headerStyle = CellStyle(
      backgroundColorHex: ExcelColor.fromHexString('#1565C0'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );

    const widths = [
      7.0,
      28.0,
      28.0,
      24.0,
      34.0,
      26.0,
      24.0,
      20.0,
      28.0,
      40.0,
      40.0,
    ];
    for (var c = 0; c < karyawanHeaders.length; c++) {
      final cell = wsKar.cell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0),
      );
      cell.value = TextCellValue(karyawanHeaders[c]);
      cell.cellStyle = headerStyle;
      wsKar.setColumnWidth(c, widths[c]);
    }

    final mappedRows = mapToKaryawanRows(table);
    for (var r = 0; r < mappedRows.length; r++) {
      final values = mappedRows[r];
      for (var c = 0; c < values.length; c++) {
        wsKar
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
