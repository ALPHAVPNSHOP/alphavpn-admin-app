part of 'main.dart';

class Api {
  Api(this.token);
  final String? token;

  String _compatPath(String path) =>
      path.replaceFirst('/api/admin/mobile/v2/', '/api/admin/mobile/');

  Uri u(String p) => Uri.parse('$kApi${_compatPath(p)}');

  Future<dynamic> get(String path) => _req(() => http.get(u(path), headers: _h));
  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _req(() => http.post(
        u(path),
        headers: {..._h, 'Content-Type': 'application/json'},
        body: jsonEncode(body ?? {}),
      ));
  Future<dynamic> delete(String path) => _req(() => http.delete(u(path), headers: _h));

  /// Raw body for endpoints that answer with CSV instead of JSON.
  Future<String> getText(String path) async {
    final r = await http.get(u(path), headers: _h).timeout(const Duration(seconds: 30));
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw ApiErr('HTTP ${r.statusCode}', r.statusCode);
    }
    return r.body;
  }
  Future<dynamic> patch(String path, Map<String, dynamic> body) => _req(() => http.patch(
        u(path),
        headers: {..._h, 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ));

  Map<String, String> get _h => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<dynamic> _req(Future<http.Response> Function() send) async {
    final r = await send().timeout(const Duration(seconds: 15));
    dynamic body;
    try {
      body = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    if (r.statusCode < 200 || r.statusCode >= 300) {
      final d = body is Map ? body['detail']?.toString() : null;
      throw ApiErr(d ?? 'HTTP ${r.statusCode}', r.statusCode);
    }
    return body;
  }

  static Future<String> login(String user, String pass) async {
    final r = await http
        .post(
          Uri.parse('$kApi/api/admin/mobile/auth/login'),
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          body: jsonEncode({
            'username': user.trim(),
            'password': pass,
            'device_name': 'Alpha Admin Neon',
          }),
        )
        .timeout(const Duration(seconds: 15));
    Map body = {};
    try {
      body = jsonDecode(r.body) as Map;
    } catch (_) {}
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw ApiErr(body['detail']?.toString() ?? 'Login failed (${r.statusCode})', r.statusCode);
    }
    final t = body['access_token']?.toString();
    if (t == null || t.isEmpty) throw const ApiErr('No token');
    return t;
  }

  Future<void> logout() async {
    try {
      await post('/api/admin/mobile/auth/logout');
    } catch (_) {}
  }
}

class ApiErr implements Exception {
  const ApiErr(this.message, [this.code]);
  final String message;
  final int? code;
  @override
  String toString() => message;
}
