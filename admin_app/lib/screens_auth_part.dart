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
        } on AdminApiException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            await _storage.delete(key: 'admin_access_token');
            value = null;
          }
        }
      } else {
        value = null;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() { _token = value; _loading = false; });
  }

  Future<void> _signIn(String user, String pass) async {
    final token = await AdminApi.login(user, pass);
    await _storage.write(key: 'admin_access_token', value: token);
    if (mounted) setState(() => _token = token);
  }

  Future<void> _signOut() async {
    try { if (_token != null) await AdminApi(_token).logout(); } catch (_) {}
    await _storage.delete(key: 'admin_access_token');
    if (mounted) setState(() => _token = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: _accent)));
    return _token == null ? LoginScreen(onLogin: _signIn) : AdminHome(token: _token!, onLogout: _signOut);
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.onLogin, super.key});
  final Future<void> Function(String, String) onLogin;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  Future<void> _submit() async {
    if (_user.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Введите логин и пароль');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await widget.onLogin(_user.text, _pass.text);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() { _user.dispose(); _pass.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_accent, _accent2]),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: _accent.withValues(alpha: .25), blurRadius: 30, offset: const Offset(0, 12))],
                  ),
                  child: const Icon(Icons.shield_rounded, color: Color(0xFF04120E), size: 40),
                ),
                const SizedBox(height: 28),
                const Text('ALPHA VPN', style: TextStyle(color: _accent, letterSpacing: 4, fontWeight: FontWeight.w900, fontSize: 12)),
                const SizedBox(height: 8),
                const Text('Command Center', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -.6)),
                const SizedBox(height: 8),
                const Text('Защищённый вход администратора', style: TextStyle(color: _muted)),
                const SizedBox(height: 28),
                GlassCard(child: Column(children: [
                  TextField(controller: _user, textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Логин', prefixIcon: Icon(Icons.person_outline))),
                  const SizedBox(height: 12),
                  TextField(controller: _pass, obscureText: _obscure, onSubmitted: (_) => _busy ? null : _submit(),
                    decoration: InputDecoration(
                      labelText: 'Пароль',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off)),
                    )),
                  if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: const TextStyle(color: _danger, fontSize: 13))],
                  const SizedBox(height: 18),
                  SizedBox(width: double.infinity, child: FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF04120E)))
                      : const Text('ВОЙТИ'),
                  )),
                ])),
                const SizedBox(height: 18),
                const Text('Только для авторизованных администраторов', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
