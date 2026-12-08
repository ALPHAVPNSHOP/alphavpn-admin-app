import 'dart:convert';

// Flutter's Material library remains the supported stable UI toolkit for this app.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const _apiBase = String.fromEnvironment(
  'ALPHA_ADMIN_API_BASE_URL',
  defaultValue: 'https://alphavpnshop.ru',
);

const _bg = Color(0xFF080D18);
const _panel = Color(0xFF111A2B);
const _panel2 = Color(0xFF17243A);
const _accent = Color(0xFF52E0B8);
const _muted = Color(0xFF91A2BA);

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
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.dark(
          primary: _accent,
          surface: _panel,
          error: Color(0xFFFF7185),
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _panel2,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: .07)),
          ),
        ),
      ),
      home: const AppGate(),
    );
  }
}

class AdminApi {
  AdminApi(this.token);
  final String? token;

  Uri _uri(String path) => Uri.parse('$_apiBase$path');

  Future<Map<String, dynamic>> get(String path) async {
    final response = await http.get(
      _uri(path),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ).timeout(const Duration(seconds: 15));
    final body = response.body.isEmpty ? <String, dynamic>{} :
        jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminApiException(
        body['detail']?.toString() ?? 'Ошибка API: HTTP ${response.statusCode}',
      );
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
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      // A non-JSON response is reported as an API availability error below.
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminApiException(
        body['detail']?.toString() ??
            'Административный API пока недоступен (HTTP ${response.statusCode})',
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
      );
    }
  }
}

class AdminApiException implements Exception {
  const AdminApiException(this.message);
  final String message;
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
    final value = await _storage.read(key: 'admin_access_token');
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
      if (mounted) setState(() => _error = e.toString());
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
                      color: _accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: _accent.withValues(alpha: .35)),
                    ),
                    child: const Icon(Icons.shield_moon, color: _accent, size: 38),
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
  static const _sections = [
    _Section('Обзор', Icons.grid_view_rounded, 'overview'),
    _Section('Пользователи', Icons.people_alt_outlined, 'users'),
    _Section('Подписки', Icons.card_membership_outlined, 'subscriptions'),
    _Section('Платежи', Icons.payments_outlined, 'payments'),
    _Section('VPN-серверы', Icons.dns_outlined, 'servers'),
    _Section('Поддержка', Icons.support_agent, 'support'),
    _Section('Уведомления', Icons.notifications_none, 'notifications'),
    _Section('Журнал действий', Icons.receipt_long_outlined, 'audit'),
    _Section('Настройки приложения', Icons.tune, 'settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final section = _sections[_index];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.shield_moon, color: _accent),
          SizedBox(width: 10),
          Text('AlphaVPN Admin', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Выйти',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Row(
        children: [
          if (MediaQuery.sizeOf(context).width >= 760)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (v) => setState(() => _index = v),
              labelType: NavigationRailLabelType.all,
              backgroundColor: _panel,
              destinations: _sections.map((s) => NavigationRailDestination(
                icon: Icon(s.icon), label: Text(s.title),
              )).toList(),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _index == 0
                  ? OverviewPage(key: const ValueKey('overview'), token: widget.token)
                  : _ModulePage(key: ValueKey(section.keyName), section: section),
            ),
          ),
        ],
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width < 760
          ? NavigationBar(
              selectedIndex: _index > 4 ? 4 : _index,
              onDestinationSelected: (v) => setState(() => _index = v),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.grid_view), label: 'Обзор'),
                NavigationDestination(icon: Icon(Icons.people), label: 'Клиенты'),
                NavigationDestination(icon: Icon(Icons.card_membership), label: 'Подписки'),
                NavigationDestination(icon: Icon(Icons.dns), label: 'Серверы'),
                NavigationDestination(icon: Icon(Icons.menu), label: 'Ещё'),
              ],
            )
          : null,
    );
  }
}

class _Section {
  const _Section(this.title, this.icon, this.keyName);
  final String title;
  final IconData icon;
  final String keyName;
}

class OverviewPage extends StatefulWidget {
  const OverviewPage({required this.token, super.key});
  final String token;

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
      if (mounted) setState(() => _error = e.toString());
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
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Центр управления', style: TextStyle(
            fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('Сводка по данным административного API',
            style: TextStyle(color: _muted)),
          const SizedBox(height: 22),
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
              childAspectRatio: 1.45,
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
          const SizedBox(height: 20),
          const Text('Быстрый доступ',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const Wrap(spacing: 10, runSpacing: 10, children: [
            _QuickAction(icon: Icons.person_search, label: 'Найти пользователя'),
            _QuickAction(icon: Icons.receipt_long, label: 'Проверить платежи'),
            _QuickAction(icon: Icons.support_agent, label: 'Открыть обращения'),
            _QuickAction(icon: Icons.campaign, label: 'Новое уведомление'),
          ]),
        ],
      ),
    );
  }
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
        color: _panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: .06)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: _accent),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _muted, fontSize: 12)),
      ]),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 18, color: _accent),
    label: Text(label),
    backgroundColor: _panel2,
    side: BorderSide.none,
    padding: const EdgeInsets.all(8),
  );
}

class _ModulePage extends StatelessWidget {
  const _ModulePage({required this.section, super.key});
  final _Section section;

  static const _descriptions = <String, String>{
    'users': 'Поиск клиентов, профили, устройства, блокировка и восстановление доступа.',
    'subscriptions': 'Активные и завершённые подписки, сроки действия и ручное продление.',
    'payments': 'Заказы, статусы оплат, возвраты и сверка платежных событий.',
    'servers': 'Узлы Remnawave, доступность, нагрузка и управление состоянием серверов.',
    'support': 'Очередь обращений, переписка с клиентами, приоритеты и статусы.',
    'notifications': 'Push-уведомления, системные объявления и история отправок.',
    'audit': 'Кто, когда и какие административные действия выполнял.',
    'settings': 'Версии клиента, обязательное обновление, объявления и параметры сервиса.',
  };

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(children: [
          Icon(section.icon, color: _accent, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Text(section.title,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: .06)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.lock_clock, color: _accent, size: 30),
            const SizedBox(height: 12),
            const Text('Модуль подготовлен к подключению API',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(_descriptions[section.keyName] ?? '',
              style: const TextStyle(color: _muted, height: 1.45)),
            const SizedBox(height: 12),
            const Text(
              'Изменяющие операции будут включены только после реализации серверной проверки прав и аудита.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ]),
        ),
      ],
    );
  }
}
