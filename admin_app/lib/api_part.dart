part of 'main.dart';

class AdminApi {
  AdminApi(this.token);
  final String? token;

  Uri _uri(String path) => Uri.parse('$_apiBase$path');

  Future<dynamic> getData(String path) async {
    final response = await http.get(_uri(path), headers: {
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    }).timeout(const Duration(seconds: 15));
    return _parse(response);
  }

  Future<dynamic> postData(String path, Map<String, dynamic> payload) async {
    final response = await http.post(_uri(path),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    ).timeout(const Duration(seconds: 15));
    return _parse(response);
  }

  Future<dynamic> patchData(String path, Map<String, dynamic> payload) async {
    final response = await http.patch(_uri(path),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    ).timeout(const Duration(seconds: 15));
    return _parse(response);
  }

  Future<Map<String, dynamic>> get(String path) async {
    final body = await getData(path);
    if (body is Map<String, dynamic>) return body;
    throw const AdminApiException('Сервер вернул неожиданный формат');
  }

  dynamic _parse(http.Response response) {
    dynamic body;
    try {
      body = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body is Map ? body['detail']?.toString() : null;
      throw AdminApiException(detail ?? 'HTTP ${response.statusCode}', statusCode: response.statusCode);
    }
    return body;
  }

  static Future<String> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$_apiBase/api/admin/mobile/auth/login'),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({
        'username': username.trim(),
        'password': password,
        'device_name': 'AlphaVPN Admin Android',
      }),
    ).timeout(const Duration(seconds: 15));
    Map<String, dynamic> body = {};
    try { body = jsonDecode(response.body) as Map<String, dynamic>; } catch (_) {}
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminApiException(body['detail']?.toString() ?? 'API недоступен (HTTP ${response.statusCode})', statusCode: response.statusCode);
    }
    final token = body['access_token']?.toString();
    if (token == null || token.isEmpty) throw const AdminApiException('Сервер не вернул токен');
    return token;
  }

  Future<void> logout() async {
    final response = await http.post(_uri('/api/admin/mobile/auth/logout'), headers: {
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    }).timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminApiException('Ошибка выхода: HTTP ${response.statusCode}', statusCode: response.statusCode);
    }
  }
}

class AdminApiException implements Exception {
  const AdminApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}
