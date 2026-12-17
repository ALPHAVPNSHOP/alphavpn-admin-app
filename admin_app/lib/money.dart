part of 'main.dart';

class MoneyPage extends StatefulWidget {
  const MoneyPage({required this.token, this.q, super.key});
  final String token;
  final String? q;
  @override
  State<MoneyPage> createState() => _MoneyPageState();
}

class _MoneyPageState extends State<MoneyPage> {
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
  void didUpdateWidget(covariant MoneyPage old) {
    super.didUpdateWidget(old);
    if (widget.q != old.q) {
      _c.text = widget.q ?? '';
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
      final data = await Api(widget.token).get('/api/admin/mobile/orders?${Uri(queryParameters: p).query}');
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
      final data = await Api(widget.token).get('/api/admin/mobile/v2/orders/$id');
      final order = data is Map && data['order'] is Map
          ? Map<String, dynamic>.from(data['order'] as Map)
          : row;
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: kSurface,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Заказ #${order['id'] ?? id}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                Text('${order['email'] ?? '—'} · ${order['amount'] ?? 0} ₽',
                  style: const TextStyle(color: kNeon, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _detail('Статус заказа', ruStatus(order['status'])),
                _detail('Тариф', order['plan_name_snapshot'] ?? order['plan_id']),
                _detail('Провайдер', order['payment_provider']),
                _detail('Способ оплаты', order['payment_method']),
                _detail('Статус платежа', order['payment_status']),
                _detail('Транзакция Platega', order['payment_transaction_id']),
                _detail('Выдача доступа', order['provisioning_status']),
                _detail('Обновление выдачи', order['provisioning_updated_at']),
                _detail('Возврат', order['refund_status']),
                _detail('Отзыв доступа после возврата', order['refund_revocation_status']),
                _detail('Создан', order['created_at']),
                _detail('Оплачен', order['paid_at']),
                _detail('Подписка до', order['expires_at']),
                _detail('Remnawave username', order['remnawave_username']),
                if ((order['subscription_url'] ?? '').toString().isNotEmpty)
                  SelectableText('Ссылка подписки: ${order['subscription_url']}',
                    style: const TextStyle(color: kFog, fontSize: 12)),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(
                    onPressed: () => _showPlatega(id),
                    child: const Text('Данные Platega'),
                  ),
                  OutlinedButton(
                    onPressed: () => _changeStatus(id, c, order['status']),
                    child: const Text('Изменить статус'),
                  ),
                  OutlinedButton(
                    onPressed: () => _refund(id, c),
                    child: const Text('Вернуть деньги'),
                  ),
                  TextButton(
                    onPressed: () => _deleteOrder(id, c),
                    child: const Text('Удалить заказ', style: TextStyle(color: kHot)),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }


  Future<void> _showPlatega(String id) async {
    try {
      final data = await Api(widget.token).get('/api/admin/mobile/v3/orders/$id/platega');
      if (!mounted) return;
      final text = const JsonEncoder.withIndent('  ').convert(data);
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          backgroundColor: kSurface,
          title: Text('Платёж по заказу $id'),
          content: SingleChildScrollView(
            child: SelectableText(text, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (d.mounted) Navigator.pop(d);
              },
              child: const Text('Скопировать'),
            ),
            FilledButton(onPressed: () => Navigator.pop(d), child: const Text('Закрыть')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _changeStatus(String id, BuildContext sheetContext, dynamic current) async {
    const statuses = {
      'pending': 'Ожидает оплаты',
      'paid': 'Оплачен',
      'failed': 'Ошибка',
      'expired': 'Истёк',
      'refunded': 'Возврат',
    };
    final picked = await showDialog<String>(
      context: context,
      builder: (d) => SimpleDialog(
        backgroundColor: kSurface,
        title: Text('Статус заказа $id'),
        children: [
          for (final entry in statuses.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(d, entry.key),
              child: Row(children: [
                Icon(entry.key == '$current' ? Icons.radio_button_checked : Icons.radio_button_off,
                    size: 16, color: entry.key == '$current' ? kNeon : kFog),
                const SizedBox(width: 10),
                Text('${entry.value} (${entry.key})'),
              ]),
            ),
        ],
      ),
    );
    if (picked == null || picked == '$current') return;
    try {
      await Api(widget.token).patch('/api/admin/mobile/v3/orders/$id', {'status': picked});
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (mounted) {
        toast(context, 'Статус изменён на ${statuses[picked]}');
        _fetch();
      }
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _refund(String id, BuildContext sheetContext) async {
    final ok = await ask(context, 'Оформить возврат по заказу $id?',
        body: 'Платёж будет возвращён, доступ отозван согласно правилам возврата.');
    if (!ok) return;
    try {
      await Api(widget.token).post('/api/admin/mobile/v3/orders/$id/refund');
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (mounted) {
        toast(context, 'Возврат оформлен');
        _fetch();
      }
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _deleteOrder(String id, BuildContext sheetContext) async {
    if (!await ask(context, 'Удалить заказ $id?', body: 'Удаление из базы необратимо.')) return;
    try {
      await Api(widget.token).delete('/api/admin/mobile/v3/orders/$id');
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (mounted) {
        toast(context, 'Заказ удалён');
        _fetch();
      }
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Future<void> _export() async {
    try {
      final api = Api(widget.token);
      final query = <String, String>{};
      if (_c.text.trim().isNotEmpty) query['q_'] = _c.text.trim();
      final path = '/api/admin/mobile/v3/orders/export';
      final text = await api.getText(query.isEmpty ? path : '$path?${Uri(queryParameters: query).query}');
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) toast(context, 'CSV скопирован в буфер обмена');
    } catch (e) {
      if (mounted) toast(context, '$e', err: true);
    }
  }

  Widget _detail(String label, dynamic value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 142, child: Text(label, style: const TextStyle(color: kFog, fontSize: 12))),
      Expanded(child: Text(value?.toString().isNotEmpty == true ? value.toString() : '—',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async { _off = 0; await _fetch(); },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(children: [
            const Pill('ОПЕРАЦИИ ДОСТУПНЫ', color: kNeon),
            const Spacer(),
            TextButton.icon(
              onPressed: _export,
              icon: const Icon(Icons.download_outlined, size: 16),
              label: const Text('CSV', style: TextStyle(fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _c,
            decoration: InputDecoration(hintText: 'Поиск заказов', suffixIcon: IconButton(onPressed: () { _off = 0; _fetch(); }, icon: const Icon(Icons.search))),
            onSubmitted: (_) { _off = 0; _fetch(); },
          ),
          if (_load) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator(color: kNeon)),
          if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: ErrBox(_err!, onRetry: _fetch)),
          if (!_load && _err == null && _rows.isEmpty) const EmptyBox('Нет заказов'),
          ..._rows.map((r) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NeonCard(
              onTap: () => _open(r),
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Заказ №${r['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${r['email'] ?? ''} · ${ruStatus(r['status'])}', style: const TextStyle(color: kFog, fontSize: 12)),
                ])),
                Text('${r['amount'] ?? r['sum'] ?? ''} ₽', style: const TextStyle(color: kNeon, fontWeight: FontWeight.w700)),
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
