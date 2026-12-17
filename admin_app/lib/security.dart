part of 'main.dart';

/// Admin account protection: password, active sessions and TOTP.
class SecurityPage extends StatefulWidget {
  const SecurityPage({required this.token, super.key});
  final String token;
  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _load = false;
  String? _err;
  bool _twoFactor = false;
  String? _confirmedAt;
  List<Map<String, dynamic>> _sessions = [];
  Map<String, dynamic>? _setup;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Api get _api => Api(widget.token);

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final status = await _api.get('/api/admin/mobile/v3/security/2fa');
      final sessions = await _api.get('/api/admin/mobile/v3/security/sessions');
      if (mounted) {
        setState(() {
          _twoFactor = status is Map && status['enabled'] == true;
          _confirmedAt = status is Map ? status['confirmed_at']?.toString() : null;
          _sessions = asMaps(sessions);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  Future<void> _changePassword() async {
    try {
      await _api.post('/api/admin/mobile/v3/security/password',
          {'old': _old.text, 'new': _new.text});
      _old.clear();
      _new.clear();
      if (mounted) toast(context, 'Пароль изменён, все сессии завершены');
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _startSetup() async {
    try {
      final data = await _api.post('/api/admin/mobile/v3/security/2fa/setup');
      if (!mounted) return;
      setState(() => _setup = data is Map ? Map<String, dynamic>.from(data) : null);
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _enable() async {
    try {
      await _api.post('/api/admin/mobile/v3/security/2fa/enable', {'code': _code.text.trim()});
      _code.clear();
      if (!mounted) return;
      setState(() => _setup = null);
      toast(context, 'Двухфакторная защита включена');
      _fetch();
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _disable() async {
    try {
      await _api.post('/api/admin/mobile/v3/security/2fa/disable', {
        'password': _password.text,
        'code': _code.text.trim(),
      });
      _password.clear();
      _code.clear();
      if (!mounted) return;
      toast(context, 'Двухфакторная защита выключена');
      _fetch();
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _logoutAll() async {
    if (!await ask(context, 'Завершить все веб-сессии?', body: 'Приложение продолжит работу.')) return;
    try {
      await _api.post('/api/admin/mobile/v3/security/logout-all');
      if (mounted) {
        toast(context, 'Все сессии завершены');
        _fetch();
      }
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        const Pill('ЗАЩИТА АККАУНТА'),
        if (_load) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator(color: kNeon)),
        if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
        const SizedBox(height: 10),
        NeonCard(
          accent: _twoFactor ? kNeon : kWarn,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(_twoFactor ? Icons.verified_user : Icons.gpp_maybe_outlined,
                  color: _twoFactor ? kNeon : kWarn, size: 20),
              const SizedBox(width: 8),
              const Expanded(child: Text('Двухфакторная защита', style: TextStyle(fontWeight: FontWeight.w800))),
              Pill(_twoFactor ? 'ВКЛЮЧЕНА' : 'ВЫКЛЮЧЕНА', color: _twoFactor ? kNeon : kWarn),
            ]),
            if (_confirmedAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('подтверждена: $_confirmedAt', style: const TextStyle(color: kFog, fontSize: 11)),
              ),
            const SizedBox(height: 10),
            if (!_twoFactor) ...[
              if (_setup == null)
                FilledButton(onPressed: _startSetup, child: const Text('Подключить приложение-аутентификатор'))
              else ...[
                const Text('Добавь код в Google Authenticator или Aegis, затем введи 6 цифр.',
                    style: TextStyle(color: kFog, fontSize: 12)),
                const SizedBox(height: 8),
                SelectableText('${_setup!['secret'] ?? ''}',
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: kNeon)),
                const SizedBox(height: 8),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Код из приложения'),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: _enable, child: const Text('Включить')),
              ],
            ] else ...[
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Пароль администратора'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Текущий код'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: _disable, child: const Text('Отключить защиту')),
            ],
          ]),
        ),
        const SizedBox(height: 10),
        NeonCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Смена пароля', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            TextField(
              controller: _old,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Текущий пароль'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _new,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Новый пароль, минимум 12 символов'),
            ),
            const SizedBox(height: 10),
            FilledButton(onPressed: _changePassword, child: const Text('Сменить пароль')),
          ]),
        ),
        const SizedBox(height: 10),
        NeonCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Веб-сессии', style: TextStyle(fontWeight: FontWeight.w800))),
              Text('${_sessions.length}', style: const TextStyle(color: kFog)),
            ]),
            const SizedBox(height: 6),
            if (_sessions.isEmpty)
              const Text('Активных веб-сессий нет', style: TextStyle(color: kFog, fontSize: 12))
            else
              ..._sessions.map((s) => Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(children: [
                      Icon(s['current'] == true ? Icons.circle : Icons.circle_outlined,
                          size: 10, color: s['current'] == true ? kNeon : kFog),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${s['created_at'] ?? '—'} → ${s['expires_at'] ?? '—'}',
                            style: const TextStyle(fontSize: 11, color: kFog)),
                      ),
                    ]),
                  )),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: _logoutAll, child: const Text('Завершить все сессии')),
          ]),
        ),
      ],
    );
  }
}
