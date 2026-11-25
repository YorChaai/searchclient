import 'dart:convert';

enum PromptTarget {
  aiChat,
  googleXray,
  linkedinBoolean,
}

extension PromptTargetX on PromptTarget {
  String get label {
    switch (this) {
      case PromptTarget.aiChat:
        return 'AI Chat (ChatGPT / Gemini)';
      case PromptTarget.googleXray:
        return 'Google X-Ray';
      case PromptTarget.linkedinBoolean:
        return 'LinkedIn Boolean';
    }
  }
}

class PromptTemplate {
  const PromptTemplate({
    required this.id,
    required this.title,
    required this.category,
    required this.body,
    required this.fields,
    this.titleId,
    this.categoryId,
    this.bodyId,
    this.fieldLabels = const {},
    this.fieldLabelsId = const {},
    this.defaultValues = const {},
    this.target = PromptTarget.aiChat,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String category;
  final String body;
  final List<String> fields;
  final String? titleId;
  final String? categoryId;
  final String? bodyId;
  final Map<String, String> fieldLabels;
  final Map<String, String> fieldLabelsId;
  final Map<String, String> defaultValues;
  final PromptTarget target;
  final bool isCustom;

  String localizedTitle(bool isId) =>
      (isId && titleId != null && titleId!.isNotEmpty) ? titleId! : title;

  String localizedCategory(bool isId) =>
      (isId && categoryId != null && categoryId!.isNotEmpty)
          ? categoryId!
          : category;

  String labelFor(String field, {bool isId = false}) {
    if (isId) {
      final idLabel = fieldLabelsId[field];
      if (idLabel != null && idLabel.isNotEmpty) return idLabel;
    }
    final custom = fieldLabels[field];
    if (custom != null && custom.isNotEmpty) return custom;
    return field
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  PromptTemplate copyWith({
    String? id,
    String? title,
    String? category,
    String? body,
    List<String>? fields,
    String? titleId,
    String? categoryId,
    String? bodyId,
    Map<String, String>? fieldLabels,
    Map<String, String>? fieldLabelsId,
    Map<String, String>? defaultValues,
    PromptTarget? target,
    bool? isCustom,
  }) {
    return PromptTemplate(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      body: body ?? this.body,
      fields: fields ?? this.fields,
      titleId: titleId ?? this.titleId,
      categoryId: categoryId ?? this.categoryId,
      bodyId: bodyId ?? this.bodyId,
      fieldLabels: fieldLabels ?? this.fieldLabels,
      fieldLabelsId: fieldLabelsId ?? this.fieldLabelsId,
      defaultValues: defaultValues ?? this.defaultValues,
      target: target ?? this.target,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  /// Replaces `{FIELD}` (or `{{FIELD}}`) placeholders in [body] (or [bodyId]).
  /// Empty fields default to `0+` for EXPERIENCE, `100` for LIMIT, or `Any`.
  /// Any field not referenced inside the body is appended at the bottom.
  String buildPrompt(Map<String, String> values, {bool useIndonesian = false}) {
    final sourceBody =
        (useIndonesian && bodyId != null && bodyId!.trim().isNotEmpty)
            ? bodyId!.trim()
            : body.trim();
    var result = sourceBody;
    final trailingLines = <String>[];

    for (final field in fields) {
      final rawValue = values[field]?.trim() ?? '';
      final fallback = field == 'EXPERIENCE'
          ? '0+'
          : (field == 'LIMIT' ? '100' : 'Any');
      final displayValue = rawValue.isNotEmpty ? rawValue : fallback;
      final singleBrace = '{$field}';
      final doubleBrace = '{{$field}}';

      if (result.contains(doubleBrace) || result.contains(singleBrace)) {
        result = result
            .replaceAll(doubleBrace, displayValue)
            .replaceAll(singleBrace, displayValue);
      } else {
        trailingLines.add('- ${labelFor(field, isId: useIndonesian)}: $displayValue');
      }
    }

    if (trailingLines.isEmpty) {
      return result;
    }
    final inputHeader = useIndonesian ? 'INPUT PENCARIAN:' : 'SEARCH INPUT:';
    return '$result\n\n$inputHeader\n${trailingLines.join('\n')}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'body': body,
        'fields': fields,
        'titleId': titleId,
        'categoryId': categoryId,
        'bodyId': bodyId,
        'fieldLabels': fieldLabels,
        'fieldLabelsId': fieldLabelsId,
        'defaultValues': defaultValues,
        'target': target.name,
        'isCustom': isCustom,
      };

  factory PromptTemplate.fromJson(Map<String, dynamic> json) {
    final targetName = json['target'] as String? ?? PromptTarget.aiChat.name;
    final target = PromptTarget.values.firstWhere(
      (e) => e.name == targetName,
      orElse: () => PromptTarget.aiChat,
    );
    return PromptTemplate(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      body: json['body'] as String,
      fields: List<String>.from(json['fields'] as List? ?? const []),
      titleId: json['titleId'] as String?,
      categoryId: json['categoryId'] as String?,
      bodyId: json['bodyId'] as String?,
      fieldLabels: Map<String, String>.from(
        json['fieldLabels'] as Map? ?? const {},
      ),
      fieldLabelsId: Map<String, String>.from(
        json['fieldLabelsId'] as Map? ?? const {},
      ),
      defaultValues: Map<String, String>.from(
        json['defaultValues'] as Map? ?? const {},
      ),
      target: target,
      isCustom: json['isCustom'] as bool? ?? false,
    );
  }

  static String encodeList(List<PromptTemplate> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<PromptTemplate> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => PromptTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
