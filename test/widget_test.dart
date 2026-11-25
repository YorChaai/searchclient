import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_launcher/data/default_templates.dart';
import 'package:prompt_launcher/main.dart';
import 'package:prompt_launcher/models/prompt_template.dart';
import 'package:prompt_launcher/services/excel_export_service.dart';
import 'package:prompt_launcher/services/table_parser_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('default templates contains all 10 structured modules with EN & ID', () {
    expect(kDefaultTemplates.length, 10);
    for (final t in kDefaultTemplates) {
      expect(t.bodyId, isNotNull);
      expect(t.bodyId!.isNotEmpty, isTrue);
    }
  });

  test('PromptTemplate replaces {VARIABLE} placeholders and supports EN/ID', () {
    const template = PromptTemplate(
      id: 't1',
      title: 'Test Module',
      titleId: 'Modul Uji',
      category: 'Test',
      body: 'Company: {COMPANY}\nExp: {EXPERIENCE}\nLimit: {LIMIT}\nKey: {KEYWORD}',
      bodyId: 'Perusahaan: {COMPANY}\nPengalaman: {EXPERIENCE}\nBatas: {LIMIT}\nKata: {KEYWORD}',
      fields: ['COMPANY', 'EXPERIENCE', 'LIMIT', 'KEYWORD'],
    );
    final en = template.buildPrompt({'COMPANY': 'COSL'});
    expect(en, 'Company: COSL\nExp: 0+\nLimit: 100\nKey: Any');

    final id = template.buildPrompt({'COMPANY': 'COSL'}, useIndonesian: true);
    expect(id, 'Perusahaan: COSL\nPengalaman: 0+\nBatas: 100\nKata: Any');
  });

  test('TableParserService parses ChatGPT line-by-line paste and strips utm_source', () {
    const sample = '''
Verified professionals — COSL
Name
Profession
Expertise
Company
Experience
Location
LinkedIn
Phone
Email
Source
John Doe
HSE Engineer
HSE management, CSMS
Example Corp
10+ years
Indonesia
[LinkedIn](https://id.linkedin.com/in/john-doe-example?utm_source=chatgpt.com)
-
-
[Source](https://id.linkedin.com/in/john-doe-example?utm_source=chatgpt.com)
No additional verified results found.
''';
    final parsed = TableParserService.parse(sample);
    expect(parsed.headers.length, 10);
    expect(parsed.rows.length, 1);
    expect(parsed.rows.first[0], 'John Doe');
    expect(
      parsed.rows.first[6],
      'https://id.linkedin.com/in/john-doe-example',
    );

    final bytes = ExcelExportService.buildWorkbook(parsed);
    expect(bytes.isNotEmpty, isTrue);
  });

  testWidgets('PromptLauncherApp toggles between ID and EN', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PromptLauncherApp());
    await tester.pumpAndSettle();

    expect(find.text('ID • Indo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('language_toggle_button')));
    await tester.pumpAndSettle();

    expect(find.text('EN • English'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Copy Prompt'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Open ChatGPT'), findsOneWidget);
    expect(find.text('Open Gemini'), findsOneWidget);
  });
}
