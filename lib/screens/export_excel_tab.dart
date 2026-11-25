import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_strings.dart';
import '../services/excel_export_service.dart';
import '../services/file_saver.dart';
import '../services/table_parser_service.dart';

class ExportExcelTab extends StatefulWidget {
  const ExportExcelTab({super.key, required this.lang});

  final AppLang lang;

  @override
  State<ExportExcelTab> createState() => _ExportExcelTabState();
}

class _ExportExcelTabState extends State<ExportExcelTab> {
  static const String _mainExcelUrl =
      String.fromEnvironment('MAIN_EXCEL_URL');

  final TextEditingController _rawCtrl = TextEditingController();
  final TextEditingController _fileNameCtrl =
      TextEditingController(text: 'DATA_KARYAWAN');

  ParsedTable _parsed = const ParsedTable(headers: [], rows: []);
  bool _exporting = false;

  String _s(String key) => AppStrings.of(widget.lang, key);

  @override
  void dispose() {
    _rawCtrl.dispose();
    _fileNameCtrl.dispose();
    super.dispose();
  }

  void _parseInput() {
    setState(() {
      _parsed = TableParserService.parse(_rawCtrl.text);
    });
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty) {
      _showSnack(_s('clipboard_empty'));
      return;
    }
    _rawCtrl.text = text;
    _parseInput();
  }

  Future<void> _copyForExcel() async {
    if (_parsed.isEmpty) return;
    final rows = ExcelExportService.mapToKaryawanRows(_parsed);
    final tsv = rows.map((r) => r.join('\t')).join('\n');
    await Clipboard.setData(ClipboardData(text: tsv));
    _showSnack(_s('tsv_copied'));
  }

  Future<void> _exportExcel() async {
    if (_parsed.isEmpty || _exporting) return;
    setState(() => _exporting = true);
    try {
      final rawName = _fileNameCtrl.text.trim();
      final baseName = rawName.isEmpty ? 'DATA_KARYAWAN' : rawName;
      final fileName =
          baseName.toLowerCase().endsWith('.xlsx') ? baseName : '$baseName.xlsx';

      final bytes = ExcelExportService.buildWorkbook(_parsed);
      await saveAndShareExcel(bytes, fileName);
      _showSnack('${_s('excel_ready')}: $fileName');
    } catch (e) {
      _showSnack('${_s('excel_error')}: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final mappedRows = _parsed.isEmpty
        ? const <List<String>>[]
        : ExcelExportService.mapToKaryawanRows(_parsed);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _s('excel_hero_title'),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1565C0),
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 3,
                  width: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1565C0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _s('excel_hero_subtitle'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _s('paste_ai_output'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _pasteFromClipboard,
                          icon: const Icon(Icons.paste, size: 17),
                          label: Text(_s('paste_btn')),
                        ),
                        TextButton(
                          onPressed: () {
                            _rawCtrl.clear();
                            _parseInput();
                          },
                          child: Text(_s('clear')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _rawCtrl,
                      maxLines: 7,
                      onChanged: (_) => _parseInput(),
                      decoration: InputDecoration(
                        hintText: _s('paste_hint'),
                        border: const OutlineInputBorder(),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFD),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _fileNameCtrl,
                      decoration: InputDecoration(
                        labelText: _s('excel_filename'),
                        suffixText: '.xlsx',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _parsed.isEmpty ? null : _copyForExcel,
                            icon: const Icon(Icons.copy_all_rounded, size: 18),
                            label: Text(
                              _s('copy_tsv_btn'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: (_parsed.isEmpty || _exporting)
                                ? null
                                : _exportExcel,
                            icon: _exporting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.table_view_rounded,
                                    size: 18,
                                  ),
                            label: Text(
                              _parsed.isEmpty
                                  ? _s('export_excel_btn')
                                  : '${_s('export_excel_btn')} (${mappedRows.length})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_mainExcelUrl.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await launchUrl(
                              Uri.parse(_mainExcelUrl),
                              mode: LaunchMode.externalApplication,
                            );
                          },
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(_s('open_main_excel_btn')),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Text(
                      _parsed.isEmpty
                          ? _s('preview_empty_title')
                          : '${_s('preview_ready')}: ${mappedRows.length} ${_s('rows_word')} • ${ExcelExportService.karyawanHeaders.length} ${_s('cols_word')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _s('sheets_info'),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    if (!_parsed.isEmpty) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            const Color(0xFF1565C0).withValues(alpha: 0.08),
                          ),
                          columnSpacing: 18,
                          columns: ExcelExportService.karyawanHeaders
                              .map(
                                (h) => DataColumn(
                                  label: Text(
                                    h,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          rows: mappedRows.take(15).map((row) {
                            return DataRow(
                              cells: List.generate(
                                ExcelExportService.karyawanHeaders.length,
                                (i) => DataCell(
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 220),
                                    child: Text(
                                      i < row.length ? row[i] : '',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
