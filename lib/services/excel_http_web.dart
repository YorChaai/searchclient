import 'dart:js_interop';
import 'package:web/web.dart' as web;

class HttpResult {
  const HttpResult(this.statusCode, this.body);
  final int statusCode;
  final String body;
}

String resolveApiBaseUrl() {
  final origin = web.window.location.origin;
  if (origin.startsWith('http')) return origin;
  return 'http://localhost:8080';
}

String _applyCustomBase(String url, String? customBaseUrl) {
  if (customBaseUrl == null || customBaseUrl.trim().isEmpty) return url;
  final clean = customBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
  final uri = Uri.parse(url);
  return '$clean${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}';
}

Future<HttpResult> httpGetJson(
  String url, {
  String? customBaseUrl,
  Map<String, String> extraHeaders = const {},
}) async {
  final target = _applyCustomBase(url, customBaseUrl);
  final headers = web.Headers();
  extraHeaders.forEach((k, v) => headers.append(k, v));
  final init = web.RequestInit(method: 'GET', headers: headers);
  final resp = await web.window.fetch(target.toJS, init).toDart;
  final text = (await resp.text().toDart).toDart;
  return HttpResult(resp.status, text);
}

Future<HttpResult> httpPostJson(
  String url,
  String jsonBody, {
  String? customBaseUrl,
  Map<String, String> extraHeaders = const {},
}) async {
  final target = _applyCustomBase(url, customBaseUrl);
  final headers = web.Headers();
  headers.append('Content-Type', 'application/json; charset=utf-8');
  extraHeaders.forEach((k, v) => headers.append(k, v));
  final init = web.RequestInit(
    method: 'POST',
    headers: headers,
    body: jsonBody.toJS,
  );
  final resp = await web.window.fetch(target.toJS, init).toDart;
  final text = (await resp.text().toDart).toDart;
  return HttpResult(resp.status, text);
}
