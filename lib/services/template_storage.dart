import 'package:shared_preferences/shared_preferences.dart';
import '../data/default_templates.dart';
import '../models/prompt_template.dart';

class TemplateStorage {
  static const _customTemplatesKey = 'custom_prompt_templates_v1';
  static const _overrideTemplatesKey = 'override_prompt_templates_v1';

  Future<List<PromptTemplate>> loadTemplates() async {
    final prefs = await SharedPreferences.getInstance();
    final overridesRaw = prefs.getString(_overrideTemplatesKey);
    final customRaw = prefs.getString(_customTemplatesKey);

    final overrides = <String, PromptTemplate>{};
    if (overridesRaw != null && overridesRaw.isNotEmpty) {
      for (final item in PromptTemplate.decodeList(overridesRaw)) {
        overrides[item.id] = item;
      }
    }

    final mergedDefaults = kDefaultTemplates
        .map((t) => overrides[t.id] ?? t)
        .toList();

    final custom = (customRaw != null && customRaw.isNotEmpty)
        ? PromptTemplate.decodeList(customRaw)
        : <PromptTemplate>[];

    return [...custom, ...mergedDefaults];
  }

  Future<void> saveTemplate(PromptTemplate template) async {
    final prefs = await SharedPreferences.getInstance();
    final isDefaultId = kDefaultTemplates.any((t) => t.id == template.id);

    if (isDefaultId && !template.isCustom) {
      final raw = prefs.getString(_overrideTemplatesKey);
      final list = (raw != null && raw.isNotEmpty)
          ? PromptTemplate.decodeList(raw)
          : <PromptTemplate>[];
      list.removeWhere((t) => t.id == template.id);
      list.add(template);
      await prefs.setString(_overrideTemplatesKey, PromptTemplate.encodeList(list));
    } else {
      final raw = prefs.getString(_customTemplatesKey);
      final list = (raw != null && raw.isNotEmpty)
          ? PromptTemplate.decodeList(raw)
          : <PromptTemplate>[];
      final idx = list.indexWhere((t) => t.id == template.id);
      if (idx >= 0) {
        list[idx] = template;
      } else {
        list.insert(0, template);
      }
      await prefs.setString(_customTemplatesKey, PromptTemplate.encodeList(list));
    }
  }

  Future<void> deleteCustomTemplate(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customTemplatesKey);
    if (raw == null || raw.isEmpty) return;
    final list = PromptTemplate.decodeList(raw)
      ..removeWhere((t) => t.id == id);
    await prefs.setString(_customTemplatesKey, PromptTemplate.encodeList(list));
  }

  Future<void> resetDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_overrideTemplatesKey);
  }
}
