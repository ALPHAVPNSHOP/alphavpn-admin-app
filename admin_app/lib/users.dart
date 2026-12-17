part of 'main.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({required this.token, this.q, super.key});
  final String token;
  final String? q;
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _c = TextEditingController();
  bool _load = false;
  String? _err;
  List<Map<String, dynamic>> _rows = [];
  int _off = 0, _total = 0;
  static const _lim = 40;

  @override
  void initState() {
    super.initState();
    _c.text = widget.q ?? '';
    _fetch();
  }

  @override
  void didUpdateWidget(covariant UsersPage old) {
    super.didUpdateWidget(old);
    if (widget.q != old.q && widget.q != null) {
      _c.text = widget.q!;
      _off = 0;
      _fetch();
    }
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final p = <String, String>{'limit': '$_lim', 'offset': '$_off'};
      if (_c.text.trim().isNotEmpty) p['q_'] = _c.text.trim();
      final data = await Api(widget.token).get('/api/admin/mobile/v2/users?${Uri(queryParameters: p).query}');
      if (mounted) {
        setState(() {
          _rows = asMaps(data);
          _total = asTotal(data, _off + _rows.length);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  Future<void> _open(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null) return;
    try {
      final result = await Api(widget.token).get('/api/admin/mobile/v2/users/$id');
      if (!mounted) return;
      final detail = result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
      final user = detail['user'] is Map ? Map<String, dynamic>.from(detail['user'] as Map) : row;
      final stats = detail['stats'] is Map ? Map<String, dynamic>.from(detail['stats'] as Map) : <String, dynamic>{};
      final orders = asMaps(detail['orders']);
      final paidOrders = orders.where((o) => o['status']?.toString().toLowerCase() == 'paid').length;
      final paidTotal = orders
          .where((o) => o['status']?.toString().toLowerCase() == 'paid')
          .fold<num>(0, (sum, o) => sum + ((o['amount'] as num?) ?? 0));
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: kSurface,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(user['email']?.toString() ?? 'Пользователь #$id',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                Text('ID: $id · создан: ${user['created_at'] ?? '—'}',
                  style: const TextStyle(color: kFog, fontSize: 12)),
                if ((row['telegram'] ?? '').toString().isNotEmpty)
                  Text('Telegram: ${row['telegram']}', style: const TextStyle(color: kFog, fontSize: 12)),
                const SizedBox(height: 8),
                Text('Email: ${user['email_verified'] == true || user['email_verified'] == 1 ? 'подтверждён' : 'не подтверждён'}',
                  style: const TextStyle(color: kNeon)),
                Text('Заказов: ${stats['orders_count'] ?? row['orders_count'] ?? 0} · оплачено: ${stats['paid_orders'] ?? paidOrders}',
                  style: const TextStyle(color: kFog)),
                Text('Сумма оплат: ${stats['paid_total'] ?? paidTotal} ₽',
                  style: const TextStyle(color: kFog)),
                const SizedBox(height: 14),
                if (user['email_verified'] != true && user['email_verified'] != 1)
                  FilledButton(
                    onPressed: () async {
                      try {
                        await Api(widget.token).post('/api/admin/mobile/v2/users/$id/verify');
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                        await _fetch();
                        if (mounted) toast(context, 'Email подтверждён');
                      } catch (e) {
                        if (mounted) toast(context, '$e', err: true);
                      }
                    },
                    child: const Text('Подтвердить email'),
                  ),
                OutlinedButton(
                  onPressed: () async {
                    final controller = TextEditingController();
                    final password = await showDialog<String>(
                      context: context,
                      builder: (d) => AlertDialog(
                        backgroundColor: kSurface,
                        title: const Text('Сброс пароля'),
                        content: TextField(
                          controller: controller,
                          obscureText: true,
                          autofocus: true,
                          decoration: const InputDecoration(labelText: 'Новый пароль', helperText: 'Минимум 10 символов'),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
                          FilledButton(onPressed: () => Navigator.pop(d, controller.text), child: const Text('Продолжить')),
                        ],
                      ),
                    );
                    controller.dispose();
                    if (password == null || password.length < 10) {
                      if (password != null && mounted) toast(context, 'Пароль должен содержать минимум 10 символов', err: true);
                      return;
                    }
                    if (!mounted || !await ask(context, 'Сбросить пароль и завершить все сессии пользователя?')) return;
                    try {
                      await Api(widget.token).post('/api/admin/mobile/v2/users/$id/password', {'new_password': password});
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      if (mounted) toast(context, 'Пароль изменён, все сессии завершены');
                    } catch (e) {
                      if (mounted) toast(context, '$e', err: true);
                    }
                  },
                  child: const Text('Сбросить пароль и завершить сессии'),
                ),
                TextButton(
                  onPressed: () async {
                    final ok = await ask(context, 'Удалить клиента $id?',
                        body: 'Заказы и подписка останутся в архиве, вход будет закрыт.');
                    if (!ok) return;
                    try {
                      await Api(widget.token).delete('/api/admin/mobile/v3/users/$id');
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      if (mounted) {
                        toast(context, 'Клиент удалён');
                        _fetch();
                      }
                    } catch (e) {
                      if (mounted) toast(context, '$e', err: true);
                    }
                  },
                  child: const Text('Удалить клиента', style: TextStyle(color: kHot)),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ClientCardPage(
                        token: widget.token,
                        uid: id,
                        fallbackEmail: user['email']?.toString(),
                      ),
                    ));
                  },
                  icon: const Icon(Icons.badge_outlined, size: 18),
                  label: const Text('Карточка клиента 360'),
                ),
                const SizedBox(height: 12),
                const Text('История заказов', style: TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                if (orders.isEmpty) const EmptyBox('Заказов нет'),
                ...orders.map((o) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: NeonCard(
                    pad: const EdgeInsets.all(12),
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Заказ #${o['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('${ruStatus(o['status'])} · ${o['created_at'] ?? '—'}',
                          style: const TextStyle(color: kFog, fontSize: 12)),
                      ])),
                      Text('${o['amount'] ?? 0} ₽', style: const TextStyle(color: kNeon, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                )),
              ]),
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async { _off = 0; await _fetch(); },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TextField(
            controller: _c,
            decoration: InputDecoration(
              hintText: 'Поиск по email',
              suffixIcon: IconButton(onPressed: () { _off = 0; _fetch(); }, icon: const Icon(Icons.search)),
            ),
            onSubmitted: (_) { _off = 0; _fetch(); },
          ),
          if (_load) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Нет пользователей'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NeonCard(
              onTap: () => _open(r),
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                CircleAvatar(backgroundColor: kNeon.withValues(alpha: .12), child: const Icon(Icons.person, color: kNeon, size: 18)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r['email']?.toString() ?? 'Пользователь #${r['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('ID: ${r['id'] ?? '—'} · Заказов: ${r['orders_count'] ?? 0}', style: const TextStyle(color: kFog, fontSize: 12)),
                  Text(r['email_verified'] == true || r['email_verified'] == 1 ? 'Email подтверждён' : 'Email не подтверждён',
                    style: TextStyle(color: r['email_verified'] == true || r['email_verified'] == 1 ? kNeon : kWarn, fontSize: 12)),
                ])),
                const Icon(Icons.chevron_right, color: kFog),
              ]),
            ),
          )),
          if (_rows.isNotEmpty)
            Row(children: [
              TextButton(onPressed: _off <= 0 || _load ? null : () { setState(() => _off = (_off - _lim).clamp(0, 1 << 30)); _fetch(); }, child: const Text('Назад')),
              TextButton(onPressed: _load || _off + _rows.length >= _total ? null : () { setState(() => _off += _lim); _fetch(); }, child: const Text('Далее')),
              Text('Всего: $_total', style: const TextStyle(color: kFog, fontSize: 12)),
            ]),
        ],
      ),
    );
  }
}
