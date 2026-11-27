import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_strings.dart';
import '../services/excel_export_service.dart';
import '../services/excel_sync_service.dart';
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
  static const String _viewPrefsKey = 'excel_view_prefs_v1';

  final TextEditingController _searchCtrl = TextEditingController();

  int _selectedModule = 1; // Always defaults to Module 1 on first open
  bool _loading = true;
  bool _online = false;
  bool _sheetExists = false;
  bool _showSearchBar = false;
  bool _authRequired = false;
  String _sheetName = 'PEGAWAI_CLIENT';
  String? _errorMsg;
  List<String> _sheetsPresent = const [];
  SyncSettings _syncSettings = const SyncSettings();

  /// Cached rows per module so offline fallback & import preview stay fast.
  final Map<int, List<List<String>>> _rowsByModule = {};

  /// Active column filters: column index -> selected exact value ('__ALL__' = no filter).
  final Map<int, String> _colFilters = {};
  int? _sortColIndex;
  bool _sortAsc = true;
  Map<String, dynamic> _savedViewPrefs = {};

  bool get _isId => widget.lang == AppLang.id;
  String _s(String key) => AppStrings.of(widget.lang, key);
  ExcelModuleSchema get _schema => ExcelExportService.schemaFor(_selectedModule);
  List<List<String>> get _currentRows =>
      _rowsByModule[_selectedModule] ?? const [];

  @override
  void initState() {
    super.initState();
    _loadViewPrefsAndSync();
  }

  Future<void> _loadViewPrefsAndSync() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_viewPrefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _savedViewPrefs = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {}
    }
    _syncSettings = await ExcelSyncService.loadSettings();
    if (!mounted) return;
    _applySavedPrefsForModule(_selectedModule);
    await _syncSheet(_selectedModule);
  }

  void _applySavedPrefsForModule(int moduleNumber) {
    final modMap = _savedViewPrefs['$moduleNumber'];
    _colFilters.clear();
    _sortColIndex = null;
    _sortAsc = true;
    if (modMap is Map<String, dynamic>) {
      final sc = modMap['sortColIndex'];
      if (sc is num) _sortColIndex = sc.toInt();
      _sortAsc = modMap['sortAsc'] != false;
      final flt = modMap['filters'];
      if (flt is Map) {
        for (final e in flt.entries) {
          final colIdx = int.tryParse(e.key.toString());
          final val = e.value?.toString() ?? '';
          if (colIdx != null && val.isNotEmpty && val != '__ALL__') {
            _colFilters[colIdx] = val;
          }
        }
      }
    }
  }

  Future<void> _persistCurrentViewPrefs() async {
    _savedViewPrefs['$_selectedModule'] = {
      'sortColIndex': _sortColIndex,
      'sortAsc': _sortAsc,
      'filters': {
        for (final e in _colFilters.entries)
          if (e.value.isNotEmpty && e.value != '__ALL__') '${e.key}': e.value,
      },
    };
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_viewPrefsKey, jsonEncode(_savedViewPrefs));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _syncSheet(int moduleNumber) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
      _authRequired = false;
    });
    final res = await ExcelSyncService.fetchSheet(
      moduleNumber,
      settings: _syncSettings,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _online = res.online;
      _sheetExists = res.sheetExists;
      _authRequired = res.authRequired;
      _sheetName = res.sheetName.isNotEmpty
          ? res.sheetName
          : ExcelExportService.schemaFor(moduleNumber).sheetName;
      _errorMsg = res.errorMessage;
      if (res.sheetsPresent.isNotEmpty) {
        _sheetsPresent = res.sheetsPresent;
      }
      if (res.online && res.errorMessage == null && !res.authRequired) {
        _rowsByModule[moduleNumber] = res.rows;
      }
    });
  }

  Future<void> _openSyncSettingsModal() async {
    final updated = await showDialog<SyncSettings>(
      context: context,
      builder: (ctx) => _SyncSettingsDialog(
        lang: widget.lang,
        initial: _syncSettings,
      ),
    );
    if (updated == null || !mounted) return;
    await ExcelSyncService.saveSettings(updated);
    setState(() => _syncSettings = updated);
    await _syncSheet(_selectedModule);
  }

  void _onSelectModule(int? next) {
    if (next == null || next == _selectedModule) return;
    setState(() {
      _selectedModule = next;
      _applySavedPrefsForModule(next);
    });
    _syncSheet(next);
  }

  int get _activeSortFilterCount {
    var count = _colFilters.values.where((v) => v != '__ALL__').length;
    if (_sortColIndex != null) count++;
    return count;
  }

  Future<void> _openSortFilterModal() async {
    final result = await showDialog<_SortFilterOutcome>(
      context: context,
      builder: (ctx) => _SortFilterDialog(
        lang: widget.lang,
        headers: _schema.headers,
        initialSortColIndex: _sortColIndex,
        initialSortAsc: _sortAsc,
        initialFilters: Map<int, String>.from(_colFilters),
        distinctValuesForCol: _distinctValuesForCol,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _sortColIndex = result.sortColIndex;
      _sortAsc = result.sortAsc;
      _colFilters
        ..clear()
        ..addAll(result.filters);
    });
    await _persistCurrentViewPrefs();
  }

  bool _isModulePresentInWorkbook(ExcelModuleSchema mod) {
    if (_sheetsPresent.contains(mod.sheetName)) return true;
    if (mod.number == 1 && _sheetsPresent.contains('DATA_KARYAWAN')) {
      return true;
    }
    return false;
  }

  List<List<String>> get _filteredAndSortedRows {
    final query = _searchCtrl.text.trim().toLowerCase();

    var list = _currentRows.where((row) {
      for (final entry in _colFilters.entries) {
        final cIdx = entry.key;
        final val = entry.value;
        if (val != '__ALL__') {
          final cell = cIdx < row.length ? row[cIdx].trim() : '';
          if (cell != val) return false;
        }
      }
      if (query.isNotEmpty) {
        final hit = row.any((c) => c.toLowerCase().contains(query));
        if (!hit) return false;
      }
      return true;
    }).toList();

    if (_sortColIndex != null) {
      final idx = _sortColIndex!;
      list.sort((a, b) {
        final va = idx < a.length ? a[idx] : '';
        final vb = idx < b.length ? b[idx] : '';
        int cmp;
        if (idx == 0) {
          cmp = (int.tryParse(va) ?? 0).compareTo(int.tryParse(vb) ?? 0);
        } else {
          cmp = va.toLowerCase().compareTo(vb.toLowerCase());
        }
        return _sortAsc ? cmp : -cmp;
      });
    }

    return list;
  }

  List<String> _distinctValuesForCol(int colIdx) {
    final set = <String>{};
    for (final r in _currentRows) {
      if (colIdx < r.length) {
        final v = r[colIdx].trim();
        if (v.isNotEmpty && v != '-') set.add(v);
      }
    }
    final sorted = set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return sorted;
  }

  Future<void> _copyDisplayedRows() async {
    final rows = _filteredAndSortedRows;
    if (rows.isEmpty) return;
    final tsv = ParsedTable(headers: _schema.headers, rows: rows).toTsv();
    await Clipboard.setData(ClipboardData(text: tsv));
    _showSnack('${_s('tsv_copied')} (${rows.length} ${_s('rows_word')})');
  }

  Future<void> _downloadDisplayedXlsx() async {
    final rows = _filteredAndSortedRows;
    if (rows.isEmpty) return;
    final table = ParsedTable(headers: _schema.headers, rows: rows);
    final bytes = ExcelExportService.buildWorkbook(
      table,
      moduleNumber: _selectedModule,
    );
    await saveAndShareExcel(bytes, '${_schema.sheetName}.xlsx');
    _showSnack('${_s('excel_ready')}: ${_schema.sheetName}.xlsx');
  }

  Future<void> _openImportModal() async {
    final importedResult = await showDialog<_ModalImportOutcome>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ImportAiDialog(
        lang: widget.lang,
        initialModule: _selectedModule,
        online: _online,
        cachedRowsByModule: _rowsByModule,
      ),
    );

    if (importedResult == null || !mounted) return;
    setState(() {
      _selectedModule = importedResult.targetModule;
      _rowsByModule[importedResult.targetModule] = importedResult.mergedRows;
      _sheetExists = true;
      _sheetName =
          ExcelExportService.schemaFor(importedResult.targetModule).sheetName;
      if (!_sheetsPresent.contains(_sheetName)) {
        _sheetsPresent = [..._sheetsPresent, _sheetName];
      }
      _colFilters.clear();
    });

    _showSnack(
      '${_s('saved_excel_ok')} (+${importedResult.added} ${_s('new_rows_label')}, '
      '${importedResult.updated} ${_s('updated_rows_label')} → '
      '${importedResult.mergedRows.length} ${_s('rows_word')})',
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final schema = _schema;
    final displayedRows = _filteredAndSortedRows;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            // Hero Header + Action Buttons
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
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
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _s('excel_hero_subtitle'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _loading
                          ? null
                          : () => _syncSheet(_selectedModule),
                      icon: _loading
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded, size: 18),
                      label: Text(_s('sync_btn')),
                    ),
                    FilledButton.icon(
                      onPressed: _openImportModal,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                      ),
                      icon: const Icon(Icons.playlist_add_rounded, size: 20),
                      label: Text(_s('import_btn')),
                    ),
                    OutlinedButton.icon(
                      onPressed: _openSyncSettingsModal,
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: Text(_s('open_settings_btn')),
                    ),
                    if (_syncSettings.sharepointUrl.trim().isNotEmpty ||
                        _mainExcelUrl.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () {
                          final url = _syncSettings.sharepointUrl.trim().isNotEmpty
                              ? _syncSettings.sharepointUrl.trim()
                              : _mainExcelUrl;
                          launchUrl(
                            Uri.parse(url),
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        icon: const Icon(Icons.open_in_new, size: 17),
                        label: Text(_s('open_main_excel_btn')),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Status Banner if server offline, auth required, or error
            if (!_loading && !_online)
              _buildInfoBanner(
                icon: Icons.cloud_off_rounded,
                color: Colors.orange.shade800,
                bgColor: Colors.orange.shade50,
                text: _s('server_offline'),
              ),
            if (_authRequired)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.amber.shade800.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 20,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMsg ?? _s('auth_required_msg'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.amber.shade900,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _openSyncSettingsModal,
                      child: Text(_s('open_settings_btn')),
                    ),
                  ],
                ),
              ),
            if (_errorMsg != null && !_authRequired)
              _buildInfoBanner(
                icon: Icons.error_outline_rounded,
                color: Colors.red.shade800,
                bgColor: Colors.red.shade50,
                text: _errorMsg!,
              ),

            // Control Card: Full-width Module 1..10 Dropdown + Search Toggle + Sort & Filter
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
                    DropdownButtonFormField<int>(
                      initialValue: _selectedModule,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: _s('select_sheet_label'),
                        isDense: true,
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(
                          Icons.table_chart_outlined,
                          size: 19,
                        ),
                      ),
                      items: ExcelExportService.modules.map((m) {
                        final present = _isModulePresentInWorkbook(m);
                        final suffix = _online
                            ? (present ? ' • ✓' : ' • (Baru)')
                            : '';
                        return DropdownMenuItem<int>(
                          value: m.number,
                          child: Text(
                            '${m.label(_isId)} [${m.sheetName}]$suffix',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: _onSelectModule,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _showSearchBar = !_showSearchBar;
                              if (!_showSearchBar) {
                                _searchCtrl.clear();
                              }
                            });
                          },
                          icon: Icon(
                            _showSearchBar ? Icons.search_off : Icons.search,
                            size: 18,
                          ),
                          label: Text(_isId ? 'Cari' : 'Search'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _openSortFilterModal,
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            label: Text(
                              _activeSortFilterCount > 0
                                  ? '${_s('sort_filter_btn')} ($_activeSortFilterCount)'
                                  : _s('sort_filter_btn'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_showSearchBar) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _searchCtrl,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: _s('search_table_hint'),
                          isDense: true,
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.search, size: 19),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 17),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                      ),
                    ],
                    if (_activeSortFilterCount > 0) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (_sortColIndex != null &&
                              _sortColIndex! < schema.headers.length)
                            InputChip(
                              label: Text(
                                '${_s('sort_tab')}: ${schema.headers[_sortColIndex!]} (${_sortAsc ? 'A→Z' : 'Z→A'})',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              onDeleted: () {
                                setState(() => _sortColIndex = null);
                                _persistCurrentViewPrefs();
                              },
                            ),
                          ..._colFilters.entries
                              .where((e) =>
                                  e.value != '__ALL__' &&
                                  e.key < schema.headers.length)
                              .map(
                                (e) => InputChip(
                                  label: Text(
                                    '${schema.headers[e.key]}: ${e.value}',
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  onDeleted: () {
                                    setState(() => _colFilters.remove(e.key));
                                    _persistCurrentViewPrefs();
                                  },
                                ),
                              ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Main Excel Data Table Card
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
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Text(
                            '${schema.label(_isId)} (${schema.sheetName}) • '
                            '${displayedRows.length} / ${_currentRows.length} ${_s('rows_word')}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          if (displayedRows.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton.icon(
                                  onPressed: _copyDisplayedRows,
                                  icon: const Icon(Icons.copy_all, size: 17),
                                  label: Text(_s('copy_tsv_btn')),
                                ),
                                TextButton.icon(
                                  onPressed: _downloadDisplayedXlsx,
                                  icon: const Icon(
                                    Icons.download_rounded,
                                    size: 17,
                                  ),
                                  label: Text(_s('export_excel_btn')),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 36),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_online &&
                          !_sheetExists &&
                          _currentRows.isEmpty)
                        _buildEmptyNotice(_s('sheet_not_created'))
                      else if (displayedRows.isEmpty)
                        _buildEmptyNotice(_s('sheet_empty'))
                      else
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            sortColumnIndex: _sortColIndex,
                            sortAscending: _sortAsc,
                            headingRowColor: WidgetStateProperty.all(
                              const Color(0xFF1565C0).withValues(alpha: 0.08),
                            ),
                            columnSpacing: 18,
                            columns: List.generate(schema.headers.length, (c) {
                              return DataColumn(
                                onSort: (colIndex, ascending) {
                                  setState(() {
                                    _sortColIndex = colIndex;
                                    _sortAsc = ascending;
                                  });
                                },
                                label: Text(
                                  schema.headers[c],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              );
                            }),
                            rows: displayedRows.map((row) {
                              return DataRow(
                                cells: List.generate(
                                  schema.headers.length,
                                  (i) {
                                    final val = i < row.length ? row[i] : '';
                                    final isUrl = val.startsWith('http://') ||
                                        val.startsWith('https://');
                                    return DataCell(
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: i == 0 ? 52 : 240,
                                        ),
                                        child: isUrl
                                            ? InkWell(
                                                onTap: () => launchUrl(
                                                  Uri.parse(val),
                                                  mode: LaunchMode
                                                      .externalApplication,
                                                ),
                                                child: Text(
                                                  val,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF1565C0),
                                                    decoration: TextDecoration
                                                        .underline,
                                                  ),
                                                ),
                                              )
                                            : Text(
                                                val,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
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

  Widget _buildInfoBanner({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required String text,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12.5, color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyNotice(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 34, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _ModalImportOutcome {
  const _ModalImportOutcome({
    required this.targetModule,
    required this.mergedRows,
    required this.added,
    required this.updated,
    required this.skipped,
  });

  final int targetModule;
  final List<List<String>> mergedRows;
  final int added;
  final int updated;
  final int skipped;
}

class _ImportAiDialog extends StatefulWidget {
  const _ImportAiDialog({
    required this.lang,
    required this.initialModule,
    required this.online,
    required this.cachedRowsByModule,
  });

  final AppLang lang;
  final int initialModule;
  final bool online;
  final Map<int, List<List<String>>> cachedRowsByModule;

  @override
  State<_ImportAiDialog> createState() => _ImportAiDialogState();
}

class _ImportAiDialogState extends State<_ImportAiDialog> {
  final TextEditingController _rawCtrl = TextEditingController();
  late int _targetModule = widget.initialModule;
  ModulePrediction? _prediction;
  ParsedTable _parsed = const ParsedTable(headers: [], rows: []);
  final Map<int, List<List<String>>> _existingByModule = {};
  bool _saving = false;
  String? _saveError;

  bool get _isId => widget.lang == AppLang.id;
  String _s(String key) => AppStrings.of(widget.lang, key);

  @override
  void initState() {
    super.initState();
    _existingByModule.addAll(widget.cachedRowsByModule);
    _ensureTargetSheetLoaded(_targetModule);
  }

  @override
  void dispose() {
    _rawCtrl.dispose();
    super.dispose();
  }

  Future<void> _ensureTargetSheetLoaded(int modNum) async {
    if (!widget.online || _existingByModule.containsKey(modNum)) return;
    final res = await ExcelSyncService.fetchSheet(modNum);
    if (!mounted) return;
    if (res.online && res.errorMessage == null) {
      setState(() {
        _existingByModule[modNum] = res.rows;
      });
    }
  }

  void _onRawChanged(String text) {
    final parsed = TableParserService.parse(text);
    ModulePrediction? pred;
    var nextModule = _targetModule;
    if (!parsed.isEmpty) {
      pred = ExcelExportService.predictModule(parsed);
      if (pred.matchedColumns > 0) {
        nextModule = pred.moduleNumber;
      }
    }
    setState(() {
      _parsed = parsed;
      _prediction = pred;
      _targetModule = nextModule;
      _saveError = null;
    });
    _ensureTargetSheetLoaded(nextModule);
  }

  Future<void> _pasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.trim().isEmpty) return;
    _rawCtrl.text = text;
    _onRawChanged(text);
  }

  Future<void> _saveToExcel() async {
    final mapped = ExcelExportService.mapToModuleRows(_parsed, _targetModule);
    if (mapped.isEmpty) return;

    setState(() {
      _saving = true;
      _saveError = null;
    });

    if (widget.online) {
      final res = await ExcelSyncService.importRows(_targetModule, mapped);
      if (!mounted) return;
      if (!res.ok) {
        setState(() {
          _saving = false;
          _saveError = res.errorMessage ?? _s('excel_error');
        });
        return;
      }
      Navigator.of(context).pop(
        _ModalImportOutcome(
          targetModule: _targetModule,
          mergedRows: res.rows,
          added: res.added,
          updated: res.updated,
          skipped: res.skipped,
        ),
      );
      return;
    }

    // Offline / mobile in-memory merge + optional download
    final existing = _existingByModule[_targetModule] ?? const [];
    final summary = ExcelExportService.mergeModuleRows(
      existing,
      mapped,
      _targetModule,
    );
    Navigator.of(context).pop(
      _ModalImportOutcome(
        targetModule: _targetModule,
        mergedRows: summary.mergedRows,
        added: summary.addedCount,
        updated: summary.updatedCount,
        skipped: summary.skippedCount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final targetSchema = ExcelExportService.schemaFor(_targetModule);
    final mappedIncoming = _parsed.isEmpty
        ? const <List<String>>[]
        : ExcelExportService.mapToModuleRows(_parsed, _targetModule);
    final existingRows = _existingByModule[_targetModule] ?? const [];
    final mergeSummary = mappedIncoming.isEmpty
        ? null
        : ExcelExportService.mergeModuleRows(
            existingRows,
            mappedIncoming,
            _targetModule,
          );

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.playlist_add_check_circle_rounded,
                    color: Color(0xFF1565C0),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _s('import_btn'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _s('paste_ai_output'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _pasteClipboard,
                          icon: const Icon(Icons.paste, size: 17),
                          label: Text(_s('paste_btn')),
                        ),
                        TextButton(
                          onPressed: () {
                            _rawCtrl.clear();
                            _onRawChanged('');
                          },
                          child: Text(_s('clear')),
                        ),
                      ],
                    ),
                    TextField(
                      controller: _rawCtrl,
                      maxLines: 6,
                      onChanged: _onRawChanged,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontFamily: 'monospace',
                      ),
                      decoration: InputDecoration(
                        hintText: _s('paste_hint'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Auto-prediction badge + Target Sheet selector
                    if (_prediction != null && !_parsed.isEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1565C0).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              size: 18,
                              color: Color(0xFF1565C0),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_s('auto_detected_module')}: '
                                '${ExcelExportService.schemaFor(_prediction!.moduleNumber).label(_isId)} '
                                '(${_prediction!.matchedColumns}/${_prediction!.totalInputColumns} ${_s('cols_word')})',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1565C0),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    DropdownButtonFormField<int>(
                      key: ValueKey('target_mod_$_targetModule'),
                      initialValue: _targetModule,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: _s('target_sheet_label'),
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      items: ExcelExportService.modules.map((m) {
                        return DropdownMenuItem<int>(
                          value: m.number,
                          child: Text(
                            '${m.label(_isId)} → Sheet [${m.sheetName}]',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() => _targetModule = val);
                        _ensureTargetSheetLoaded(val);
                      },
                    ),

                    if (_saveError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _saveError!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ],

                    if (mergeSummary != null) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _statChip(
                            '+${mergeSummary.addedCount} ${_s('new_rows_label')}',
                            Colors.green.shade700,
                            Colors.green.shade50,
                          ),
                          _statChip(
                            '${mergeSummary.updatedCount} ${_s('updated_rows_label')}',
                            Colors.blue.shade700,
                            Colors.blue.shade50,
                          ),
                          _statChip(
                            '${mergeSummary.skippedCount} ${_s('skipped_rows_label')}',
                            Colors.orange.shade800,
                            Colors.orange.shade50,
                          ),
                          _statChip(
                            '${_s('total_after_label')}: ${existingRows.length} → ${mergeSummary.mergedRows.length} ${_s('rows_word')}',
                            const Color(0xFF1565C0),
                            const Color(0xFF1565C0).withValues(alpha: 0.1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SelectionArea(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              const Color(0xFF1565C0).withValues(alpha: 0.08),
                            ),
                            columnSpacing: 16,
                            columns: targetSchema.headers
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
                            rows: mappedIncoming.take(15).map((row) {
                              return DataRow(
                                cells: List.generate(
                                  targetSchema.headers.length,
                                  (i) => DataCell(
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 200,
                                      ),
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
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: Text(_isId ? 'Batal' : 'Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed:
                        (_saving || mappedIncoming.isEmpty) ? null : _saveToExcel,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1565C0),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.save_rounded, size: 18),
                    label: Text(_s('save_to_excel_btn')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statChip(String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _SortFilterOutcome {
  const _SortFilterOutcome({
    required this.sortColIndex,
    required this.sortAsc,
    required this.filters,
  });

  final int? sortColIndex;
  final bool sortAsc;
  final Map<int, String> filters;
}

class _FilterEntry {
  _FilterEntry({required this.colIndex, required this.value});
  int colIndex;
  String value;
}

class _SortFilterDialog extends StatefulWidget {
  const _SortFilterDialog({
    required this.lang,
    required this.headers,
    required this.initialSortColIndex,
    required this.initialSortAsc,
    required this.initialFilters,
    required this.distinctValuesForCol,
  });

  final AppLang lang;
  final List<String> headers;
  final int? initialSortColIndex;
  final bool initialSortAsc;
  final Map<int, String> initialFilters;
  final List<String> Function(int colIndex) distinctValuesForCol;

  @override
  State<_SortFilterDialog> createState() => _SortFilterDialogState();
}

class _SortFilterDialogState extends State<_SortFilterDialog> {
  bool _showFilterTab = false; // Default: Sort tab opens first
  late int? _sortColIndex = widget.initialSortColIndex;
  late bool _sortAsc = widget.initialSortAsc;
  late final List<_FilterEntry> _entries = [
    for (final e in widget.initialFilters.entries)
      if (e.value != '__ALL__' && e.key < widget.headers.length)
        _FilterEntry(colIndex: e.key, value: e.value),
  ];

  bool get _isId => widget.lang == AppLang.id;
  String _s(String key) => AppStrings.of(widget.lang, key);

  void _addFilterRow() {
    final used = _entries.map((e) => e.colIndex).toSet();
    final availableCols = List<int>.generate(
      widget.headers.length - 1,
      (i) => i + 1,
    ).where((c) => !used.contains(c)).toList();
    if (availableCols.isEmpty) return;

    final colIdx = availableCols.first;
    final vals = widget.distinctValuesForCol(colIdx);
    setState(() {
      _entries.add(
        _FilterEntry(
          colIndex: colIdx,
          value: vals.isNotEmpty ? vals.first : '__ALL__',
        ),
      );
    });
  }

  void _applyAndClose() {
    final outFilters = <int, String>{};
    for (final e in _entries) {
      if (e.value.isNotEmpty && e.value != '__ALL__') {
        outFilters[e.colIndex] = e.value;
      }
    }
    Navigator.of(context).pop(
      _SortFilterOutcome(
        sortColIndex: _sortColIndex,
        sortAsc: _sortAsc,
        filters: outFilters,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<bool>(
                      segments: [
                        ButtonSegment<bool>(
                          value: false,
                          icon: const Icon(Icons.sort_rounded, size: 17),
                          label: Text(_s('sort_tab')),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          icon: const Icon(Icons.filter_alt_outlined, size: 17),
                          label: Text(
                            _entries.isEmpty
                                ? _s('filter_tab')
                                : '${_s('filter_tab')} (${_entries.length})',
                          ),
                        ),
                      ],
                      selected: {_showFilterTab},
                      onSelectionChanged: (sel) =>
                          setState(() => _showFilterTab = sel.first),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(),
              if (!_showFilterTab) ...[
                DropdownButtonFormField<int?>(
                  key: ValueKey('dlg_sort_$_sortColIndex'),
                  initialValue: _sortColIndex,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _s('sort_col_label'),
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(_s('sort_none')),
                    ),
                    ...List.generate(widget.headers.length, (i) {
                      return DropdownMenuItem<int?>(
                        value: i,
                        child: Text(
                          widget.headers[i],
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                  ],
                  onChanged: (v) => setState(() => _sortColIndex = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _sortColIndex == null
                            ? null
                            : () => setState(() => _sortAsc = !_sortAsc),
                        icon: Icon(
                          _sortAsc
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          size: 17,
                        ),
                        label: Text(_sortAsc ? 'A → Z' : 'Z → A'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                if (_entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _s('no_active_filters'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final entry = _entries[idx];
                        final options = widget.distinctValuesForCol(entry.colIndex);
                        final safeVal = options.contains(entry.value)
                            ? entry.value
                            : (options.isNotEmpty ? options.first : '__ALL__');
                        entry.value = safeVal;
                        return Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                key: ValueKey('f_col_${idx}_${entry.colIndex}'),
                                initialValue: entry.colIndex,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: _s('filter_col_label'),
                                  isDense: true,
                                  border: const OutlineInputBorder(),
                                ),
                                items: List.generate(widget.headers.length - 1, (i) {
                                  final c = i + 1;
                                  return DropdownMenuItem<int>(
                                    value: c,
                                    child: Text(
                                      widget.headers[c],
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  );
                                }),
                                onChanged: (newCol) {
                                  if (newCol == null) return;
                                  final newOpts =
                                      widget.distinctValuesForCol(newCol);
                                  setState(() {
                                    entry.colIndex = newCol;
                                    entry.value = newOpts.isNotEmpty
                                        ? newOpts.first
                                        : '__ALL__';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: DropdownButtonFormField<String>(
                                key: ValueKey(
                                    'f_val_${idx}_${entry.colIndex}_$safeVal'),
                                initialValue: safeVal,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: _s('filter_val_label'),
                                  isDense: true,
                                  border: const OutlineInputBorder(),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: '__ALL__',
                                    child: Text(
                                      _s('filter_all'),
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                  ...options.map(
                                    (opt) => DropdownMenuItem(
                                      value: opt,
                                      child: Text(
                                        opt,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (val) => setState(
                                  () => entry.value = val ?? '__ALL__',
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _entries.removeAt(idx)),
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _entries.length >= widget.headers.length - 1
                      ? null
                      : _addFilterRow,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(_s('add_filter_btn')),
                ),
              ],
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _sortColIndex = null;
                        _sortAsc = true;
                        _entries.clear();
                      });
                    },
                    child: Text(_isId ? 'Reset' : 'Reset'),
                  ),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(_isId ? 'Batal' : 'Cancel'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _applyAndClose,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1565C0),
                        ),
                        child: Text(_s('apply_btn')),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncSettingsDialog extends StatefulWidget {
  const _SyncSettingsDialog({
    required this.lang,
    required this.initial,
  });

  final AppLang lang;
  final SyncSettings initial;

  @override
  State<_SyncSettingsDialog> createState() => _SyncSettingsDialogState();
}

class _SyncSettingsDialogState extends State<_SyncSettingsDialog> {
  late final TextEditingController _serverUrlCtrl =
      TextEditingController(text: widget.initial.serverUrl);
  late final TextEditingController _sharepointCtrl =
      TextEditingController(text: widget.initial.sharepointUrl);
  late final TextEditingController _userCtrl =
      TextEditingController(text: widget.initial.username);
  final TextEditingController _passCtrl = TextEditingController();
  bool _obscure = true;

  bool get _isId => widget.lang == AppLang.id;
  String _s(String key) => AppStrings.of(widget.lang, key);

  @override
  void dispose() {
    _serverUrlCtrl.dispose();
    _sharepointCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final user = _userCtrl.text.trim();
    final pass = _passCtrl.text;
    final hash = pass.isNotEmpty
        ? ExcelSyncService.hashCredentials(user, pass)
        : (user == widget.initial.username ? widget.initial.passwordHash : '');
    Navigator.of(context).pop(
      SyncSettings(
        serverUrl: _serverUrlCtrl.text.trim(),
        sharepointUrl: _sharepointCtrl.text.trim(),
        username: user,
        passwordHash: hash,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.settings_rounded,
                    color: Color(0xFF1565C0),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _s('sync_settings_title'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(),
              TextField(
                controller: _sharepointCtrl,
                decoration: InputDecoration(
                  labelText: _s('sharepoint_url_label'),
                  hintText: 'https://...-my.sharepoint.com/...',
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _serverUrlCtrl,
                decoration: InputDecoration(
                  labelText: _s('server_url_label'),
                  hintText: 'http://192.168.68.65:8080',
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _userCtrl,
                decoration: InputDecoration(
                  labelText: _s('username_label'),
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: _s('password_label'),
                  hintText: widget.initial.hasCredentials
                      ? '•••••••• (kosongkan jika tidak diubah)'
                      : '',
                  isDense: true,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_off : Icons.visibility,
                      size: 18,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(_isId ? 'Batal' : 'Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1565C0),
                    ),
                    icon: const Icon(Icons.save_rounded, size: 17),
                    label: Text(_s('save_sync_btn')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
