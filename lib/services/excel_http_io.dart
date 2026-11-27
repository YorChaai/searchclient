import 'dart:convert';
import 'dart:io';

class HttpResult {
  const HttpResult(this.statusCode, this.body);
  final int statusCode;
  final String body;
}

const String _lanFallback =
    String.fromEnvironment('EXCEL_API_URL', defaultValue: '');

String resolveApiBaseUrl() => 'http://localhost:8080';

List<String> _candidateUrls(String url, {String? customBaseUrl}) {
  if (customBaseUrl != null && customBaseUrl.trim().isNotEmpty) {
    final clean = customBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return [url.replaceFirst('http://localhost:8080', clean)];
  }
  if (_lanFallback.isEmpty || !url.startsWith('http://localhost:8080')) {
    return [url];
  }
  return [
    url,
    url.replaceFirst('http://localhost:8080', _lanFallback),
  ];
}

Future<HttpResult> httpGetJson(
  String url, {
  String? customBaseUrl,
  Map<String, String> extraHeaders = const {},
}) async {
  Object? lastErr;
  for (final target in _candidateUrls(url, customBaseUrl: customBaseUrl)) {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1800);
    try {
      final req = await client.getUrl(Uri.parse(target));
      extraHeaders.forEach(req.headers.set);
      final resp = await req.close().timeout(const Duration(seconds: 4));
      final body = await resp.transform(utf8.decoder).join();
      return HttpResult(resp.statusCode, body);
    } catch (e) {
      lastErr = e;
    } finally {
      client.close();
    }
  }
  throw lastErr ?? const SocketException('Server unreachable');
}

Future<HttpResult> httpPostJson(
  String url,
  String jsonBody, {
  String? customBaseUrl,
  Map<String, String> extraHeaders = const {},
}) async {
  Object? lastErr;
  for (final target in _candidateUrls(url, customBaseUrl: customBaseUrl)) {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 3);
    try {
      final req = await client.postUrl(Uri.parse(target));
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      extraHeaders.forEach(req.headers.set);
      req.add(utf8.encode(jsonBody));
      final resp = await req.close().timeout(const Duration(seconds: 15));
      final body = await resp.transform(utf8.decoder).join();
      return HttpResult(resp.statusCode, body);
    } catch (e) {
      lastErr = e;
    } finally {
      client.close();
    }
  }
  throw lastErr ?? const SocketException('Server unreachable');
}
