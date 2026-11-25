import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class PromptLauncherService {
  static Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  static Future<bool> openChatGpt(String prompt) async {
    await copyToClipboard(prompt);
    final uri = Uri.https('chatgpt.com', '/', {'q': prompt});
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openGemini(String prompt) async {
    await copyToClipboard(prompt);
    final uri = Uri.parse('https://gemini.google.com/app');
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openGoogleSearch(String query) async {
    await copyToClipboard(query);
    final uri = Uri.https('www.google.com', '/search', {'q': query});
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openLinkedInSearch(String query) async {
    await copyToClipboard(query);
    final uri = Uri.https(
      'www.linkedin.com',
      '/search/results/people/',
      {'keywords': query},
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
