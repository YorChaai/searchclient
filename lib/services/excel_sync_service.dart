import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'excel_http_io.dart'
    if (dart.library.js_interop) 'excel_http_web.dart' as http_impl;

class SyncSettings {
  const SyncSettings({
    this.serverUrl = '',
    this.sharepointUrl = '',
    this.username = '',
    this.passwordHash = '',
  });

  final String serverUrl;
  final String sharepointUrl;
  final String username;
  final String passwordHash;

  bool get hasCredentials =>
      username.trim().isNotEmpty && passwordHash.trim().isNotEmpty;

  Map<String, String> toHeaders() {
    if (!hasCredentials) return const {};
    return {
      'X-Sync-User': username.trim(),
      'X-Sync-Auth': passwordHash.trim(),
    };
  }

  Map<String, dynamic> toJson() => {
        'serverUrl': serverUrl,
        'sharepointUrl': sharepointUrl,
        'username': username,
        'passwordHash': passwordHash,
      };

  factory SyncSettings.fromJson(Map<String, dynamic> json) => SyncSettings(
        serverUrl: (json['serverUrl'] ?? '').toString(),
        sharepointUrl: (json['sharepointUrl'] ?? '').toString(),
        username: (json['username'] ?? '').toString(),
        passwordHash: (json['passwordHash'] ?? '').toString(),
      );
}

class ExcelSheetData {
  const ExcelSheetData({
    required this.online,
    required this.sheetExists,
    required this.sheetName,
    required this.headers,
    required this.rows,
    required this.sheetsPresent,
    this.authRequired = false,
    this.errorMessage,
  });

  final bool online;
  final bool sheetExists;
  final String sheetName;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> sheetsPresent;
  final bool authRequired;
  final String? errorMessage;
}

class ExcelImportResult {
  const ExcelImportResult({
    required this.ok,
    required this.added,
    required this.updated,
    required this.skipped,
    required this.total,
    required this.rows,
    this.authRequired = false,
    this.errorMessage,
  });

  final bool ok;
  final int added;
  final int updated;
  final int skipped;
  final int total;
  final List<List<String>> rows;
  final bool authRequired;
  final String? errorMessage;
}

class ExcelSyncService {
  static const String _settingsKey = 'excel_sync_settings_v1';

  static String get _baseUrl => http_impl.resolveApiBaseUrl();

  /// Computes a SHA-256 hex digest of `$username:$password` so raw passwords
  /// are never stored in cache or sent in plaintext.
  static String hashCredentials(String username, String password) {
    final input = utf8.encode('${username.trim()}:$password');
    return _sha256Hex(input);
  }

  static Future<SyncSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const SyncSettings();
    try {
      return SyncSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const SyncSettings();
    }
  }

  static Future<void> saveSettings(SyncSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  static Future<ExcelSheetData> fetchSheet(
    int moduleNumber, {
    SyncSettings? settings,
  }) async {
    final cfg = settings ?? await loadSettings();
    try {
      final resp = await http_impl.httpGetJson(
        '$_baseUrl/api/excel?module=$moduleNumber',
        customBaseUrl: cfg.serverUrl,
        extraHeaders: cfg.toHeaders(),
      );
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode == 401 || data['authRequired'] == true) {
        return ExcelSheetData(
          online: true,
          sheetExists: false,
          sheetName: '',
          headers: const [],
          rows: const [],
          sheetsPresent: const [],
          authRequired: true,
          errorMessage: data['error']?.toString(),
        );
      }
      if (resp.statusCode != 200 || data['ok'] != true) {
        return ExcelSheetData(
          online: true,
          sheetExists: false,
          sheetName: '',
          headers: const [],
          rows: const [],
          sheetsPresent: const [],
          errorMessage: data['error']?.toString() ?? 'HTTP ${resp.statusCode}',
        );
      }
      final headers = (data['headers'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();
      final rows = (data['rows'] as List<dynamic>? ?? const [])
          .map(
            (r) => (r as List<dynamic>).map((c) => c.toString()).toList(),
          )
          .toList();
      final present = (data['sheetsPresent'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();
      return ExcelSheetData(
        online: true,
        sheetExists: data['exists'] == true,
        sheetName: data['sheetName']?.toString() ?? '',
        headers: headers,
        rows: rows,
        sheetsPresent: present,
      );
    } catch (_) {
      return const ExcelSheetData(
        online: false,
        sheetExists: false,
        sheetName: '',
        headers: [],
        rows: [],
        sheetsPresent: [],
      );
    }
  }

  static Future<ExcelImportResult> importRows(
    int moduleNumber,
    List<List<String>> mappedRows, {
    SyncSettings? settings,
  }) async {
    final cfg = settings ?? await loadSettings();
    try {
      final payload = jsonEncode({
        'module': moduleNumber,
        'rows': mappedRows,
      });
      final resp = await http_impl.httpPostJson(
        '$_baseUrl/api/excel/import',
        payload,
        customBaseUrl: cfg.serverUrl,
        extraHeaders: cfg.toHeaders(),
      );
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode == 401 || data['authRequired'] == true) {
        return ExcelImportResult(
          ok: false,
          added: 0,
          updated: 0,
          skipped: 0,
          total: 0,
          rows: const [],
          authRequired: true,
          errorMessage: data['error']?.toString(),
        );
      }
      if (resp.statusCode != 200 || data['ok'] != true) {
        return ExcelImportResult(
          ok: false,
          added: 0,
          updated: 0,
          skipped: 0,
          total: 0,
          rows: const [],
          errorMessage: data['error']?.toString() ?? 'HTTP ${resp.statusCode}',
        );
      }
      final rows = (data['rows'] as List<dynamic>? ?? const [])
          .map(
            (r) => (r as List<dynamic>).map((c) => c.toString()).toList(),
          )
          .toList();
      return ExcelImportResult(
        ok: true,
        added: (data['added'] as num?)?.toInt() ?? 0,
        updated: (data['updated'] as num?)?.toInt() ?? 0,
        skipped: (data['skipped'] as num?)?.toInt() ?? 0,
        total: (data['total'] as num?)?.toInt() ?? rows.length,
        rows: rows,
      );
    } catch (e) {
      return ExcelImportResult(
        ok: false,
        added: 0,
        updated: 0,
        skipped: 0,
        total: 0,
        rows: const [],
        errorMessage: e.toString(),
      );
    }
  }

  static String _sha256Hex(List<int> data) {
    const k = <int>[
      0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
      0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
      0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
      0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
      0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
      0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
      0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
      0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
      0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
      0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
      0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
    ];
    final h = <int>[
      0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
      0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
    ];
    int rotr(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

    final bitLen = data.length * 8;
    final padded = <int>[...data, 0x80];
    while ((padded.length % 64) != 56) {
      padded.add(0);
    }
    final bd = ByteData(8)..setUint64(0, bitLen, Endian.big);
    for (var i = 0; i < 8; i++) {
      padded.add(bd.getUint8(i));
    }

    final w = List<int>.filled(64, 0);
    for (var offset = 0; offset < padded.length; offset += 64) {
      for (var i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] = ((padded[j] << 24) |
                (padded[j + 1] << 16) |
                (padded[j + 2] << 8) |
                padded[j + 3]) &
            0xffffffff;
      }
      for (var i = 16; i < 64; i++) {
        final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ ((w[i - 15] & 0xffffffff) >>> 3);
        final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ ((w[i - 2] & 0xffffffff) >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
      }
      var a = h[0], b = h[1], c = h[2], d = h[3];
      var e = h[4], f = h[5], g = h[6], hh = h[7];
      for (var i = 0; i < 64; i++) {
        final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = (hh + s1 + ch + k[i] + w[i]) & 0xffffffff;
        final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xffffffff;
        hh = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xffffffff;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xffffffff;
      }
      h[0] = (h[0] + a) & 0xffffffff;
      h[1] = (h[1] + b) & 0xffffffff;
      h[2] = (h[2] + c) & 0xffffffff;
      h[3] = (h[3] + d) & 0xffffffff;
      h[4] = (h[4] + e) & 0xffffffff;
      h[5] = (h[5] + f) & 0xffffffff;
      h[6] = (h[6] + g) & 0xffffffff;
      h[7] = (h[7] + hh) & 0xffffffff;
    }
    return h.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
  }
}
