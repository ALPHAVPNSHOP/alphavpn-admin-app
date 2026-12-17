part of 'main.dart';

class NodesPage extends StatefulWidget {
  const NodesPage({required this.token, super.key});
  final String token;
  @override
  State<NodesPage> createState() => _NodesPageState();
}

class _NodesPageState extends State<NodesPage> {
  bool _load = true;
  String? _err;
  String? _note;
  List<Map<String, dynamic>> _nodes = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _load = true);
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v3/nodes');
      final map = data is Map ? data : <String, dynamic>{};
      final list = asMaps(map['nodes']);
      if (mounted) {
        setState(() {
          _nodes = list;
          _err = null;
          _note = map['error']?.toString();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_load && _nodes.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_err != null) return ErrBox(_err!, onRetry: _fetch);
    final online = _nodes.where((n) => n['connected'] == true).length;
    final totalGb = _nodes.fold<double>(0, (s, n) => s + ((n['used_gb'] as num?)?.toDouble() ?? 0));
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          NeonCard(
            child: Row(children: [
              _metric('$online/${_nodes.length}', 'в сети'),
              _metric(totalGb.toStringAsFixed(1), 'ГБ трафика'),
              _metric('${_nodes.where((n) => n['disabled'] == true).length}', 'отключено'),
            ]),
          ),
          if (_note != null && _note!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text('Панель ответила ошибкой: $_note', style: const TextStyle(color: kLilac, fontSize: 12)),
            ),
          const SizedBox(height: 12),
          if (_nodes.isEmpty) const EmptyBox('Панель не вернула ни одного узла'),
          for (final n in _nodes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: NeonCard(
                accent: n['connected'] == true ? kNeon : kHot,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text('${n['name'] ?? '—'}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                    Pill(
                      n['connected'] == true ? 'в сети' : 'нет связи',
                      color: n['connected'] == true ? kNeon : kHot,
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text('${n['address'] ?? '—'}', style: const TextStyle(color: kFog, fontSize: 12)),
                  const SizedBox(height: 10),
                  Row(children: [
                    _small('Трафик', '${n['used_gb'] ?? 0} ГБ'),
                    _small('Лимит', n['limit_gb'] == null ? 'без лимита' : '${n['limit_gb']} ГБ'),
                    _small('Изменение', _shortTime(n['changed_at'])),
                  ]),
                  if ((n['message'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('${n['message']}', style: const TextStyle(color: kHot, fontSize: 12)),
                  ],
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metric(String value, String label) => Expanded(
        child: Column(children: [
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: kFog, fontSize: 11)),
        ]),
      );

  Widget _small(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: kFog, fontSize: 10)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

class AntifraudPage extends StatefulWidget {
  const AntifraudPage({required this.token, super.key});
  final String token;
  @override
  State<AntifraudPage> createState() => _AntifraudPageState();
}

class _AntifraudPageState extends State<AntifraudPage> {
  bool _load = true;
  String? _err;
  List<Map<String, dynamic>> _signals = [];
  String _checked = '';

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _load = true);
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v3/antifraud');
      final map = data is Map ? data : <String, dynamic>{};
      if (mounted) {
        setState(() {
          _signals = asMaps(map['signals']);
          _checked = '${map['checked_at'] ?? ''}';
          _err = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_load && _signals.isEmpty) return const Center(child: CircularProgressIndicator());
    if (_err != null) return ErrBox(_err!, onRetry: _fetch);
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          NeonCard(
            accent: _signals.isEmpty ? kNeon : kHot,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(_signals.isEmpty ? Icons.verified_user_outlined : Icons.report_gmailerrorred_outlined,
                    color: _signals.isEmpty ? kNeon : kHot),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _signals.isEmpty ? 'Подозрительных связок не найдено' : 'Найдено сигналов: ${_signals.length}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Text(
                'Проверяются: повторные триалы с одного устройства, один доступ на нескольких '
                'триалах, промокоды сверх лимита, один аккаунт панели на разных клиентах, '
                'всплески регистраций. Проверено: $_checked',
                style: const TextStyle(color: kFog, fontSize: 12, height: 1.35),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          for (final s in _signals)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: NeonCard(
                accent: kHot,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text('${s['title'] ?? s['kind']}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Pill('${asMaps(s['items']).length}', color: kHot),
                  ]),
                  const SizedBox(height: 8),
                  for (final item in asMaps(s['items']).take(20))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [
                        Expanded(
                          child: Text('${item['key'] ?? '—'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12)),
                        ),
                        Text('${item['n'] ?? ''}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: kHot)),
                      ]),
                    ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

String _shortTime(dynamic value) {
  final s = '${value ?? ''}';
  if (s.length < 16) return s.isEmpty ? '—' : s;
  return '${s.substring(0, 10)} ${s.substring(11, 16)}';
}

class ClientCardPage extends StatefulWidget {
  const ClientCardPage({required this.token, required this.uid, this.fallbackEmail, super.key});
  final String token;
  final String uid;
  final String? fallbackEmail;
  @override
  State<ClientCardPage> createState() => _ClientCardPageState();
}

class _ClientCardPageState extends State<ClientCardPage> {
  bool _load = true;
  String? _err;
  Map<String, dynamic> _user = {};
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _tickets = [];
  List<Map<String, dynamic>> _promo = [];
  List<Map<String, dynamic>> _referrals = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _load = true);
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v3/users/${widget.uid}/card');
      final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      if (mounted) {
        setState(() {
          _user = map['user'] is Map ? Map<String, dynamic>.from(map['user'] as Map) : <String, dynamic>{};
          _stats = map['stats'] is Map ? Map<String, dynamic>.from(map['stats'] as Map) : <String, dynamic>{};
          _orders = asMaps(map['orders']);
          _tickets = asMaps(map['tickets']);
          _promo = asMaps(map['promo']);
          _referrals = asMaps(map['referrals']);
          _err = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  String? get _subscriptionOrder {
    for (final o in _orders) {
      if ((o['remnawave_username'] ?? '').toString().isNotEmpty) return o['id']?.toString();
    }
    return null;
  }

  Future<void> _act(String title, Future<void> Function() run) async {
    final ok = await ask(context, title);
    if (!ok || !mounted) return;
    try {
      await run();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title — готово')));
      }
      await _fetch();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  Future<void> _changePassword() async {
    final c = TextEditingController();
    final pass = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        title: const Text('Новый пароль клиента'),
        content: TextField(
          controller: c,
          autofocus: true,
          obscureText: true,
          decoration: const InputDecoration(hintText: 'от 10 символов'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Сменить')),
        ],
      ),
    );
    if (pass == null || pass.isEmpty || !mounted) return;
    try {
      await Api(widget.token)
          .post('/api/admin/mobile/users/${widget.uid}/password', {'new_password': pass});
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Пароль изменён, сессии клиента закрыты')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _user['email']?.toString() ?? widget.fallbackEmail ?? 'Клиент ${widget.uid}';
    final blocked = _user['blocked'] == 1 || _user['blocked'] == true;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kSurface,
        title: Text(email, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(tooltip: 'Обновить', onPressed: _fetch, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _load && _user.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? ErrBox(_err!, onRetry: _fetch)
              : RefreshIndicator(
                  onRefresh: _fetch,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      NeonCard(
                        accent: blocked ? kHot : kNeon,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(email,
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                            ),
                            Pill(blocked ? 'заблокирован' : 'активен', color: blocked ? kHot : kNeon),
                          ]),
                          const SizedBox(height: 6),
                          Text(
                            'ID ${_user['id'] ?? widget.uid} · регистрация ${_shortTime(_user['created_at'])} · '
                            'почта ${_user['email_verified'] == 1 || _user['email_verified'] == true ? 'подтверждена' : 'не подтверждена'}',
                            style: const TextStyle(color: kFog, fontSize: 12),
                          ),
                          if (blocked && (_user['blocked_reason'] ?? '').toString().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text('Причина: ${_user['blocked_reason']}',
                                style: const TextStyle(color: kHot, fontSize: 12)),
                          ],
                          const SizedBox(height: 14),
                          Row(children: [
                            _metric('${_stats['orders_total'] ?? 0}', 'заказов'),
                            _metric('${_stats['paid_count'] ?? 0}', 'оплачено'),
                            _metric('${_stats['paid_sum'] ?? 0}', 'сумма'),
                          ]),
                          const SizedBox(height: 10),
                          Text('Подписка активна до: ${_shortTime(_stats['active_until'])}',
                              style: const TextStyle(color: kFog, fontSize: 12)),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      NeonCard(
                        child: Wrap(spacing: 8, runSpacing: 8, children: [
                          _action('Подтвердить почту', Icons.mark_email_read_outlined, () => _act(
                                'Подтвердить почту клиента',
                                () => Api(widget.token)
                                    .post('/api/admin/mobile/users/${widget.uid}/verify'),
                              )),
                          _action(blocked ? 'Разблокировать' : 'Заблокировать',
                              blocked ? Icons.lock_open : Icons.lock_outline, () => _act(
                                    blocked ? 'Разблокировать клиента' : 'Заблокировать клиента',
                                    () => Api(widget.token).post(
                                        '/api/admin/mobile/users/${widget.uid}/${blocked ? 'unblock' : 'block'}'),
                                  )),
                          _action('Сменить пароль', Icons.password, _changePassword),
                          if (_subscriptionOrder != null)
                            _action('Продлить +30 дней', Icons.more_time, () => _act(
                                  'Продлить подписку на 30 дней',
                                  () => Api(widget.token).post(
                                      '/api/admin/mobile/subscriptions/$_subscriptionOrder/extend', {'days': 30}),
                                )),
                          if (_subscriptionOrder != null)
                            _action('Сбросить трафик', Icons.restart_alt, () => _act(
                                  'Сбросить счётчик трафика',
                                  () => Api(widget.token).post(
                                      '/api/admin/mobile/subscriptions/$_subscriptionOrder/reset-traffic'),
                                )),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      _section('Заказы', _orders.isEmpty
                          ? [const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('Заказов нет', style: TextStyle(color: kFog, fontSize: 12)),
                            )]
                          : [
                              for (final o in _orders.take(15))
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${o['id']}'),
                                  subtitle: Text(
                                    '${o['amount'] ?? 0} · ${_shortTime(o['created_at'])} · до ${_shortTime(o['expires_at'])}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: Pill(ruStatus(o['status']), color: kLilac),
                                ),
                            ]),
                      const SizedBox(height: 12),
                      _section('Обращения', _tickets.isEmpty
                          ? [const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text('Обращений нет', style: TextStyle(color: kFog, fontSize: 12)),
                            )]
                          : [
                              for (final t in _tickets.take(10))
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${t['subject'] ?? '—'}'),
                                  subtitle: Text(_shortTime(t['created_at']),
                                      style: const TextStyle(fontSize: 11)),
                                  trailing: Pill('${t['status'] ?? ''}', color: kLilac),
                                ),
                            ]),
                      if (_promo.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _section('Промокоды клиента', [
                          for (final p in _promo)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('${p['code']}'),
                              subtitle: Text('${p['kind'] ?? ''} · использован ${p['uses'] ?? 0}'),
                              trailing: Pill('${p['percent'] ?? 0}%', color: kLilac),
                            ),
                        ]),
                      ],
                      if (_referrals.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _section('Рефералы', [
                          for (final r in _referrals)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text('${r['inviter']} → ${r['invitee']}',
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(_shortTime(r['created_at']),
                                  style: const TextStyle(fontSize: 11)),
                            ),
                        ]),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _metric(String value, String label) => Expanded(
        child: Column(children: [
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: kFog, fontSize: 11)),
        ]),
      );

  Widget _action(String label, IconData icon, VoidCallback onTap) => OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 16),
        label: Text(label, style: const TextStyle(fontSize: 12)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  Widget _section(String title, List<Widget> children) => NeonCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title.toUpperCase(),
              style: const TextStyle(fontSize: 10, letterSpacing: 1.6, color: kFog, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          ...children,
        ]),
      );
}
