class ParsedTable {
  const ParsedTable({
    required this.headers,
    required this.rows,
  });

  final List<String> headers;
  final List<List<String>> rows;

  bool get isEmpty => headers.isEmpty || rows.isEmpty;

  /// Formats rows as Tab-Separated Values (without header or with header)
  /// so pasting directly into Google Sheets / Excel fills each cell cleanly.
  String toTsv({bool includeHeader = false}) {
    final lines = <String>[];
    String sanitize(String cell) =>
        cell.replaceAll('\t', ' ').replaceAll(RegExp(r'\r?\n'), ' ').trim();
    if (includeHeader) {
      lines.add(headers.map(sanitize).join('\t'));
    }
    for (final row in rows) {
      lines.add(row.map(sanitize).join('\t'));
    }
    return lines.join('\n');
  }
}

class TableParserService {
  static final RegExp _mdLinkRegex = RegExp(r'\[([^\]]*)\]\((https?://[^)\s]+)\)');
  static final RegExp _utmRegex = RegExp(r'([?&])utm_source=[^&\s]+&?');

  static const Set<String> _knownHeaders = {
    'no',
    'no.',
    'name',
    'nama',
    'nama peserta',
    'profession',
    'profesi',
    'position',
    'posisi',
    'jabatan',
    'expertise',
    'keahlian',
    'company',
    'perusahaan',
    'department',
    'departemen',
    'experience',
    'pengalaman',
    'location',
    'lokasi',
    'linkedin',
    'linkedin url',
    'phone',
    'telp',
    'nomor telepon',
    'nomor telepon / wa',
    'email',
    'source',
    'source url',
    'employment status',
    'training subject',
    'certification',
    'business relevance',
    'public business contact',
    'industry',
    'industri',
    'business description',
    'deskripsi bisnis',
    'business sector',
    'sektor bisnis',
    'website',
    'linkedin company page',
    'vendor',
    'supplier type',
    'tipe supplier',
    'product / service',
    'produk / jasa',
    'specification',
    'spesifikasi',
    'price',
    'harga',
    'business contact',
    'kontak bisnis',
    'product',
    'produk',
    'brand',
    'merek',
    'model',
    'merchant',
    'penjual / merchant',
    'product link',
    'link produk',
    'alternative',
    'alternatif',
    'hotel / venue',
    'capacity',
    'kapasitas',
    'package',
    'paket',
    'facilities',
    'fasilitas',
    'accommodation',
    'akomodasi',
    'contact',
    'kontak',
    'training',
    'training experience',
    'pengalaman training',
    'provider',
    'penyedia / provider',
    'certification body',
    'lembaga sertifikasi',
    'scheme',
    'skema',
    'requirements',
    'persyaratan',
    'duration',
    'durasi',
    'schedule',
    'jadwal',
    'regulation / standard',
    'regulasi / standar',
    'opportunity',
    'peluang / tender',
    'type',
    'jenis peluang',
    'status',
    'status kerja',
    'deadline',
    'official link',
    'link resmi',
  };

  static String cleanCell(String raw) {
    var text = raw.trim();
    text = text.replaceAllMapped(_mdLinkRegex, (m) {
      final url = m.group(2) ?? '';
      return _stripUtm(url);
    });
    text = _stripUtm(text);
    return text.trim();
  }

  static String _stripUtm(String url) {
    if (!url.contains('utm_source=')) return url;
    var cleaned = url.replaceAllMapped(_utmRegex, (m) => m.group(1) ?? '');
    cleaned = cleaned.replaceAll('?&', '?');
    if (cleaned.endsWith('?') || cleaned.endsWith('&')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    return cleaned;
  }

  static ParsedTable parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const ParsedTable(headers: [], rows: []);
    }

    // 1. Try Markdown pipe table
    final md = _tryParseMarkdownTable(trimmed);
    if (!md.isEmpty) return md;

    // 2. Try Tab-separated table
    final tsv = _tryParseTsvTable(trimmed);
    if (!tsv.isEmpty) return tsv;

    // 3. Try line-by-line browser-copied table (e.g., ChatGPT web table copy)
    return _tryParseLineByLineTable(trimmed);
  }

  static ParsedTable _tryParseMarkdownTable(String input) {
    final lines = input
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.contains('|'))
        .toList();
    if (lines.length < 2) {
      return const ParsedTable(headers: [], rows: []);
    }

    final parsedLines = <List<String>>[];
    for (final line in lines) {
      var s = line;
      if (s.startsWith('|')) s = s.substring(1);
      if (s.endsWith('|')) s = s.substring(0, s.length - 1);
      final cells = s.split('|').map(cleanCell).toList();
      final isSeparator = cells.every(
        (c) => RegExp(r'^:?-{2,}:?$').hasMatch(c.replaceAll(' ', '')),
      );
      if (!isSeparator && cells.isNotEmpty) {
        parsedLines.add(cells);
      }
    }

    if (parsedLines.length < 2) {
      return const ParsedTable(headers: [], rows: []);
    }

    final headers = parsedLines.first;
    final colCount = headers.length;
    final rows = <List<String>>[];
    for (final row in parsedLines.skip(1)) {
      if (row.length == colCount) {
        rows.add(row);
      } else if (row.length > colCount) {
        rows.add(row.sublist(0, colCount));
      } else {
        rows.add([...row, ...List.filled(colCount - row.length, '')]);
      }
    }
    return ParsedTable(headers: headers, rows: rows);
  }

  static ParsedTable _tryParseTsvTable(String input) {
    final lines = input
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trimRight())
        .where((l) => l.contains('\t'))
        .toList();
    if (lines.length < 2) {
      return const ParsedTable(headers: [], rows: []);
    }
    final headers = lines.first.split('\t').map(cleanCell).toList();
    final colCount = headers.length;
    final rows = lines.skip(1).map((line) {
      final cells = line.split('\t').map(cleanCell).toList();
      if (cells.length >= colCount) return cells.sublist(0, colCount);
      return [...cells, ...List.filled(colCount - cells.length, '')];
    }).toList();
    return ParsedTable(headers: headers, rows: rows);
  }

  static ParsedTable _tryParseLineByLineTable(String input) {
    final lines = input
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // Find start of header sequence (consecutive lines matching known headers)
    var headerStart = -1;
    var headerEnd = -1;
    for (var i = 0; i < lines.length; i++) {
      if (_isHeaderToken(lines[i])) {
        var j = i;
        while (j < lines.length && _isHeaderToken(lines[j])) {
          j++;
        }
        if (j - i >= 4) {
          headerStart = i;
          headerEnd = j;
          break;
        }
      }
    }

    if (headerStart == -1) {
      return const ParsedTable(headers: [], rows: []);
    }

    final headers = lines.sublist(headerStart, headerEnd);
    final colCount = headers.length;
    final dataLines = lines.sublist(headerEnd);

    final rows = <List<String>>[];
    for (var i = 0; i + colCount <= dataLines.length; i += colCount) {
      final chunk = dataLines.sublist(i, i + colCount);
      // Stop if we hit ChatGPT's trailing prose/notes
      final firstLower = chunk.first.toLowerCase();
      if (firstLower.startsWith('no additional verified') ||
          firstLower.startsWith('tidak ada hasil') ||
          firstLower.startsWith('verification note:') ||
          firstLower.startsWith('catatan verifikasi:') ||
          firstLower.startsWith('if you want,')) {
        break;
      }
      rows.add(chunk.map(cleanCell).toList());
    }

    return ParsedTable(headers: headers, rows: rows);
  }

  static bool _isHeaderToken(String line) {
    final norm = line.trim().toLowerCase();
    return _knownHeaders.contains(norm);
  }
}
