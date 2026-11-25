import 'package:flutter/material.dart';
import '../data/default_templates.dart';
import '../models/prompt_template.dart';

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({
    super.key,
    this.initialTemplate,
    this.duplicateFrom,
  });

  final PromptTemplate? initialTemplate;
  final PromptTemplate? duplicateFrom;

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _bodyCtrl;
  final TextEditingController _newFieldCtrl = TextEditingController();

  late PromptTarget _target;
  late List<String> _fields;

  @override
  void initState() {
    super.initState();
    final source = widget.initialTemplate ?? widget.duplicateFrom;
    _titleCtrl = TextEditingController(
      text: widget.duplicateFrom != null
          ? '${source!.title} (Copy)'
          : (source?.title ?? ''),
    );
    _categoryCtrl = TextEditingController(
      text: source?.category ?? kDefaultCategories.first,
    );
    _bodyCtrl = TextEditingController(text: source?.body ?? '');
    _target = source?.target ?? PromptTarget.aiChat;
    _fields = List<String>.from(
      source?.fields ?? const ['COMPANY', 'POSITION', 'LOCATION'],
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _categoryCtrl.dispose();
    _bodyCtrl.dispose();
    _newFieldCtrl.dispose();
    super.dispose();
  }

  void _addField() {
    final name = _newFieldCtrl.text.trim().toUpperCase().replaceAll(' ', '_');
    if (name.isEmpty) return;
    if (_fields.contains(name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Variabel sudah ada di daftar.')),
      );
      return;
    }
    setState(() {
      _fields.add(name);
      _newFieldCtrl.clear();
    });
  }

  void _detectPlaceholdersFromBody() {
    final regex = RegExp(r'\{([A-Za-z0-9_ ]+)\}');
    final matches = regex.allMatches(_bodyCtrl.text);
    var added = 0;
    setState(() {
      for (final m in matches) {
        final key = m.group(1)?.trim() ?? '';
        if (key.isNotEmpty && !_fields.contains(key)) {
          _fields.add(key);
          added++;
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? '$added variabel baru terdeteksi dari teks prompt.'
              : 'Tidak ada variabel {NAMA} baru yang ditemukan.',
        ),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final editing = widget.initialTemplate;
    final id = editing?.id ?? 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final isCustom = editing != null ? editing.isCustom : true;

    final result = PromptTemplate(
      id: id,
      title: _titleCtrl.text.trim(),
      category: _categoryCtrl.text.trim().isEmpty
          ? 'Custom'
          : _categoryCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
      fields: _fields,
      fieldLabels: editing?.fieldLabels ?? const {},
      defaultValues: editing?.defaultValues ?? const {},
      target: _target,
      isCustom: isCustom,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialTemplate != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Template' : 'Tambah Template Baru'),
        actions: [
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Simpan'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Judul Modul / Template',
                hintText: 'Contoh: 11. Competitor Benchmark Search',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _categoryCtrl,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                hintText: 'Contoh: People & HR / Business & Company',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PromptTarget>(
              initialValue: _target,
              decoration: const InputDecoration(
                labelText: 'Tipe Tombol Utama',
                border: OutlineInputBorder(),
              ),
              items: PromptTarget.values
                  .map(
                    (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _target = v);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _bodyCtrl,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Isi Teks Prompt (Gunakan {VARIABLE})',
                alignLabelWithHint: true,
                hintText:
                    'Contoh:\nTASK:\nFind employees at {COMPANY}...\n\nSEARCH INPUT:\n- Company: {COMPANY}\n- Location: {LOCATION}',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Isi prompt wajib diisi'
                  : null,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _detectPlaceholdersFromBody,
                icon: const Icon(Icons.auto_fix_high, size: 18),
                label: const Text('Deteksi {VARIABLE} dari Teks'),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Variabel Input Dinamis',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _fields
                  .map(
                    (f) => InputChip(
                      label: Text('{$f}'),
                      onDeleted: () => setState(() => _fields.remove(f)),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newFieldCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Tambah variabel (misal: BUDGET)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addField(),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _addField,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
