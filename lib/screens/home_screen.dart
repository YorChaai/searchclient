import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../models/prompt_template.dart';
import '../services/prompt_launcher_service.dart';
import '../services/template_storage.dart';
import 'export_excel_tab.dart';
import 'template_editor_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _langPrefKey = 'app_language_v1';

  final TemplateStorage _storage = TemplateStorage();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _previewOverrideCtrl = TextEditingController();

  List<PromptTemplate> _templates = [];
  bool _loading = true;
  int _tabIndex = 0;
  AppLang _lang = AppLang.id;

  String _selectedCategory = '__ALL__';
  String? _selectedTemplateId;
  bool _manualPreviewEdit = false;

  /// Shared field values so switching modules preserves common inputs
  /// like COMPANY, LOCATION, INDUSTRY, and LIMIT.
  final Map<String, TextEditingController> _fieldControllers = {};

  bool get _isId => _lang == AppLang.id;
  String _s(String key) => AppStrings.of(_lang, key);

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _previewOverrideCtrl.dispose();
    for (final c in _fieldControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _initApp() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(_langPrefKey);
    if (savedLang == AppLang.en.name) {
      _lang = AppLang.en;
    } else {
      _lang = AppLang.id;
    }
    await _loadTemplates();
  }

  Future<void> _toggleLanguage() async {
    final next = _isId ? AppLang.en : AppLang.id;
    setState(() {
      _lang = next;
      _manualPreviewEdit = false;
      if (_templates.isNotEmpty) {
        _previewOverrideCtrl.text = _buildCurrentPrompt(_currentTemplate);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langPrefKey, next.name);
  }

  Future<void> _loadTemplates() async {
    final loaded = await _storage.loadTemplates();
    if (!mounted) return;
    setState(() {
      _templates = loaded;
      _loading = false;
      if (_templates.isNotEmpty) {
        _selectedTemplateId ??= _templates.first.id;
        _syncControllersForTemplate(_currentTemplate);
      }
    });
  }

  PromptTemplate get _currentTemplate {
    return _templates.firstWhere(
      (t) => t.id == _selectedTemplateId,
      orElse: () => _templates.first,
    );
  }

  void _syncControllersForTemplate(PromptTemplate template) {
    for (final field in template.fields) {
      final ctrl = _fieldControllers.putIfAbsent(
        field,
        () => TextEditingController(text: template.defaultValues[field] ?? ''),
      );
      ctrl.removeListener(_onFieldChanged);
      ctrl.addListener(_onFieldChanged);
    }
    _manualPreviewEdit = false;
    _previewOverrideCtrl.text = _buildCurrentPrompt(template);
  }

  void _onFieldChanged() {
    if (!_manualPreviewEdit && mounted) {
      setState(() {
        _previewOverrideCtrl.text = _buildCurrentPrompt(_currentTemplate);
      });
    }
  }

  String _buildCurrentPrompt(PromptTemplate template) {
    final values = <String, String>{};
    for (final field in template.fields) {
      values[field] = _fieldControllers[field]?.text ?? '';
    }
    return template.buildPrompt(values, useIndonesian: _isId);
  }

  List<String> get _categories {
    final cats = <String>{'__ALL__'};
    for (final t in _templates) {
      cats.add(t.category);
    }
    return cats.toList();
  }

  String _categoryLabel(String rawCategory) {
    if (rawCategory == '__ALL__') return _s('all_categories');
    final match = _templates.where((t) => t.category == rawCategory);
    if (match.isNotEmpty) {
      return match.first.localizedCategory(_isId);
    }
    return rawCategory;
  }

  List<PromptTemplate> get _filteredTemplates {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _templates.where((t) {
      final matchCat =
          _selectedCategory == '__ALL__' || t.category == _selectedCategory;
      final matchQuery = q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          (t.titleId?.toLowerCase().contains(q) ?? false) ||
          t.category.toLowerCase().contains(q) ||
          t.body.toLowerCase().contains(q);
      return matchCat && matchQuery;
    }).toList();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _fillDefaults() {
    final tpl = _currentTemplate;
    for (final field in tpl.fields) {
      _fieldControllers[field]?.text = tpl.defaultValues[field] ?? '';
    }
    setState(() {
      _manualPreviewEdit = false;
      _previewOverrideCtrl.text = _buildCurrentPrompt(tpl);
    });
  }

  void _clearFields() {
    for (final field in _currentTemplate.fields) {
      _fieldControllers[field]?.clear();
    }
    setState(() {
      _manualPreviewEdit = false;
      _previewOverrideCtrl.text = _buildCurrentPrompt(_currentTemplate);
    });
  }

  String get _activePromptText => _manualPreviewEdit
      ? _previewOverrideCtrl.text.trim()
      : _buildCurrentPrompt(_currentTemplate);

  Future<void> _openTemplateEditor({
    PromptTemplate? initial,
    PromptTemplate? duplicateFrom,
  }) async {
    final result = await Navigator.of(context).push<PromptTemplate>(
      MaterialPageRoute(
        builder: (_) => TemplateEditorScreen(
          initialTemplate: initial,
          duplicateFrom: duplicateFrom,
        ),
      ),
    );
    if (result != null) {
      await _storage.saveTemplate(result);
      await _loadTemplates();
      setState(() {
        _selectedTemplateId = result.id;
        _syncControllersForTemplate(result);
      });
      _showSnack('"${result.localizedTitle(_isId)}" ${_s('saved_snack')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _s('app_bar_title'),
          style: const TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1565C0),
          ),
        ),
        backgroundColor: Colors.white.withValues(alpha: 0.9),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          // MathAll-style EN / ID Language Toggle Pill
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: InkWell(
              key: const Key('language_toggle_button'),
              onTap: _toggleLanguage,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF1565C0).withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.language_rounded,
                      size: 16,
                      color: Color(0xFF1565C0),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isId ? 'ID • Indo' : 'EN • English',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_tabIndex == 2)
            TextButton.icon(
              onPressed: () async {
                await _storage.resetDefaults();
                await _loadTemplates();
                _showSnack(_s('reset_done'));
              },
              icon: const Icon(Icons.restore, size: 18),
              label: Text(_s('reset')),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _GridPainter())),
          if (_tabIndex == 0)
            _buildGeneratorTab()
          else if (_tabIndex == 1)
            ExportExcelTab(lang: _lang)
          else
            _buildManagerTab(),
        ],
      ),
      floatingActionButton: _tabIndex == 2
          ? FloatingActionButton.extended(
              onPressed: () => _openTemplateEditor(),
              icon: const Icon(Icons.add),
              label: Text(_s('new_template')),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome),
            label: _s('tab_build'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.table_view_outlined),
            selectedIcon: const Icon(Icons.table_view_rounded),
            label: _s('tab_excel'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune),
            label: _s('tab_manage'),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratorTab() {
    final filtered = _filteredTemplates;
    final tpl = _currentTemplate;
    final promptText = _activePromptText;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // Branded Header matching BrainForge / MathAll style
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _s('hero_title'),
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
                  _s('hero_subtitle'),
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

            // Search & Category filter
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText:
                    '${_s('search_hint')} (${_templates.length} ${_s('available_suffix')})...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _categories.map((cat) {
                final selected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(
                    _categoryLabel(cat),
                    style: const TextStyle(fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedCategory = cat;
                      final list = _filteredTemplates;
                      if (list.isNotEmpty &&
                          !list.any((t) => t.id == _selectedTemplateId)) {
                        _selectedTemplateId = list.first.id;
                        _syncControllersForTemplate(list.first);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Module Selector (2-column grid of cards)
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_s('no_match')),
                ),
              )
            else
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_s('select_module')} (${filtered.length})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tpl.localizedCategory(_isId),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: ValueKey(
                          '${_selectedCategory}_${filtered.length}_$_isId',
                        ),
                        initialValue: filtered.any((t) => t.id == tpl.id)
                            ? tpl.id
                            : filtered.first.id,
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFD),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          isDense: true,
                        ),
                        items: filtered
                            .map(
                              (t) => DropdownMenuItem(
                                value: t.id,
                                child: Text(
                                  t.localizedTitle(_isId),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          if (id == null) return;
                          final picked =
                              filtered.firstWhere((t) => t.id == id);
                          setState(() {
                            _selectedTemplateId = picked.id;
                            _syncControllersForTemplate(picked);
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // Dynamic {VARIABLE} Input Fields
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
                            _s('fill_variables'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _fillDefaults,
                          child: Text(_s('fill_example')),
                        ),
                        TextButton(
                          onPressed: _clearFields,
                          child: Text(_s('clear')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (tpl.fields.isEmpty)
                      Text(_s('no_variables'))
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final twoCols = constraints.maxWidth >= 600;
                          final itemWidth = twoCols
                              ? (constraints.maxWidth - 12) / 2
                              : constraints.maxWidth;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            children: tpl.fields.map((field) {
                              return SizedBox(
                                width: itemWidth,
                                child: TextField(
                                  controller: _fieldControllers[field],
                                  decoration: InputDecoration(
                                    labelText: tpl.labelFor(field, isId: _isId),
                                    hintText:
                                        tpl.defaultValues[field]?.isNotEmpty ==
                                                true
                                            ? tpl.defaultValues[field]
                                            : _s('optional_hint'),
                                    suffixText: '{$field}',
                                    suffixStyle: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                    border: const OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Live Preview & Action Buttons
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
                            _s('result_title'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        FilterChip(
                          label: Text(_s('manual_edit')),
                          selected: _manualPreviewEdit,
                          onSelected: (val) {
                            setState(() {
                              _manualPreviewEdit = val;
                              if (!val) {
                                _previewOverrideCtrl.text =
                                    _buildCurrentPrompt(tpl);
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_manualPreviewEdit)
                      TextField(
                        controller: _previewOverrideCtrl,
                        maxLines: 12,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F9FC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: SelectableText(
                          promptText,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () async {
                              final ok =
                                  await PromptLauncherService.openChatGpt(
                                promptText,
                              );
                              _showSnack(
                                ok ? _s('chatgpt_ok') : _s('chatgpt_fail'),
                              );
                            },
                            icon: const Icon(
                              Icons.chat_bubble_outline,
                              size: 17,
                            ),
                            label: Text(
                              _s('open_chatgpt'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () async {
                              final ok =
                                  await PromptLauncherService.openGemini(
                                promptText,
                              );
                              _showSnack(
                                ok ? _s('gemini_ok') : _s('gemini_fail'),
                              );
                            },
                            icon: const Icon(Icons.auto_awesome, size: 17),
                            label: Text(
                              _s('open_gemini'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          await PromptLauncherService.copyToClipboard(
                            promptText,
                          );
                          _showSnack(_s('copied_snack'));
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: Text(_s('copy_prompt')),
                      ),
                    ),
                    if (tpl.target == PromptTarget.googleXray ||
                        tpl.target == PromptTarget.linkedinBoolean) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: tpl.target == PromptTarget.googleXray
                            ? OutlinedButton.icon(
                                onPressed: () async {
                                  await PromptLauncherService.openGoogleSearch(
                                    promptText,
                                  );
                                },
                                icon: const Icon(
                                  Icons.travel_explore,
                                  size: 18,
                                ),
                                label: Text(_s('search_google')),
                              )
                            : OutlinedButton.icon(
                                onPressed: () async {
                                  await PromptLauncherService
                                      .openLinkedInSearch(promptText);
                                },
                                icon: const Icon(Icons.work_outline, size: 18),
                                label: Text(_s('open_linkedin')),
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManagerTab() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          itemCount: _templates.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final t = _templates[index];
            return Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: ListTile(
                title: Text(
                  t.localizedTitle(_isId),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${t.localizedCategory(_isId)} • ${t.fields.length} ${_s('variables_word')}${t.isCustom ? ' • Custom' : ''}',
                ),
                onTap: () => _openTemplateEditor(initial: t),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) async {
                    if (action == 'use') {
                      setState(() {
                        _selectedTemplateId = t.id;
                        _selectedCategory = '__ALL__';
                        _syncControllersForTemplate(t);
                        _tabIndex = 0;
                      });
                    } else if (action == 'edit') {
                      await _openTemplateEditor(initial: t);
                    } else if (action == 'duplicate') {
                      await _openTemplateEditor(duplicateFrom: t);
                    } else if (action == 'delete') {
                      await _storage.deleteCustomTemplate(t.id);
                      await _loadTemplates();
                      _showSnack(_s('deleted_snack'));
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'use',
                      child: Text(_s('use_module')),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(_s('edit')),
                    ),
                    PopupMenuItem(
                      value: 'duplicate',
                      child: Text(_s('duplicate')),
                    ),
                    if (t.isCustom)
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(_s('delete')),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1565C0).withValues(alpha: 0.045)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    const spacing = 28.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => false;
}
