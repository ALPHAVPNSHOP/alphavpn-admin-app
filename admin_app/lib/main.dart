import 'dart:convert';

// Flutter's Material library remains the supported stable UI toolkit for this app.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const _apiBase = String.fromEnvironment(
  'ALPHA_ADMIN_API_BASE_URL',
  defaultValue: 'https://alphavpnshop.ru',
);

const _bg = Color(0xFF060912);
const _panel = Color(0xFF0D1524);
const _panel2 = Color(0xFF142238);
const _accent = Color(0xFF62F5CF);
const _muted = Color(0xFF9BAFC8);
const _accentBlue = Color(0xFF6F9FFF);
const _accentViolet = Color(0xFFB18CFF);

void main() => runApp(const AlphaAdminApp());

class AlphaAdminApp extends StatelessWidget {
  const AlphaAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AlphaVPN Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Roboto',
        visualDensity: VisualDensity.adaptivePlatformDensity,
        splashFactory: InkSparkle.splashFactory,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.transparent,
        colorScheme: const ColorScheme.dark(
          primary: _accent,
          secondary: Color(0xFF8A7CFF),
          surface: _panel,
          surfaceContainerHighest: _panel2,
          error: Color(0xFFFF7185),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: -.25, color: Colors.white),
        ),
        cardTheme: CardThemeData(
          color: _panel,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: _accent.withValues(alpha: .075)),
          ),
        ),
        dividerTheme: DividerThemeData(color: Colors.white.withValues(alpha: .08), thickness: 1),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: _panel,
          indicatorColor: _accent.withValues(alpha: .15),
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            color: states.contains(WidgetState.selected) ? _accent : _muted,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            fontSize: 11,
          )),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: const Color(0xFF06130F),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: BorderSide(color: Colors.white.withValues(alpha: .14)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _panel2,
          contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide(color: _accent.withValues(alpha: .09)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _accent, width: 1.2),
          ),
        ),
      ),
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          const _AmbientGlow(),
          if (child != null) child,
        ],
      ),
      home: const AppGate(),
    );
  }
}

class AdminApi {
  AdminApi(this.token);
  final String? token;

  Uri _uri(String path) => Uri.parse('$_apiBase$path');

  Future<dynamic> getData(String path) async {
    final response = await http.get(
      _uri(path),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 15));
    dynamic body;
    try {
      body = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body is Map ? body['detail']?.toString() : null;
      throw AdminApiException(
        detail ?? 'Ошибка API: HTTP ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  Future<dynamic> postData(String path, Map<String, dynamic> payload) async {
    final response = await http.post(
      _uri(path),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    ).timeout(const Duration(seconds: 15));
    dynamic body;
    try {
      body = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body is Map ? body['detail']?.toString() : null;
      throw AdminApiException(
        detail ?? 'Ошибка API: HTTP ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  Future<dynamic> patchData(String path, Map<String, dynamic> payload) async {
    final response = await http.patch(
      _uri(path),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode(payload),
    ).timeout(const Duration(seconds: 15));
    dynamic body;
    try {
      body = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    } catch (_) {
      body = <String, dynamic>{};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body is Map ? body['detail']?.toString() : null;
      throw AdminApiException(
        detail ?? 'Ошибка API: HTTP ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  Future<Map<String, dynamic>> get(String path) async {
    final body = await getData(path);
    if (body is Map<String, dynamic>) return body;
    throw const AdminApiException('Сервер вернул неожиданный формат данных');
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
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      // A non-JSON response is reported as an API availability error below.
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminApiException(
        body['detail']?.toString() ??
            'Административный API пока недоступен (HTTP ${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
    final token = body['access_token']?.toString();
    if (token == null || token.isEmpty) {
      throw const AdminApiException('Сервер не вернул токен администратора');
    }
    return token;
  }

  Future<void> logout() async {
    final response = await http.post(
      _uri('/api/admin/mobile/auth/logout'),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      Map<String, dynamic> body = {};
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        // Use the HTTP status when the server does not return JSON.
      }
      throw AdminApiException(
        body['detail']?.toString() ?? 'Ошибка выхода: HTTP ${response.statusCode}',
        statusCode: response.statusCode,
      );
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

class AppGate extends StatefulWidget {
  const AppGate({super.key});
  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  static const _storage = FlutterSecureStorage();
  String? _token;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    String? value;
    try {
      value = await _storage.read(key: 'admin_access_token');
      if (value != null && value.isNotEmpty) {
        try {
          await AdminApi(value).get('/api/admin/mobile/auth/me');
        } on AdminApiException catch (error) {
          if (error.statusCode == 401 || error.statusCode == 403) {
            await _storage.delete(key: 'admin_access_token');
            value = null;
          }
        }
      } else {
        value = null;
      }
    } catch (_) {
      // Keep the token during temporary network/API outages.
    }
    if (!mounted) return;
    setState(() {
      _token = value;
      _loading = false;
    });
  }

  Future<void> _signIn(String email, String password) async {
    final value = await AdminApi.login(email, password);
    await _storage.write(key: 'admin_access_token', value: value);
    if (mounted) setState(() => _token = value);
  }

  Future<void> _signOut() async {
    final current = _token;
    try {
      if (current != null) await AdminApi(current).logout();
    } catch (_) {
      // Always clear local credentials, even if the server is unreachable.
    } finally {
      await _storage.delete(key: 'admin_access_token');
      if (mounted) setState(() => _token = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _token == null
        ? LoginScreen(onLogin: _signIn)
        : AdminHome(token: _token!, onLogout: _signOut);
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.onLogin, super.key});
  final Future<void> Function(String, String) onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  Future<void> _submit() async {
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Введите логин и пароль');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onLogin(_username.text, _password.text);
    } catch (e) {
      if (mounted) { setState(() => _error = e.toString()); }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_accent, Color(0xFF75A7FF)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.withValues(alpha: .2)),
                      boxShadow: [
                        BoxShadow(color: _accent.withValues(alpha: .2), blurRadius: 28, offset: const Offset(0, 10)),
                      ],
                    ),
                    child: const Icon(Icons.shield_rounded, color: Color(0xFF07130F), size: 40),
                  ),
                  const SizedBox(height: 28),
                  const Text('ALPHA VPN', style: TextStyle(
                    color: _accent, letterSpacing: 4, fontWeight: FontWeight.w800,
                  )),
                  const SizedBox(height: 8),
                  const Text('Панель администратора',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  const Text('Защищённый вход для управления сервисом',
                    style: TextStyle(color: _muted)),
                  const SizedBox(height: 30),
                  TextField(
                    controller: _username,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    decoration: const InputDecoration(
                      labelText: 'Логин администратора',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _busy ? null : _submit(),
                    decoration: InputDecoration(
                      labelText: 'Пароль',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!, style: const TextStyle(color: Color(0xFFFF8292))),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: _bg,
                      padding: const EdgeInsets.symmetric(vertical: 17),
                    ),
                    child: _busy
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Войти', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 18),
                  const Text('Доступ только для авторизованных администраторов.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminHome extends StatefulWidget {
  const AdminHome({required this.token, required this.onLogout, super.key});
  final String token;
  final Future<void> Function() onLogout;

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _index = 0;
  final Map<String, String> _sectionQueries = <String, String>{};
  static const _sections = [
    AdminSection('Обзор', Icons.grid_view_rounded, 'overview'),
    AdminSection('Пользователи', Icons.people_alt_outlined, 'users'),
    AdminSection('Подписки', Icons.card_membership_outlined, 'subscriptions'),
    AdminSection('Платежи', Icons.payments_outlined, 'payments'),
    AdminSection('VPN-серверы', Icons.dns_outlined, 'servers'),
    AdminSection('Поддержка', Icons.support_agent, 'support'),
    AdminSection('Уведомления', Icons.notifications_none, 'notifications'),
    AdminSection('Журнал действий', Icons.receipt_long_outlined, 'audit'),
    AdminSection('Настройки приложения', Icons.tune, 'settings'),
  ];

  int get _mobileSelectedIndex {
    if (_index == 0) return 0;
    if (_index == 1) return 1;
    if (_index == 2) return 2;
    if (_index == 4) return 3;
    return 4;
  }

  Future<void> _showMoreSections() async {
    const indexes = [3, 5, 6, 7, 8];
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .82,
        child: Container(
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: _accent.withValues(alpha: .16)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(
                  width: 42, height: 4, margin: const EdgeInsets.only(top: 12, bottom: 18),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(9)),
                )),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 5),
                  child: Text('ЦЕНТР УПРАВЛЕНИЯ', style: TextStyle(
                    color: _accent, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900,
                  )),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text('Все разделы панели', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 7, 20, 16),
                  child: Text('Быстрый доступ к инструментам AlphaVPN', style: TextStyle(color: _muted, fontSize: 12)),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.65,
                    ),
                    itemCount: indexes.length,
                    itemBuilder: (context, i) {
                      final index = indexes[i];
                      final item = _sections[index];
                      final selected = _index == index;
                      return Material(
                        color: selected ? _accent.withValues(alpha: .13) : _panel2,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.pop(sheetContext, index),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: selected ? _accent.withValues(alpha: .45) : Colors.white.withValues(alpha: .06)),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Icon(item.icon, color: _accent, size: 23),
                              Row(children: [
                                Expanded(child: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
                                const Icon(Icons.arrow_forward_rounded, color: _muted, size: 15),
                              ]),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected != null && mounted) setState(() => _index = selected);
  }


  Future<void> _showGlobalSearch() async {
    final controller = TextEditingController();
    var loading = false;
    String? error;
    final results = <Map<String, dynamic>>[];
    Future<void> runSearch(StateSetter setDialogState) async {
      final query = controller.text.trim();
      if (query.isEmpty) {
        setDialogState(() => error = 'Введите поисковый запрос.');
        return;
      }
      setDialogState(() { loading = true; error = null; results.clear(); });
      try {
        final api = AdminApi(widget.token);
        final encoded = Uri(queryParameters: {'q_': query, 'limit': '8', 'offset': '0'}).query;
        const targets = <(int, String, String)>[
          (1, 'users', '/api/admin/mobile/users'),
          (2, 'subscriptions', '/api/admin/mobile/subscriptions'),
          (3, 'payments', '/api/admin/mobile/orders'),
        ];
        for (final target in targets) {
          final data = await api.get('${target.$3}?$encoded');
          final raw = data['items'];
          if (raw is List) {
            for (final value in raw.whereType<Map>().take(8)) {
              final row = Map<String, dynamic>.from(value);
              final id = row['id']?.toString() ?? '';
              final title = row['email']?.toString() ??
                  row['username']?.toString() ??
                  row['remnawave_username']?.toString() ??
                  '${target.$2 == 'payments' ? 'Заказ' : 'Запись'} #$id';
              final detail = [
                if (id.isNotEmpty) 'ID: $id',
                if (row['status'] != null) 'Статус: ${row['status']}',
                if (row['created_at'] != null) row['created_at'].toString(),
              ].join(' · ');
              results.add({'index': target.$1, 'title': title,
                'subtitle': detail.isEmpty ? target.$2 : detail});
            }
          }
        }
        if (results.isEmpty) error = 'Ничего не найдено.';
      } catch (e) {
        error = 'Ошибка поиска: $e';
      } finally {
        setDialogState(() => loading = false);
      }
    }

    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: _panel,
          title: const Text('Глобальный поиск'),
          content: SizedBox(
            width: 480,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => runSearch(setDialogState),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Email, ID клиента, подписки или заказа',
                ),
              ),
              const SizedBox(height: 12),
              if (loading) const LinearProgressIndicator(),
              if (error != null) Align(
                alignment: Alignment.centerLeft,
                child: Text(error!, style: const TextStyle(color: Color(0xFFFF8292))),
              ),
              if (!loading && results.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = results[index];
                      return ListTile(
                        dense: true,
                        leading: Icon(_sections[item['index'] as int].icon, color: _accent),
                        title: Text(item['title']?.toString() ?? 'Запись'),
                        subtitle: Text(item['subtitle']?.toString() ?? ''),
                        onTap: () => Navigator.pop(dialogContext, {
                          'index': item['index'], 'query': controller.text.trim(),
                        }),
                      );
                    },
                  ),
                ),
              if (!loading && results.isEmpty && error == null)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Введите запрос и нажмите «Найти».', style: TextStyle(color: _muted)),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: loading ? null : () => Navigator.pop(dialogContext), child: const Text('Закрыть')),
            FilledButton(
              onPressed: loading ? null : () => runSearch(setDialogState),
              child: const Text('Найти'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (selected != null && mounted) {
      final index = selected['index'] as int;
      final query = selected['query']?.toString() ?? '';
      setState(() {
        _sectionQueries[_sections[index].keyName] = query;
        _index = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final section = _sections[_index];
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_accent, Color(0xFF75A7FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
                boxShadow: [
                  BoxShadow(color: _accent.withValues(alpha: .18), blurRadius: 18, spreadRadius: 1),
                ],
              ),
              child: const Icon(Icons.shield_rounded, color: Color(0xFF07130F), size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ALPHA VPN', style: TextStyle(
                    fontSize: 10, letterSpacing: 2.2, color: _accent, fontWeight: FontWeight.w900,
                  )),
                  Text(section.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (wide)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 17),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _accent.withValues(alpha: .18)),
              ),
              child: const Row(children: [
                Icon(Icons.circle, size: 7, color: _accent),
                SizedBox(width: 7),
                Text('ADMIN', style: TextStyle(fontSize: 10, letterSpacing: 1.2,
                  fontWeight: FontWeight.w900, color: _accent)),
              ]),
            ),
          IconButton(
            tooltip: 'Глобальный поиск',
            onPressed: _showGlobalSearch,
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: 'Выйти из панели',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bg, Color(0xFF0A1424), _bg],
          ),
        ),
        child: Row(
          children: [
            if (wide)
              Container(
                width: 206,
                margin: const EdgeInsets.fromLTRB(12, 8, 0, 12),
                decoration: BoxDecoration(
                  color: _panel.withValues(alpha: .92),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withValues(alpha: .06)),
                ),
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(18, 22, 18, 14),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text('УПРАВЛЕНИЕ', style: TextStyle(
                          color: _muted, fontSize: 10, letterSpacing: 1.8,
                          fontWeight: FontWeight.w900,
                        )),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        itemCount: _sections.length,
                        itemBuilder: (context, index) {
                          final item = _sections[index];
                          final selected = _index == index;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Material(
                              color: selected ? _accent.withValues(alpha: .12) : Colors.transparent,
                              borderRadius: BorderRadius.circular(13),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(13),
                                onTap: () => setState(() => _index = index),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color: selected ? _accent.withValues(alpha: .24) : Colors.transparent,
                                    ),
                                  ),
                                  child: Row(children: [
                                    Icon(item.icon, size: 19, color: selected ? _accent : _muted),
                                    const SizedBox(width: 11),
                                    Expanded(child: Text(item.title, maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: selected ? Colors.white : _muted,
                                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                      ))),
                                    if (selected) const Icon(Icons.chevron_right, size: 17, color: _accent),
                                  ]),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _panel2,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(children: [
                          Icon(Icons.verified_user_outlined, size: 17, color: _accent),
                          SizedBox(width: 8),
                          Expanded(child: Text('Защищённая сессия', style: TextStyle(
                            fontSize: 10, color: _muted, fontWeight: FontWeight.w600,
                          ))),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _index == 0
                    ? OverviewPage(
                        key: const ValueKey('overview'),
                        token: widget.token,
                        onNavigate: (index) => setState(() => _index = index),
                      )
                    : section.keyName == 'support'
                        ? SupportPage(key: const ValueKey('support'), token: widget.token)
                        : {'servers', 'notifications', 'settings'}.contains(section.keyName)
                            ? _StatusPage(key: ValueKey(section.keyName), section: section, token: widget.token)
                            : _ModulePage(key: ValueKey(section.keyName), section: section, token: widget.token, initialQuery: _sectionQueries[section.keyName]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: !wide
          ? NavigationBar(
              height: 70,
              selectedIndex: _mobileSelectedIndex,
              onDestinationSelected: (value) {
                if (value == 4) {
                  _showMoreSections();
                } else {
                  const indexes = [0, 1, 2, 4];
                  setState(() => _index = indexes[value]);
                }
              },
              destinations: const [
                NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Обзор'),
                NavigationDestination(icon: Icon(Icons.people_alt_outlined), selectedIcon: Icon(Icons.people_alt), label: 'Клиенты'),
                NavigationDestination(icon: Icon(Icons.vpn_key_outlined), selectedIcon: Icon(Icons.vpn_key), label: 'Подписки'),
                NavigationDestination(icon: Icon(Icons.dns_outlined), selectedIcon: Icon(Icons.dns), label: 'Узлы'),
                NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Ещё'),
              ],
            )
          : null,
    );
  }
}

class AdminSection {
  const AdminSection(this.title, this.icon, this.keyName);
  final String title;
  final IconData icon;
  final String keyName;
}

class OverviewPage extends StatefulWidget {
  const OverviewPage({required this.token, required this.onNavigate, super.key});
  final String token;
  final ValueChanged<int> onNavigate;

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await AdminApi(widget.token).get('/api/admin/mobile/overview');
      if (mounted) setState(() => _data = result);
    } catch (e) {
      if (mounted) { setState(() => _error = e.toString()); }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final orders = _data?['orders'] is Map<String, dynamic>
        ? _data!['orders'] as Map<String, dynamic>
        : <String, dynamic>{};
    final users = _data?['users'] is Map<String, dynamic>
        ? _data!['users'] as Map<String, dynamic>
        : <String, dynamic>{};
    final cards = [
      ('Пользователи', Icons.people_alt_outlined, users['total']),
      ('Всего заказов', Icons.shopping_bag_outlined, orders['total']),
      ('Оплачено заказов', Icons.verified_outlined, orders['paid']),
      ('Выручка', Icons.payments_outlined, orders['revenue']),
    ];
    final totalOrders = num.tryParse(orders['total']?.toString() ?? '') ?? 0;
    final paidOrders = num.tryParse(orders['paid']?.toString() ?? '') ?? 0;
    final paidRatio = totalOrders > 0 ? (paidOrders / totalOrders).clamp(0.0, 1.0) : 0.0;
    final paidPercent = (paidRatio * 100).round();
    final apiConnected = _data != null && _error == null;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF173B42), Color(0xFF17243A), Color(0xFF211F3D)],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _accent.withValues(alpha: .18)),
              boxShadow: [
                BoxShadow(color: _accent.withValues(alpha: .06), blurRadius: 28, offset: const Offset(0, 10)),
              ],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('ОПЕРАЦИОННЫЙ ЦЕНТР', style: TextStyle(
                  color: _accent, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900,
                ))),
                IconButton(
                  onPressed: _loading ? null : _load,
                  tooltip: 'Обновить показатели',
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .08)),
                ),
              ]),
              const SizedBox(height: 7),
              const Text('AlphaVPN Control', style: TextStyle(
                fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -.5,
              )),
              const SizedBox(height: 6),
              Text(apiConnected ? 'Показатели получены из административного API.' :
                _error != null ? 'Нет соединения с API. Проверьте подключение и повторите запрос.' :
                'Устанавливаем защищённое соединение с административным API.',
                style: const TextStyle(color: Color(0xFFB7C7D9), height: 1.4)),
              const SizedBox(height: 15),
              Row(children: [
                Icon(apiConnected ? Icons.shield_outlined : _error != null ? Icons.warning_amber_rounded : Icons.sync_rounded,
                  size: 15, color: apiConnected ? _accent : const Color(0xFFFFB36B)),
                const SizedBox(width: 7),
                Text(apiConnected ? 'API НА СВЯЗИ' : _error != null ? 'НЕТ СОЕДИНЕНИЯ С API' : 'ПОДКЛЮЧЕНИЕ К API',
                  style: TextStyle(fontSize: 9, letterSpacing: 1.1,
                    color: apiConnected ? _accent : const Color(0xFFFFB36B),
                    fontWeight: FontWeight.w900)),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF3A202B),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Нет данных от административного API',
                  style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(_error!, style: const TextStyle(color: Color(0xFFFFB3BE))),
                const SizedBox(height: 8),
                const Text('Показатели не подменяются тестовыми значениями.',
                  style: TextStyle(color: _muted, fontSize: 12)),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Повторить'),
                  ),
                ),
              ]),
            ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cards.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.sizeOf(context).width > 900 ? 4 : 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              // Fixed card height prevents RenderFlex overflow on compact phones.
              mainAxisExtent: 140,
            ),
            itemBuilder: (context, i) {
              final item = cards[i];
              return _StatCard(
                title: item.$1,
                icon: item.$2,
                value: item.$3 == null ? '—' : item.$3.toString(),
              );
            },
          ),
          if (orders['total'] != null && orders['paid'] != null) ...[
            const SizedBox(height: 18),
            Card(
              color: _panel,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Конверсия оплат', style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w900,
                          )),
                          const SizedBox(height: 6),
                          Text('$paidOrders из $totalOrders заказов оплачено',
                            style: const TextStyle(color: _muted, fontSize: 12)),
                          const SizedBox(height: 8),
                          Text('$paidPercent% оплаченных заказов', style: const TextStyle(
                            color: _accent, fontWeight: FontWeight.w900, fontSize: 13,
                          )),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 76,
                      height: 76,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: paidRatio.toDouble(),
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              backgroundColor: _panel2,
                              color: _accent,
                            ),
                          ),
                          Text('$paidPercent%', style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 15,
                          )),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          Row(children: [
            const Expanded(child: Text('Быстрый доступ', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900))),
            Text('ИНСТРУМЕНТЫ', style: TextStyle(color: _muted.withValues(alpha: .8), fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 11),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: MediaQuery.sizeOf(context).width > 650 ? 4 : 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.15,
            children: [
              _QuickAction(icon: Icons.people_alt_rounded, title: 'Клиенты', subtitle: 'Поиск и управление', onTap: () => widget.onNavigate(1)),
              _QuickAction(icon: Icons.vpn_key_rounded, title: 'Подписки', subtitle: 'Доступы и лимиты', onTap: () => widget.onNavigate(2)),
              _QuickAction(icon: Icons.payments_rounded, title: 'Платежи', subtitle: 'История операций', onTap: () => widget.onNavigate(3)),
              _QuickAction(icon: Icons.dns_rounded, title: 'VPN-серверы', subtitle: 'Состояние узлов', onTap: () => widget.onNavigate(4)),
              _QuickAction(icon: Icons.support_agent_rounded, title: 'Поддержка', subtitle: 'Обращения клиентов', onTap: () => widget.onNavigate(5)),
              _QuickAction(icon: Icons.notifications_active_outlined, title: 'Уведомления', subtitle: 'Каналы и статусы', onTap: () => widget.onNavigate(6)),
              _QuickAction(icon: Icons.manage_search_rounded, title: 'Аудит', subtitle: 'Журнал действий', onTap: () => widget.onNavigate(7)),
              _QuickAction(icon: Icons.tune_rounded, title: 'Настройки', subtitle: 'Параметры системы', onTap: () => widget.onNavigate(8)),
            ],
          ),
          if (_data?['recent'] is List && (_data!['recent'] as List).isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text('Последние заказы',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...(_data!['recent'] as List).take(10).map((raw) {
              final order = raw is Map ? raw : <String, dynamic>{};
              final id = order['id']?.toString() ?? '—';
              final status = order['status']?.toString() ?? '—';
              final amount = order['amount']?.toString() ?? '—';
              final email = order['email']?.toString() ?? '';
              return Card(
                color: _panel,
                child: ListTile(
                  title: Text('Заказ #$id'),
                  subtitle: Text(email.isEmpty ? 'Статус: $status' : '$email · $status'),
                  trailing: Text(amount),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: _panel,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white.withValues(alpha: .07)),
        ),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: _accent.withValues(alpha: .11), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: _accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: _muted)),
          ])),
          const Icon(Icons.chevron_right_rounded, size: 17, color: _muted),
        ]),
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.icon, required this.value});
  final String title;
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_panel2, _panel],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .075)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 16, offset: const Offset(0, 7)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: _accent, size: 19),
          ),
          const Spacer(),
          const Icon(Icons.north_east_rounded, color: Color(0xFF63758D), size: 15),
        ]),
        const Spacer(),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -.5)),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

class _StatusPage extends StatefulWidget {
  const _StatusPage({required this.section, required this.token, super.key});
  final AdminSection section;
  final String token;
  @override
  State<_StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<_StatusPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};
  final Map<String, TextEditingController> _settingControllers = {};
  final Set<String> _savingSettings = {};

  String get _endpoint => switch (widget.section.keyName) {
    'servers' => '/api/admin/mobile/servers',
    'notifications' => '/api/admin/mobile/notifications',
    _ => '/api/admin/mobile/settings',
  };

  @override
  void initState() { super.initState(); _load(); }

  @override
  void dispose() {
    for (final controller in _settingControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await AdminApi(widget.token).get(_endpoint);
      if (mounted) {
        final nextControllers = <String, TextEditingController>{};
        final rawEditable = result['editable'];
        if (rawEditable is List) {
          for (final raw in rawEditable.whereType<Map>()) {
            final item = Map<String, dynamic>.from(raw);
            final key = item['key']?.toString() ?? '';
            if (key.isEmpty || item['type'] != 'int') continue;
            final current = item['value'] ?? item['default'] ?? '';
            nextControllers[key] = TextEditingController(text: current.toString());
          }
        }
        setState(() {
          for (final controller in _settingControllers.values) {
            controller.dispose();
          }
          _settingControllers
            ..clear()
            ..addAll(nextControllers);
          _data = result;
        });
      }
    } catch (e) {
      if (mounted) { setState(() => _error = e.toString()); }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveSetting(Map<String, dynamic> item) async {
    final key = item['key']?.toString() ?? '';
    final controller = _settingControllers[key];
    final value = int.tryParse(controller?.text.trim() ?? '');
    final min = (item['min'] as num?)?.toInt();
    final max = (item['max'] as num?)?.toInt();
    if (key.isEmpty || controller == null || value == null ||
        min == null || max == null || value < min || value > max) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Введите целое число в диапазоне ${min ?? "?"}–${max ?? "?"}'),
      ));
      return;
    }
    setState(() => _savingSettings.add(key));
    try {
      final result = await AdminApi(widget.token).patchData(
        '/api/admin/mobile/settings',
        {'values': {key: value}},
      );
      final updated = result is Map ? result['editable'] : null;
      if (updated is List && mounted) {
        Map<String, dynamic>? saved;
        for (final raw in updated.whereType<Map>()) {
          final candidate = Map<String, dynamic>.from(raw);
          if (candidate['key']?.toString() == key) {
            saved = candidate;
            break;
          }
        }
        setState(() {
          _data = {..._data, 'editable': updated};
          final actual = saved?['value'];
          if (actual != null) _settingControllers[key]?.text = actual.toString();
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Настройка «${item['label'] ?? key}» сохранена')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _savingSettings.remove(key));
    }
  }

  String _pretty(String key) {
    final words = key.replaceAll('_', ' ').replaceAll('-', ' ');
    return words.isEmpty ? key : '${words[0].toUpperCase()}${words.substring(1)}';
  }

  String _display(dynamic value) {
    if (value == null) return '—';
    if (value is bool) return value ? 'Подключено' : 'Не подключено';
    if (value is Map || value is List) return const JsonEncoder.withIndent('  ').convert(value);
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _data.entries
        .where((e) => !{'ok', 'status', 'editable'}.contains(e.key)).toList();
    final editable = _data['editable'] is List
        ? (_data['editable'] as List).whereType<Map>().toList()
        : <Map>[];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(children: [
            Icon(widget.section.icon, color: _accent, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(widget.section.title,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800))),
            IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
          ]),
          const SizedBox(height: 8),
          Text(switch (widget.section.keyName) {
            'servers' => 'Состояние backend, базы данных и локальных ресурсов. Без внешних сетевых проверок.',
            'notifications' => 'Фактическое состояние каналов доставки. Push-доставка не подключена.',
            _ => 'Статусы интеграций и редактируемые числовые параметры. Секреты и токены не отображаются.',
          }, style: const TextStyle(color: _muted)),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Card(
            color: const Color(0xFF3A202B),
            child: ListTile(title: const Text('Не удалось получить состояние'),
              subtitle: Text(_error!), trailing: IconButton(onPressed: _load, icon: const Icon(Icons.refresh))),
          ),
          if (!_loading && _error == null && _data.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Text('Нет данных от API')),
          ...entries.map((entry) => Card(
            color: _panel,
            child: ListTile(
              title: Text(_pretty(entry.key), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(_display(entry.value), style: const TextStyle(color: _muted)),
              leading: Icon(entry.value == true ? Icons.check_circle_outline : Icons.info_outline,
                color: entry.value == true ? _accent : _muted),
            ),
          )),
          if (widget.section.keyName == 'settings' && editable.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Редактируемые параметры',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...editable.map((raw) {
              final item = Map<String, dynamic>.from(raw);
              final key = item['key']?.toString() ?? '';
              final controller = _settingControllers[key];
              final min = item['min'] ?? '—';
              final max = item['max'] ?? '—';
              return Card(
                color: _panel,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item['label']?.toString() ?? _pretty(key),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('Допустимый диапазон: $min–$max',
                      style: const TextStyle(color: _muted, fontSize: 12)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: controller,
                      enabled: controller != null && !_savingSettings.contains(key),
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Значение'),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: controller == null || _savingSettings.contains(key)
                            ? null : () => _saveSetting(item),
                        icon: _savingSettings.contains(key)
                            ? const SizedBox(width: 16, height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.save_outlined),
                        label: const Text('Сохранить'),
                      ),
                    ),
                  ]),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class SupportPage extends StatefulWidget {
  const SupportPage({required this.token, super.key});
  final String token;
  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _tickets = [];
  String _filter = 'all';

  String get _listPath => '/api/admin/mobile/support/tickets?limit=50'
      '${_filter == 'all' ? '' : '&status=$_filter'}';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await AdminApi(widget.token).get(_listPath);
      final raw = result['items'];
      if (mounted) {
        setState(() => _tickets = raw is List
            ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
            : []);
      }
    } catch (e) {
      if (mounted) { setState(() => _error = e.toString()); }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openTicket(Map<String, dynamic> ticket) async {
    final id = ticket['id']?.toString();
    if (id == null || id.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (context) => _TicketDetail(token: widget.token, ticketId: id,
        onChanged: _load),
    );
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Поддержка', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text('Обращения клиентов и ответы администратора.', style: TextStyle(color: _muted)),
      const SizedBox(height: 14),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'all', label: Text('Все')),
          ButtonSegment(value: 'open', label: Text('Открытые')),
          ButtonSegment(value: 'answered', label: Text('Ответили')),
          ButtonSegment(value: 'closed', label: Text('Закрытые')),
        ],
        selected: {_filter},
        onSelectionChanged: (v) { setState(() => _filter = v.first); _load(); },
      ),
      if (_loading) const Padding(padding: EdgeInsets.only(top: 14), child: LinearProgressIndicator()),
      if (_error != null) Card(color: const Color(0xFF3A202B), child: ListTile(
        title: const Text('Ошибка загрузки'), subtitle: Text(_error!),
        trailing: IconButton(onPressed: _load, icon: const Icon(Icons.refresh)))),
      if (!_loading && _error == null && _tickets.isEmpty)
        const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('Обращений нет'))),
      ..._tickets.map((t) => Card(color: _panel, child: ListTile(
        onTap: () => _openTicket(t),
        leading: const Icon(Icons.support_agent, color: _accent),
        title: Text(t['subject']?.toString() ?? 'Обращение',
          maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${t['email'] ?? 'Без email'} · ${t['status'] ?? '—'}\n${t['created_at'] ?? ''}',
          maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
      ))),
    ]),
  );
}

class _TicketDetail extends StatefulWidget {
  const _TicketDetail({required this.token, required this.ticketId, required this.onChanged});
  final String token;
  final String ticketId;
  final Future<void> Function() onChanged;
  @override
  State<_TicketDetail> createState() => _TicketDetailState();
}

class _TicketDetailState extends State<_TicketDetail> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Map<String, dynamic> _ticket = {};
  List<Map<String, dynamic>> _messages = [];
  final _message = TextEditingController();

  String get _path => '/api/admin/mobile/support/tickets/${Uri.encodeComponent(widget.ticketId)}';

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _message.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await AdminApi(widget.token).get(_path);
      final raw = data['messages'];
      if (mounted) {
        setState(() {
          _ticket = data['ticket'] is Map ? Map<String, dynamic>.from(data['ticket']) : {};
          _messages = raw is List ? raw.whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e)).toList() : [];
        });
      }
    } catch (e) { if (mounted) { setState(() => _error = e.toString()); } }
    finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _reply() async {
    final message = _message.text.trim();
    if (message.isEmpty || message.length > 4000) return;
    setState(() => _busy = true);
    try {
      await AdminApi(widget.token).postData('$_path/reply', {'message': message});
      _message.clear();
      await _load();
      await widget.onChanged();
    } catch (e) { if (mounted) { setState(() => _error = e.toString()); } }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _close() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('Закрыть обращение?'),
        content: const Text('После закрытия клиентское обращение будет помечено как завершённое.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Закрыть тикет')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await AdminApi(widget.token).postData('$_path/close', {});
      await _load();
      await widget.onChanged();
    } catch (e) { if (mounted) { setState(() => _error = e.toString()); } }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final closed = _ticket['status']?.toString() == 'closed';
    return SafeArea(child: Padding(
      padding: EdgeInsets.only(left: 18, right: 18, top: 8,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 18),
      child: SizedBox(height: MediaQuery.sizeOf(context).height * .82,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_ticket['subject']?.toString() ?? 'Обращение #${widget.ticketId}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('${_ticket['email'] ?? ''} · ${_ticket['status'] ?? ''}',
            style: const TextStyle(color: _muted)),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(_error!, style: const TextStyle(color: Color(0xFFFF8292)))),
          Expanded(child: ListView(
            children: _messages.map((m) {
              final admin = m['author']?.toString() == 'admin';
              return Align(alignment: admin ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 520),
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: admin ? _panel2 : const Color(0xFF202C40),
                    borderRadius: BorderRadius.circular(14)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(admin ? 'Администратор' : 'Клиент',
                      style: const TextStyle(color: _accent, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text(m['body']?.toString() ?? ''),
                    const SizedBox(height: 4),
                    Text(m['created_at']?.toString() ?? '',
                      style: const TextStyle(color: _muted, fontSize: 10)),
                  ]),
                ));
            }).toList(),
          )),
          if (!closed) ...[
            TextField(controller: _message, minLines: 2, maxLines: 4,
              maxLength: 4000, decoration: const InputDecoration(hintText: 'Ответ клиенту')),
            const SizedBox(height: 8),
            Row(children: [
              OutlinedButton(onPressed: _busy ? null : _close, child: const Text('Закрыть')),
              const Spacer(),
              FilledButton.icon(onPressed: _busy ? null : _reply,
                icon: const Icon(Icons.send), label: const Text('Ответить')),
            ]),
          ] else const Text('Обращение закрыто', style: TextStyle(color: _muted)),
        ]),
      ),
    ));
  }
}

class _ModulePage extends StatefulWidget {
  const _ModulePage({required this.section, required this.token, this.initialQuery, super.key});
  final AdminSection section;
  final String token;
  final String? initialQuery;

  @override
  State<_ModulePage> createState() => _ModulePageState();
}

class _ModulePageState extends State<_ModulePage> {
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _records = [];
  final _search = TextEditingController();
  String _userStatus = 'all';
  String _subscriptionStatus = '';
  String _paymentSort = 'created_desc';
  Map<String, String> _paymentFilters = {};
  final Set<String> _selectedUsers = <String>{};
  int _offset = 0;
  int _total = 0;
  bool _bulkBusy = false;
  static const int _pageSize = 50;

  static const _readSections = {'users', 'subscriptions', 'payments', 'audit'};
  bool get _hasReadApi => _readSections.contains(widget.section.keyName);

  static const _descriptions = <String, String>{
    'users': 'Список клиентов из административной базы.',
    'subscriptions': 'Подписки, связанные с пользователями Remnawave.',
    'payments': 'Заказы и статусы оплат. Изменение платежей отключено.',
    'servers': 'Состояние backend, базы данных и локальных ресурсов сервера.',
    'support': 'Очередь обращений, переписка, ответы и закрытие тикетов.',
    'notifications': 'Состояние настроенных каналов доставки. Отправка push не подключена.',
    'audit': 'История административных действий.',
    'settings': 'Статусы интеграций и безопасные числовые настройки из серверного белого списка.',
  };

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery ?? '';
    if (_hasReadApi) _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _endpoint() {
    final query = _search.text.trim();
    final params = <String, String>{'limit': '$_pageSize', 'offset': '$_offset'};
    switch (widget.section.keyName) {
      case 'users':
        if (query.isNotEmpty) params['q_'] = query;
        params['status'] = _userStatus;
        return '/api/admin/mobile/users?${Uri(queryParameters: params).query}';
      case 'payments':
        if (query.isNotEmpty) params['q_'] = query;
        params.addAll(_paymentFilters);
        params['sort'] = _paymentSort;
        return '/api/admin/mobile/orders?${Uri(queryParameters: params).query}';
      case 'subscriptions':
        if (query.isNotEmpty) params['q_'] = query;
        if (_subscriptionStatus.isNotEmpty) params['status'] = _subscriptionStatus;
        return '/api/admin/mobile/subscriptions?${Uri(queryParameters: params).query}';
      case 'audit':
        return '/api/admin/mobile/audit?limit=50';
      default:
        return '';
    }
  }

  Future<void> _showPaymentFilters() async {
    const labels = <String, String>{
      'status': 'Статус (например paid)',
      'provider': 'Провайдер',
      'plan_id': 'ID тарифа',
      'user_id': 'ID пользователя',
      'date_from': 'Дата с (YYYY-MM-DD)',
      'date_to': 'Дата по (YYYY-MM-DD)',
      'amount_min': 'Сумма от',
      'amount_max': 'Сумма до',
    };
    final fields = <String, TextEditingController>{
      for (final entry in labels.entries)
        entry.key: TextEditingController(text: _paymentFilters[entry.key] ?? ''),
    };
    var selectedSort = _paymentSort;
    try {
      final result = await showDialog<Map<String, String>?>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: _panel,
            title: const Text('Фильтры платежей'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ...fields.entries.map((entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: entry.value,
                        keyboardType: {'amount_min', 'amount_max', 'user_id'}.contains(entry.key)
                            ? TextInputType.number : TextInputType.text,
                        decoration: InputDecoration(labelText: labels[entry.key]),
                      ),
                    )),
                    InputDecorator(
                      decoration: const InputDecoration(labelText: 'Сортировка'),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: selectedSort,
                          items: const [
                            DropdownMenuItem(value: 'created_desc', child: Text('Новые сначала')),
                            DropdownMenuItem(value: 'created_asc', child: Text('Старые сначала')),
                            DropdownMenuItem(value: 'amount_desc', child: Text('Сумма: по убыванию')),
                            DropdownMenuItem(value: 'amount_asc', child: Text('Сумма: по возрастанию')),
                          ],
                          onChanged: (value) {
                            if (value != null) setDialogState(() => selectedSort = value);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, <String, String>{'__clear__': '1'}),
                child: const Text('Сбросить'),
              ),
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Отмена')),
              FilledButton(
                onPressed: () {
                  final values = <String, String>{'__sort__': selectedSort};
                  for (final entry in fields.entries) {
                    final value = entry.value.text.trim();
                    if (value.isNotEmpty) values[entry.key] = value;
                  }
                  Navigator.pop(dialogContext, values);
                },
                child: const Text('Применить'),
              ),
            ],
          ),
        ),
      );
      if (result == null || !mounted) return;
      setState(() {
        if (result['__clear__'] == '1') {
          _paymentFilters = {};
          _paymentSort = 'created_desc';
        } else {
          _paymentSort = result['__sort__'] ?? 'created_desc';
          _paymentFilters = Map.fromEntries(
            result.entries.where((entry) => !entry.key.startsWith('__')),
          );
        }
      });
      await _load();
    } finally {
      for (final controller in fields.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await AdminApi(widget.token).getData(_endpoint());
      final List<dynamic> rows;
      if (result is List) {
        rows = result;
      } else if (result is Map && result['items'] is List) {
        rows = result['items'] as List;
      } else {
        rows = const [];
      }
      if (mounted) {
        setState(() {
          _records = rows.whereType<Map>()
              .map((row) => Map<String, dynamic>.from(row)).toList();
          _total = result is Map && result['total'] is num
              ? (result['total'] as num).toInt()
              : (_offset + _records.length);
          final visibleIds = _records.map((row) => row['id']?.toString() ?? '').toSet();
          _selectedUsers.removeWhere((id) => !visibleIds.contains(id));
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _bulkUserAction(String action) async {
    if (_bulkBusy || _selectedUsers.isEmpty) return;
    final ids = _records.where((row) {
      final id = row['id']?.toString() ?? '';
      if (!_selectedUsers.contains(id)) return false;
      final blocked = _truthy(row['blocked']);
      final verified = _truthy(row['email_verified']);
      return switch (action) {
        'block' => !blocked,
        'unblock' => blocked,
        _ => !verified,
      };
    }).map((row) => row['id'].toString()).toList(growable: false);
    if (ids.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Среди выбранных клиентов нет подходящих для этой операции.'),
      ));
      return;
    }
    final label = switch (action) {
      'block' => 'заблокировать',
      'unblock' => 'разблокировать',
      _ => 'подтвердить email у',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('Массовое действие'),
        content: Text('Вы действительно хотите $label ${ids.length} клиент(ов)? Операция будет выполнена отдельно для каждого выбранного клиента.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Подтвердить')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _bulkBusy = true);
    var succeeded = 0;
    final failures = <String>[];
    final api = AdminApi(widget.token);
    for (final id in ids) {
      try {
        final endpoint = switch (action) {
          'block' => 'block',
          'unblock' => 'unblock',
          _ => 'verify',
        };
        await api.postData('/api/admin/mobile/users/$id/$endpoint', <String, dynamic>{});
        succeeded++;
      } catch (e) {
        failures.add('#$id: $e');
      }
    }
    if (!mounted) return;
    setState(() {
      _bulkBusy = false;
      _selectedUsers.clear();
    });
    await _load();
    if (!mounted) return;
    final summary = 'Успешно: $succeeded из ${ids.length}${failures.isEmpty ? '' : '. Ошибок: ${failures.length}'}';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 5),
      content: Text(summary),
      action: failures.isEmpty ? null : SnackBarAction(
        label: 'Детали',
        onPressed: () => showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            backgroundColor: _panel,
            title: const Text('Ошибки массовой операции'),
            content: SizedBox(width: 440, child: SingleChildScrollView(
              child: Text(failures.join(' | ')),
            )),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Закрыть'))],
          ),
        ),
      ),
    ));
  }

  void _toggleUserSelection(String id) {
    setState(() {
      if (!_selectedUsers.add(id)) _selectedUsers.remove(id);
    });
  }

  Future<void> _copyCurrentCsv() async {
    if (_records.isEmpty) return;
    final keys = <String>[];
    for (final row in _records) {
      for (final key in row.keys) {
        if (!keys.contains(key)) keys.add(key);
      }
    }
    String cell(dynamic value) {
      final raw = value is Map || value is List ? jsonEncode(value) : (value?.toString() ?? '');
      return '"${raw.replaceAll('"', '""')}"';
    }
    final lines = <String>[
      keys.map(cell).join(','),
      ..._records.map((row) => keys.map((key) => cell(row[key])).join(',')),
    ];
    await Clipboard.setData(ClipboardData(text: lines.join(String.fromCharCode(10))));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('CSV скопирован: ${_records.length} записей текущей страницы'),
      ));
    }
  }

  bool _truthy(dynamic value) => value == true || value == 1 || value?.toString() == '1';

  String _value(Map<String, dynamic> row, String key, [String fallback = '—']) {
    final value = row[key]?.toString();
    return value == null || value.trim().isEmpty ? fallback : value;
  }

  String _title(Map<String, dynamic> row) {
    switch (widget.section.keyName) {
      case 'users': return _value(row, 'email', 'Пользователь #${_value(row, 'id')}');
      case 'subscriptions': return _value(row, 'remnawave_username', _value(row, 'email'));
      case 'payments': return 'Заказ #${_value(row, 'id')}';
      case 'audit': return _value(row, 'action', 'Действие');
      default: return '';
    }
  }

  String _subtitle(Map<String, dynamic> row) {
    switch (widget.section.keyName) {
      case 'users':
        final blocked = _truthy(row['blocked']);
        return '${blocked ? 'ЗАБЛОКИРОВАН · ' : ''}Заказов: ${_value(row, 'orders_count', '0')} · '
            '${_truthy(row['email_verified']) ? 'Email подтверждён' : 'Email не подтверждён'}';
      case 'subscriptions':
        return '${_value(row, 'email')} · ${_value(row, 'status')} · До: ${_value(row, 'expires_at')}';
      case 'payments':
        return '${_value(row, 'email')} · ${_value(row, 'status')} · ${_value(row, 'payment_provider')}';
      case 'audit':
        return '${_value(row, 'ts')} · ${_value(row, 'username')} · ${_value(row, 'detail', '')}';
      default: return '';
    }
  }

  String? _trailing(Map<String, dynamic> row) {
    if (widget.section.keyName == 'payments') return '${_value(row, 'amount')} ₽';
    if (widget.section.keyName == 'users') return '#${_value(row, 'id')}';
    return null;
  }

  Future<void> _openRecord(Map<String, dynamic> row) async {
    final api = AdminApi(widget.token);
    final kind = widget.section.keyName;
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    if (kind == 'users') {
      try {
        final data = await api.get('/api/admin/mobile/users/$id');
        final user = data['user'] is Map ? Map<String, dynamic>.from(data['user']) : row;
        final isBlocked = _truthy(user['blocked']);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            scrollable: true,
            backgroundColor: _panel,
            title: Text(user['email']?.toString() ?? 'Клиент #$id'),
            content: SizedBox(width: 440, child: Column(
              mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ID: $id'),
                Text('Email: ${_truthy(user['email_verified']) ? 'подтверждён' : 'не подтверждён'}'),
                Text('Статус доступа: ${isBlocked ? 'ЗАБЛОКИРОВАН' : 'Активен'}'),
                if (isBlocked) Text('Причина блокировки: ${user['blocked_reason'] ?? '—'}'),
                Text('Регистрация: ${user['created_at'] ?? '—'}'),
                Text('Активные сессии: ${data['active_sessions'] ?? 0}'),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                const Text('ИСТОРИЯ ЗАКАЗОВ', style: TextStyle(
                  color: _accent, fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w900,
                )),
                const SizedBox(height: 8),
                if (data['orders'] is List && (data['orders'] as List).isNotEmpty)
                  ...(data['orders'] as List).take(10).whereType<Map>().map((raw) {
                    final order = Map<String, dynamic>.from(raw);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: _panel2,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        const Icon(Icons.receipt_long_outlined, color: _muted, size: 18),
                        const SizedBox(width: 9),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Заказ #${order['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${order['plan_id'] ?? 'Тариф'} · ${order['status'] ?? '—'}',
                              style: const TextStyle(color: _muted, fontSize: 11)),
                          ],
                        )),
                        Text('${order['amount'] ?? '—'} ₽', style: const TextStyle(
                          color: _accent, fontWeight: FontWeight.w800,
                        )),
                      ]),
                    );
                  })
                else
                  const Text('Заказов пока нет', style: TextStyle(color: _muted)),
              ],
            )),
            actions: [
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Закрыть')),
                  FilledButton.tonalIcon(
                    onPressed: () => _setUserBlocked(
                      dialogContext: dialogContext, id: id, currentlyBlocked: isBlocked,
                    ),
                    icon: Icon(isBlocked ? Icons.lock_open : Icons.block),
                    label: Text(isBlocked ? 'Разблокировать' : 'Заблокировать'),
                  ),
                  if (!_truthy(user['email_verified']))
                    FilledButton.tonal(onPressed: () async {
                      try {
                        await api.postData('/api/admin/mobile/users/$id/verify', {});
                        if (dialogContext.mounted) Navigator.pop(dialogContext);
                        await _load();
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email подтверждён')));
                      } catch (e) {
                        if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    }, child: const Text('Подтвердить email')),
                  FilledButton(onPressed: () async {
                    final controller = TextEditingController();
                    final password = await showDialog<String>(
                      context: dialogContext,
                      builder: (c) => AlertDialog(
                        backgroundColor: _panel,
                        title: const Text('Новый пароль клиента'),
                        content: TextField(controller: controller, obscureText: true,
                          decoration: const InputDecoration(labelText: 'Новый пароль (10–128 символов)')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Отмена')),
                          FilledButton(onPressed: () => Navigator.pop(c, controller.text), child: const Text('Изменить')),
                        ],
                      ),
                    );
                    controller.dispose();
                    if (password == null || password.isEmpty) return;
                    if (password.length < 10 || password.length > 128) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Пароль должен содержать 10–128 символов')));
                      return;
                    }
                    try {
                      await api.postData('/api/admin/mobile/users/$id/password', {'new_password': password});
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Пароль изменён, сессии клиента завершены')));
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  }, child: const Text('Сменить пароль')),
                ],
              ),
            ],
          ),
        );
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } else if (kind == 'subscriptions') {
      await _subscriptionActions(row);
    } else if (kind == 'payments') {
      try {
        final data = await api.get('/api/admin/mobile/orders/$id');
        final order = data['order'] is Map
            ? Map<String, dynamic>.from(data['order']) : row;
        final plan = data['plan'] is Map ? Map<String, dynamic>.from(data['plan']) : {};
        if (!mounted) return;
        await showDialog<void>(context: context, builder: (c) => AlertDialog(
          backgroundColor: _panel,
          title: Text('Заказ #$id'),
          content: SingleChildScrollView(child: Text(
            'Статус: ${order['status'] ?? '—'}\n'
            'Сумма: ${order['amount'] ?? '—'} ₽\n'
            'Email: ${order['email'] ?? '—'}\n'
            'Провайдер: ${order['payment_provider'] ?? '—'}\n'
            'Тариф: ${plan['name'] ?? order['plan_id'] ?? '—'}\n'
            'Создан: ${order['created_at'] ?? '—'}\n'
            'Оплачен: ${order['paid_at'] ?? '—'}\n'
            'Подписка привязана: ${order['has_subscription_url'] == true || order['has_subscription_url'] == 1 ? 'да' : 'нет'}\n\n'
            'Платёжные данные доступны только для просмотра.',
          )),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Закрыть'))],
        ));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _setUserBlocked({
    required BuildContext dialogContext,
    required String id,
    required bool currentlyBlocked,
  }) async {
    String? reason;
    if (currentlyBlocked) {
      final confirmed = await showDialog<bool>(
        context: dialogContext,
        builder: (c) => AlertDialog(
          backgroundColor: _panel,
          title: const Text('Разблокировать клиента?'),
          content: const Text('Клиент снова сможет входить в аккаунт.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Разблокировать')),
          ],
        ),
      );
      if (confirmed != true) return;
    } else {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: dialogContext,
        builder: (c) => AlertDialog(
          backgroundColor: _panel,
          title: const Text('Заблокировать клиента?'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Все активные сессии клиента будут завершены.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLength: 200,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Причина (необязательно)'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Отмена')),
            FilledButton(
              onPressed: () => Navigator.pop(c, controller.text.trim()),
              child: const Text('Заблокировать'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (reason == null) return;
    }

    try {
      final endpoint = currentlyBlocked ? 'unblock' : 'block';
      await AdminApi(widget.token).postData(
        '/api/admin/mobile/users/$id/$endpoint',
        currentlyBlocked ? <String, dynamic>{} : <String, dynamic>{'reason': reason},
      );
      if (dialogContext.mounted) Navigator.pop(dialogContext);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(currentlyBlocked
              ? 'Клиент разблокирован' : 'Клиент заблокирован, активные сессии завершены'),
        ));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _subscriptionActions(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    final api = AdminApi(widget.token);
    Map<String, dynamic> live = {};
    String? liveError;
    try {
      final detail = await api.get('/api/admin/mobile/subscriptions/$id');
      if (detail['live'] is Map) {
        live = Map<String, dynamic>.from(detail['live']);
      }
      liveError = detail['live_error']?.toString();
    } catch (e) {
      liveError = e.toString();
    }

    String bytesLabel(dynamic raw) {
      final value = raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '');
      if (value == null) return '—';
      if (value <= 0) return '0 Б';
      const units = ['Б', 'КБ', 'МБ', 'ГБ', 'ТБ'];
      var amount = value;
      var unit = 0;
      while (amount >= 1024 && unit < units.length - 1) {
        amount /= 1024;
        unit++;
      }
      return '${amount.toStringAsFixed(2)} ${units[unit]}';
    }

    Future<void> run(String endpoint, Map<String, dynamic> payload, String success) async {
      try {
        await api.postData('/api/admin/mobile/subscriptions/$id/$endpoint', payload);
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
        }
        await _load();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
    Future<String?> ask(String title, String hint) async {
      final controller = TextEditingController();
      final value = await showDialog<String>(context: context, builder: (c) => AlertDialog(
        backgroundColor: _panel,
        title: Text(title),
        content: TextField(controller: controller, keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: hint)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(c, controller.text.trim()), child: const Text('Продолжить')),
        ],
      ));
      controller.dispose();
      return value;
    }
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (c) => AlertDialog(
      backgroundColor: _panel,
      title: Text(row['remnawave_username']?.toString() ?? 'Подписка #$id'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Клиент: ${row['email'] ?? '—'}'),
              Text('Логин Remnawave: ${row['remnawave_username'] ?? '—'}'),
              Text('Статус заказа: ${row['status'] ?? '—'}'),
              Text('Срок по заказу: ${row['expires_at'] ?? '—'}'),
              const Divider(height: 24),
              const Text('ФАКТИЧЕСКОЕ СОСТОЯНИЕ REMNAWAVE',
                style: TextStyle(color: _accent, fontWeight: FontWeight.w800)),
              if (liveError != null && liveError.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(liveError, style: const TextStyle(color: Color(0xFFFFB3BE))),
                ),
              if (live.isNotEmpty) ...[
                Text('Статус: ${live['status'] ?? '—'}'),
                Text('Действует до: ${live['expire_at'] ?? '—'}'),
                Text('Лимит устройств: ${live['devices_limit'] ?? '—'}'),
                Text('Использовано трафика: ${bytesLabel(live['traffic_used_bytes'])}'),
                Text('Лимит трафика: ${bytesLabel(live['traffic_limit_bytes'])}'),
              ],
              if (live.isEmpty && (liveError == null || liveError.isEmpty))
                const Text('Нет данных Remnawave'),
            ],
          ),
        ),
      ),
      actions: [
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 6,
          runSpacing: 6,
          children: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Закрыть')),
            FilledButton(onPressed: () async {
              final days = await ask('Продлить подписку', 'Количество дней (1–3650)');
              final n = int.tryParse(days ?? '');
              if (n != null && n >= 1 && n <= 3650) await run('extend', {'days': n}, 'Подписка продлена');
            }, child: const Text('Продлить')),
            OutlinedButton(onPressed: () async {
              final devices = await ask('Лимит устройств', 'Количество (1–100)');
              final n = int.tryParse(devices ?? '');
              if (n != null && n >= 1 && n <= 100) await run('limits', {'devices': n}, 'Лимит устройств обновлён');
            }, child: const Text('Устройства')),
            OutlinedButton(onPressed: () async {
              final traffic = await ask('Лимит трафика', 'ГБ (1–100000)');
              final n = int.tryParse(traffic ?? '');
              if (n != null && n >= 1 && n <= 100000) {
                await run('limits', {'traffic_gb': n}, 'Лимит трафика обновлён');
              }
            }, child: const Text('Трафик')),
            OutlinedButton(onPressed: () async {
              final status = await showDialog<String>(context: c, builder: (sc) => AlertDialog(
                backgroundColor: _panel, title: const Text('Статус подписки'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(sc, 'ACTIVE'), child: const Text('Активировать')),
                  TextButton(onPressed: () => Navigator.pop(sc, 'DISABLED'), child: const Text('Отключить')),
                ],
              ));
              if (status != null) await run('status', {'status': status}, 'Статус подписки обновлён');
            }, child: const Text('Статус')),
            OutlinedButton(onPressed: () async {
              final ok = await showDialog<bool>(context: c, builder: (sc) => AlertDialog(
                backgroundColor: _panel, title: const Text('Сбросить трафик?'),
                content: const Text('Счётчик трафика подписки будет сброшен в Remnawave.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(sc, false), child: const Text('Отмена')),
                  FilledButton(onPressed: () => Navigator.pop(sc, true), child: const Text('Сбросить')),
                ],
              ));
              if (ok == true) await run('reset-traffic', {}, 'Трафик сброшен');
            }, child: const Text('Сброс трафика')),
            FilledButton.tonal(onPressed: () async {
              final ok = await showDialog<bool>(context: c, builder: (sc) => AlertDialog(
                backgroundColor: _panel, title: const Text('Отозвать подписку?'),
                content: const Text('Доступ пользователя будет отозван в Remnawave.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(sc, false), child: const Text('Отмена')),
                  FilledButton(onPressed: () => Navigator.pop(sc, true), child: const Text('Отозвать')),
                ],
              ));
              if (ok == true) await run('revoke', {}, 'Подписка отозвана');
            }, child: const Text('Отозвать')),
          ],
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasReadApi) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(children: [
            Icon(widget.section.icon, color: _accent, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(widget.section.title,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 16),
          Card(
            color: _panel,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.lock_clock, color: _accent, size: 30),
                const SizedBox(height: 12),
                const Text('Модуль пока не подключён',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(_descriptions[widget.section.keyName] ?? '',
                  style: const TextStyle(color: _muted, height: 1.45)),
                const SizedBox(height: 12),
                const Text('Изменяющие операции останутся отключёнными до реализации серверной проверки прав и аудита.',
                  style: TextStyle(color: _muted, fontSize: 12)),
              ]),
            ),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF173B42), Color(0xFF17243A), Color(0xFF211F3D)],
              ),
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: _accent.withValues(alpha: .15)),
            ),
            child: Row(children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(color: _accent.withValues(alpha: .13), borderRadius: BorderRadius.circular(14)),
                child: Icon(widget.section.icon, color: _accent, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.section.title.toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.2)),
                const SizedBox(height: 3),
                const Text('ЦЕНТР УПРАВЛЕНИЯ ALPHAVPN', style: TextStyle(color: _accent, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
              ])),
              IconButton(onPressed: _loading ? null : _load, tooltip: 'Обновить', icon: const Icon(Icons.refresh_rounded)),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Spacer(),
            IconButton(onPressed: _records.isEmpty ? null : _copyCurrentCsv,
              icon: const Icon(Icons.file_download_outlined), tooltip: 'Скопировать текущую страницу в CSV'),
            IconButton(onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh), tooltip: 'Обновить'),
          ]),
          Card(
            color: _panel.withValues(alpha: .78),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline_rounded, color: _accent, size: 17),
                const SizedBox(width: 9),
                Expanded(child: Text(_descriptions[widget.section.keyName] ?? '',
                  style: const TextStyle(color: _muted, fontSize: 12, height: 1.4))),
              ]),
            ),
          ),
          if (widget.section.keyName == 'users' ||
              widget.section.keyName == 'payments' ||
              widget.section.keyName == 'subscriptions') ...[
            const SizedBox(height: 14),
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) {
                setState(() { _offset = 0; _selectedUsers.clear(); });
                _load();
              },
              decoration: InputDecoration(
                hintText: switch (widget.section.keyName) {
                  'users' => 'Email, ID пользователя или ID пробного доступа',
                  'payments' => 'Поиск по email, Telegram, ID или транзакции',
                  _ => 'Поиск по email, Telegram или Remnawave username',
                },
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () { _search.clear(); setState(() { _offset = 0; _selectedUsers.clear(); }); _load(); },
                  icon: const Icon(Icons.clear),
                ),
              ),
            ),
          ],
          if (widget.section.keyName == 'users') ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ('all', 'Все'),
              ('active', 'Активные'),
              ('blocked', 'Заблокированные'),
              ('verified', 'Email подтверждён'),
              ('unverified', 'Email не подтверждён'),
            ].map((item) => ChoiceChip(
              label: Text(item.$2),
              selected: _userStatus == item.$1,
              onSelected: _loading ? null : (selected) {
                if (!selected) return;
                setState(() {
                  _userStatus = item.$1;
                  _offset = 0;
                  _selectedUsers.clear();
                });
                _load();
              },
            )).toList()),
          ],
          if (widget.section.keyName == 'subscriptions') ...[
            const SizedBox(height: 10),
            TextFormField(
              key: ValueKey(_subscriptionStatus),
              initialValue: _subscriptionStatus,
              decoration: const InputDecoration(
                labelText: 'Статус заказа (необязательно)',
                hintText: 'Точное значение статуса',
              ),
              onFieldSubmitted: (value) {
                setState(() => _subscriptionStatus = value.trim());
                _load();
              },
            ),
          ],
          if (widget.section.keyName == 'payments') ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _loading ? null : _showPaymentFilters,
                icon: const Icon(Icons.filter_alt_outlined),
                label: Text(_paymentFilters.isEmpty
                    ? 'Фильтры и сортировка'
                    : 'Фильтры: ${_paymentFilters.length}'),
              ),
            ),
          ],
          if (widget.section.keyName == 'users' && _records.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(color: _panel, child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(_selectedUsers.isEmpty ? 'Выбор клиентов' : 'Выбрано: ${_selectedUsers.length}',
                    style: const TextStyle(fontWeight: FontWeight.w800))),
                  TextButton(
                    onPressed: _bulkBusy ? null : () => setState(() {
                      if (_selectedUsers.length == _records.length) {
                        _selectedUsers.clear();
                      } else {
                        _selectedUsers..clear()..addAll(_records.map((row) => row['id']?.toString() ?? '')
                            .where((id) => id.isNotEmpty));
                      }
                    }),
                    child: Text(_selectedUsers.length == _records.length ? 'Снять выбор' : 'Выбрать страницу'),
                  ),
                ]),
                if (_selectedUsers.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.tonalIcon(onPressed: _bulkBusy ? null : () => _bulkUserAction('block'),
                    icon: const Icon(Icons.block), label: const Text('Заблокировать')),
                  FilledButton.tonalIcon(onPressed: _bulkBusy ? null : () => _bulkUserAction('unblock'),
                    icon: const Icon(Icons.lock_open), label: const Text('Разблокировать')),
                  OutlinedButton.icon(onPressed: _bulkBusy ? null : () => _bulkUserAction('verify'),
                    icon: const Icon(Icons.verified_outlined), label: const Text('Подтвердить email')),
                  if (_bulkBusy) const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
                ]),
                const Text('Операции выполняются последовательно через защищённый API; ошибки отдельных клиентов не прерывают всю операцию.',
                  style: TextStyle(color: _muted, fontSize: 11)),
              ]),
            )),
          ],
          if (_loading) const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(),
          ),
          if (_error != null)
            Card(
              color: const Color(0xFF3A202B),
              child: ListTile(
                title: const Text('Не удалось загрузить данные'),
                subtitle: Text(_error!),
                trailing: IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
              ),
            ),
          if (!_loading && _error == null && _records.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36),
              child: Center(child: Text('Записей пока нет')),
            ),
          if (_hasReadApi && !_loading && _error == null && widget.section.keyName != 'audit') ...[
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('Показано ${_records.length} из $_total',
                style: const TextStyle(color: _muted, fontSize: 12))),
              IconButton(tooltip: 'Предыдущая страница',
                onPressed: _offset <= 0 ? null : () {
                  setState(() => _offset = (_offset - _pageSize).clamp(0, 1 << 30));
                  _load();
                }, icon: const Icon(Icons.chevron_left)),
              IconButton(tooltip: 'Следующая страница',
                onPressed: _offset + _records.length >= _total ? null : () {
                  setState(() => _offset += _pageSize);
                  _load();
                }, icon: const Icon(Icons.chevron_right)),
            ]),
          ],
          ..._records.map((row) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                onTap: widget.section.keyName == 'users' && _selectedUsers.isNotEmpty
                    ? () => _toggleUserSelection(row['id']?.toString() ?? '')
                    : {'users', 'subscriptions', 'payments'}.contains(widget.section.keyName)
                        ? () => _openRecord(row) : null,
                onLongPress: widget.section.keyName == 'users'
                    ? () => _toggleUserSelection(row['id']?.toString() ?? '') : null,
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    switch (widget.section.keyName) {
                      'users' => Icons.person_outline_rounded,
                      'subscriptions' => Icons.vpn_key_rounded,
                      'payments' => Icons.receipt_long_rounded,
                      _ => Icons.history_rounded,
                    },
                    color: _accent,
                    size: 20,
                  ),
                ),
                title: Text(_title(row), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(_subtitle(row), maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 11, height: 1.35)),
                ),
                trailing: widget.section.keyName == 'users'
                    ? _selectedUsers.isNotEmpty
                        ? Checkbox(value: _selectedUsers.contains(row['id']?.toString() ?? ''),
                            onChanged: _bulkBusy ? null : (_) => _toggleUserSelection(row['id']?.toString() ?? ''))
                        : Text(_trailing(row)!, style: const TextStyle(color: _accent, fontWeight: FontWeight.w800))
                    : _trailing(row) == null
                        ? ({'subscriptions', 'payments'}.contains(widget.section.keyName)
                            ? const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _muted) : null)
                        : Text(_trailing(row)!, style: const TextStyle(color: _accent, fontWeight: FontWeight.w800)),
              ),
            ),
          )),
        ],
      ),
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        Positioned(
          top: -150,
          right: -120,
          child: Container(
            width: 360,
            height: 360,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_accentBlue.withValues(alpha: .11), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -180,
          left: -150,
          child: Container(
            width: 420,
            height: 420,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_accent.withValues(alpha: .075), Colors.transparent],
              ),
            ),
          ),
        ),
        Positioned(
          top: 220,
          left: -190,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [_accentViolet.withValues(alpha: .055), Colors.transparent],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
