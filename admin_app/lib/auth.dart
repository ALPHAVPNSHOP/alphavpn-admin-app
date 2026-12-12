part of 'main.dart';

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  static const _store = FlutterSecureStorage();
  String? _token;
  bool _boot = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    String? t;
    try {
      t = await _store.read(key: 'admin_access_token');
      if (t != null && t.isNotEmpty) {
        try {
          await Api(t).get('/api/admin/mobile/auth/me');
        } on ApiErr catch (e) {
          if (e.code == 401 || e.code == 403) {
            await _store.delete(key: 'admin_access_token');
            t = null;
          }
        }
      } else {
        t = null;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _token = t;
      _boot = false;
    });
  }

  Future<void> _in(String u, String p) async {
    final t = await Api.login(u, p);
    await _store.write(key: 'admin_access_token', value: t);
    if (mounted) setState(() => _token = t);
  }

  Future<void> _out() async {
    try {
      if (_token != null) await Api(_token).logout();
    } catch (_) {}
    await _store.delete(key: 'admin_access_token');
    if (mounted) setState(() => _token = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_boot) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: kNeon)));
    }
    if (_token == null) return LoginView(onLogin: _in);
    return CommandShell(token: _token!, onLogout: _out);
  }
}

class LoginView extends StatefulWidget {
  const LoginView({required this.onLogin, super.key});
  final Future<void> Function(String, String) onLogin;
  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _u = TextEditingController();
  final _p = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String? _err;

  Future<void> _go() async {
    if (_u.text.trim().isEmpty || _p.text.isEmpty) {
      setState(() => _err = 'Введите логин и пароль');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await widget.onLogin(_u.text, _p.text);
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _u.dispose();
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Positioned(top: -80, right: -60, child: _glow(220, kHot.withValues(alpha: .18))),
        Positioned(bottom: -100, left: -80, child: _glow(280, kNeon.withValues(alpha: .12))),
        Positioned(top: 180, left: -40, child: _glow(160, kLilac.withValues(alpha: .1))),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('ALPHA', style: TextStyle(color: kHot, letterSpacing: 8, fontWeight: FontWeight.w900, fontSize: 12)),
                  const SizedBox(height: 6),
                  const Text('ADMIN\nNEON', style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900, height: .95, letterSpacing: -1.5)),
                  const SizedBox(height: 8),
                  const Text('Новая панель управления сервисом', style: TextStyle(color: kFog)),
                  const SizedBox(height: 28),
                  NeonCard(
                    accent: kHot,
                    child: Column(children: [
                      TextField(controller: _u, decoration: const InputDecoration(labelText: 'Логин', prefixIcon: Icon(Icons.person_outline))),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _p,
                        obscureText: _hide,
                        onSubmitted: (_) => _busy ? null : _go(),
                        decoration: InputDecoration(
                          labelText: 'Пароль',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hide = !_hide),
                            icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                          ),
                        ),
                      ),
                      if (_err != null) ...[
                        const SizedBox(height: 10),
                        Text(_err!, style: const TextStyle(color: kHot, fontSize: 13)),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: _busy ? null : _go,
                          child: _busy
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kVoid))
                              : const Text('ВОЙТИ'),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _glow(double s, Color c) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, Colors.transparent])),
      );
}
