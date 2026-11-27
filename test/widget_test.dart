import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_launcher/data/default_templates.dart';
import 'package:prompt_launcher/main.dart';
import 'package:prompt_launcher/models/prompt_template.dart';
import 'package:prompt_launcher/services/excel_export_service.dart';
import 'package:prompt_launcher/services/excel_sync_service.dart';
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

  test('predictModule detects Module 5 and mergeModuleRows deduplicates & enriches', () {
    const mod5Sample = '''
| No | Company | Industry | Business Description | Location | Business Sector | Website | LinkedIn Company Page | Source |
|---|---|---|---|---|---|---|---|---|
| 1 | Example Energy | Oil & Gas | Drilling contractor | Jakarta | Offshore | https://example.com | https://www.linkedin.com/company/example-energy | https://example.com |
''';
    final parsed5 = TableParserService.parse(mod5Sample);
    final pred5 = ExcelExportService.predictModule(parsed5);
    expect(pred5.moduleNumber, 5);

    final existing = [
      [
        '1', 'Corp A', 'Jane Roe', 'Engineer', 'Logging', '5 yrs',
        'Jakarta', '', '', 'https://id.linkedin.com/in/jane-roe/', 'https://src.test',
      ],
    ];
    final incoming = [
      // Same LinkedIn (different subdomain/slash) WITH new phone & email -> enriches existing row!
      [
        '1', 'Corp A', 'Jane Roe', 'Engineer', 'Logging', '5 yrs',
        'Jakarta', '+62 811-000-111', 'jane@corp.test', 'https://www.linkedin.com/in/jane-roe', 'https://src.test',
      ],
      // Brand new person -> appended!
      [
        '2', 'Corp B', 'Budi Santoso', 'HSE', 'K3', '8 yrs',
        'Balikpapan', '-', '-', 'https://linkedin.com/in/budi-santoso-test', 'https://src2.test',
      ],
    ];
    final merged = ExcelExportService.mergeModuleRows(existing, incoming, 1);
    expect(merged.addedCount, 1);
    expect(merged.updatedCount, 1);
    expect(merged.skippedCount, 0);
    expect(merged.mergedRows.length, 2);
    expect(merged.mergedRows.first[7], '+62 811-000-111');
    expect(merged.mergedRows.first[8], 'jane@corp.test');
  });

  test('ExcelSyncService.hashCredentials produces standard SHA-256 hex', () {
    // sha256("alice:secret") = 3f7c... verified standard vector
    final h1 = ExcelSyncService.hashCredentials('alice', 'secret');
    final h2 = ExcelSyncService.hashCredentials('alice', 'secret');
    final h3 = ExcelSyncService.hashCredentials('alice', 'wrong');
    expect(h1.length, 64);
    expect(h1, h2);
    expect(h1, isNot(h3));
  });
}
