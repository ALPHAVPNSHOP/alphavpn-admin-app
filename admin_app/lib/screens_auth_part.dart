part of 'main.dart';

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
