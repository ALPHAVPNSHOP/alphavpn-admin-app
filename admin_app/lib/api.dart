part of 'main.dart';

/// Resolves the API host without the system resolver.
///
/// Operator-side DNS filtering of VPN domains is common in Russia, and a failed
/// lookup makes the whole app unusable. Both DoH endpoints are queried by IP, so
/// they answer even when the system resolver returns nothing; the socket is then
/// opened to that IP while TLS keeps the real hostname for SNI and certificate
/// validation.
class _Doh {
  static String? _ip;
  static DateTime _at = DateTime.fromMillisecondsSinceEpoch(0);

  static Future<String?> resolve(String host) async {
    if (_ip != null && DateTime.now().difference(_at) < const Duration(minutes: 10)) {
      return _ip;
    }
    for (final url in [
      'https://common.dot.dns.yandex.net/dns-query?name=$host&type=A',
      'https://1.1.1.1/dns-query?name=$host&type=A',
      'https://8.8.8.8/resolve?name=$host&type=A',
    ]) {
      try {
        final r = await http
            .get(Uri.parse(url), headers: {'Accept': 'application/dns-json'})
            .timeout(const Duration(seconds: 6));
        final data = jsonDecode(r.body);
        final answers = data is Map ? (data['Answer'] as List? ?? []) : const [];
        for (final a in answers) {
          if (a is Map && a['type'] == 1 && '${a['data']}'.isNotEmpty) {
            _ip = '${a['data']}';
            _at = DateTime.now();
            return _ip;
          }
        }
      } catch (_) {
        // Try the next resolver.
      }
    }
    return null;
  }

  /// True when the phone's own resolver answers. The operator normally allows
  /// its own DNS, so this is the path that works for most users; DoH is only a
  /// fallback for networks that filter the domain.
  static Future<bool> systemResolves(String host) async {
    try {
      final found = await InternetAddress.lookup(host).timeout(const Duration(seconds: 5));
      return found.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<http.Response> send(
    Uri uri,
    Future<http.Response> Function(http.Client) run, {
    bool retryable = false,
    bool skipSystem = false,
  }) async {
    if (!skipSystem && await systemResolves(uri.host)) {
      final plain = http.Client();
      try {
        return await run(plain).timeout(const Duration(seconds: 25));
      } catch (e) {
        // Only safe for reads: a POST may already have reached the server.
        if (!retryable) rethrow;
      } finally {
        plain.close();
      }
    }
    final ip = await resolve(uri.host);
    if (ip == null) {
      throw ApiErr('Не удалось определить адрес ${uri.host}.\n'
          'Телефон не отвечает ни по своему DNS, ни через резервные серверы.\n'
          'Проверьте мобильный интернет или Wi-Fi, отключите «Частный DNS», затем повторите.');
    }
    final httpClient = HttpClient()..findProxy = (u) => 'DIRECT';
    httpClient.connectionFactory = (u, proxyHost, proxyPort) async {
      final task = await Socket.startConnect(ip, u.port);
      if (u.scheme != 'https') {
        return ConnectionTask.fromSocket<Socket>(task.socket, () {});
      }
      final socket = await task.socket;
      final secure = await SecureSocket.secure(socket, host: u.host);
      return ConnectionTask.fromSocket<Socket>(Future<Socket>.value(secure), () {});
    };
    final client = IOClient(httpClient);
    try {
      return await run(client).timeout(const Duration(seconds: 25));
    } finally {
      client.close();
    }
  }
}

class Api {
  Api(this.token);

  /// Plain GET that survives operator DNS filtering, used by the updater.
  static Future<http.Response> fetch(Uri uri) => _Doh.send(
        uri,
        (c) => c.get(uri, headers: {'Accept': 'application/json'}),
        retryable: true,
      );
  final String? token;

  String _compatPath(String path) =>
      path.replaceFirst('/api/admin/mobile/v2/', '/api/admin/mobile/');

  Uri u(String p) => Uri.parse('$kApi${_compatPath(p)}');

  Future<dynamic> get(String path) => _call('GET', path);
  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _call('POST', path, body);
  Future<dynamic> patch(String path, Map<String, dynamic> body) => _call('PATCH', path, body);
  Future<dynamic> delete(String path) => _call('DELETE', path);

  Map<String, String> get _h => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<http.Response> _run(http.Client c, String method, Uri uri, Map<String, dynamic>? body) {
    final headers = {..._h, if (body != null) 'Content-Type': 'application/json'};
    final payload = body == null ? null : jsonEncode(body);
    switch (method) {
      case 'GET':
        return c.get(uri, headers: _h);
      case 'DELETE':
        return c.delete(uri, headers: _h);
      case 'PATCH':
        return c.patch(uri, headers: headers, body: payload);
      default:
        return c.post(uri, headers: headers, body: payload);
    }
  }

  static bool _isHostLookup(Object e) {
    final text = '$e';
    return e is SocketException ||
        text.contains('Failed host lookup') ||
        text.contains('No address associated');
  }

  static ApiErr _network(Object e) {
    if (_isHostLookup(e)) {
      return const ApiErr('Не удалось определить адрес сервера.\n'
          'Проверьте VPN, «Частный DNS» и соединение, затем повторите.');
    }
    if (e is TimeoutException) {
      return const ApiErr('Сервер не ответил вовремя. Повторите попытку.');
    }
    return ApiErr('Нет связи с сервером: $e');
  }

  Future<dynamic> _call(String method, String path, [Map<String, dynamic>? body]) async {
    final uri = u(path);
    http.Response response;
    final client = http.Client();
    try {
      response = await _run(client, method, uri, body).timeout(const Duration(seconds: 15));
    } catch (e) {
      client.close();
      if (!_isHostLookup(e)) throw _network(e);
      response = await _Doh.send(uri, (c) => _run(c, method, uri, body), skipSystem: true);
    }
    return _decode(response);
  }

  dynamic _decode(http.Response r) {
    dynamic body;
    try {
      body = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    if (r.statusCode < 200 || r.statusCode >= 300) {
      final detail = body is Map ? body['detail']?.toString() : null;
      throw ApiErr(detail ?? 'HTTP ${r.statusCode}', r.statusCode);
    }
    return body;
  }

  /// Raw body for endpoints that answer with CSV instead of JSON.
  Future<String> getText(String path) async {
    final uri = u(path);
    http.Response response;
    final client = http.Client();
    try {
      response = await client.get(uri, headers: _h).timeout(const Duration(seconds: 30));
    } catch (e) {
      client.close();
      if (!_isHostLookup(e)) throw _network(e);
      response = await _Doh.send(uri, (c) => c.get(uri, headers: _h), skipSystem: true, retryable: true);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiErr('HTTP ${response.statusCode}', response.statusCode);
    }
    return response.body;
  }

  static Future<String> login(String user, String pass) async {
    final uri = Uri.parse('$kApi/api/admin/mobile/auth/login');
    const headers = {'Content-Type': 'application/json', 'Accept': 'application/json'};
    final payload = jsonEncode({
      'username': user.trim(),
      'password': pass,
      'device_name': 'Alpha Admin Neon',
    });
    Future<http.Response> send(http.Client c) => c.post(uri, headers: headers, body: payload);

    http.Response response;
    final client = http.Client();
    try {
      response = await send(client).timeout(const Duration(seconds: 15));
    } catch (e) {
      client.close();
      if (!_isHostLookup(e)) throw _network(e);
      response = await _Doh.send(uri, send, skipSystem: true);
    }
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body is Map ? body['detail']?.toString() : null;
      throw ApiErr(detail ?? 'HTTP ${response.statusCode}', response.statusCode);
    }
    final t = body is Map ? body['access_token']?.toString() : null;
    if (t == null || t.isEmpty) throw const ApiErr('Сервер не вернул токен');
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
