part of 'main.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({required this.token, super.key});
  final String token;
  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  int _days = 30;
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await Api(widget.token).get('/api/admin/mobile/overview');
      if (result is! Map) throw const ApiErr('Некорректный ответ API');
      final orders = result['orders'] is Map ? Map<String, dynamic>.from(result['orders']) : <String, dynamic>{};
      final users = result['users'] is Map ? Map<String, dynamic>.from(result['users']) : <String, dynamic>{};
      final byDay = result['by_day'] is List ? (result['by_day'] as List).whereType<Map>().take(_days).toList() : <Map>[];
      final paid = (orders['paid'] as num?)?.toDouble() ?? 0;
      final revenueTotal = (orders['revenue'] as num?)?.toDouble() ?? 0;
      if (mounted) setState(() => _data = {
        'current': {
          'revenue': revenueTotal,
          'paid_orders': paid,
          'registrations': users['total'] ?? 0,
          'average_check': paid > 0 ? revenueTotal / paid : 0,
        },
        'revenue_by_day': byDay,
        'registrations_by_day': <Map>[],
        'top_plans': <Map>[],
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _number(dynamic value) => value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  String _money(dynamic value) => '${_number(value).toStringAsFixed(0)} ₽';

  Future<void> _exportCsv() async {
    final revenue = (_data['revenue_by_day'] as List? ?? const []).whereType<Map>();
    final registrations = (_data['registrations_by_day'] as List? ?? const []).whereType<Map>();
    final plans = (_data['top_plans'] as List? ?? const []).whereType<Map>();
    final lines = <String>[
      'Раздел;Показатель;Значение;Период;Дней',
      'Итоги;Выручка; ${_data['current'] is Map ? (_data['current'] as Map)['revenue'] ?? 0 : 0};;$_days',
      'Итоги;Оплаченные заказы; ${_data['current'] is Map ? (_data['current'] as Map)['paid_orders'] ?? 0 : 0};;$_days',
      'Итоги;Регистрации; ${_data['current'] is Map ? (_data['current'] as Map)['registrations'] ?? 0 : 0};;$_days',
      ...revenue.map((r) => 'Выручка по дням;${r['day']};${r['revenue']};;$_days'),
      ...registrations.map((r) => 'Регистрации по дням;${r['day']};${r['registrations']};;$_days'),
      ...plans.map((r) => 'Тарифы;${r['plan']};${r['orders']} заказов / ${r['revenue']} ₽;;$_days'),
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (mounted) toast(context, 'CSV-отчёт скопирован. Его можно вставить в Excel.');
  }

  @override
  Widget build(BuildContext context) {
    final current = _data['current'] is Map ? Map<String, dynamic>.from(_data['current']) : <String, dynamic>{};
    final previous = _data['previous'] is Map ? Map<String, dynamic>.from(_data['previous']) : <String, dynamic>{};
    final revenue = (_data['revenue_by_day'] as List? ?? const []).whereType<Map>().toList();
    final registrations = (_data['registrations_by_day'] as List? ?? const []).whereType<Map>().toList();
    final plans = (_data['top_plans'] as List? ?? const []).whereType<Map>().toList();
    final maxRevenue = revenue.fold<double>(1, (m, r) => _number(r['revenue']) > m ? _number(r['revenue']) : m);
    final maxUsers = registrations.fold<double>(1, (m, r) => _number(r['registrations']) > m ? _number(r['registrations']) : m);
    final revenueDelta = _number(previous['revenue']) == 0 ? null :
        ((_number(current['revenue']) - _number(previous['revenue'])) / _number(previous['revenue'])) * 100;
    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          NeonCard(accent: kLilac, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('АНАЛИТИКА ПРОДАЖ', style: TextStyle(color: kLilac, fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('Показатели за период', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 дней')),
                ButtonSegment(value: 30, label: Text('30 дней')),
                ButtonSegment(value: 90, label: Text('90 дней')),
                ButtonSegment(value: 365, label: Text('Год')),
              ],
              selected: {_days},
              onSelectionChanged: (v) { setState(() => _days = v.first); _fetch(); },
            ),
            if (_loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(color: kNeon)),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: ErrBox(_error!, onRetry: _fetch)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _loading || _data.isEmpty ? null : _exportCsv,
              icon: const Icon(Icons.file_download_outlined),
              label: const Text('Скопировать отчёт CSV для Excel'),
            ),
          ])),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _metric('Выручка', _money(current['revenue']), kNeon)),
            const SizedBox(width: 8),
            Expanded(child: _metric('Оплачено', '${current['paid_orders'] ?? 0}', kHot)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _metric('Клиенты всего', '${current['registrations'] ?? 0}', kLilac)),
            const SizedBox(width: 8),
            Expanded(child: _metric('Средний чек', _money(current['average_check']), kWarn)),
          ]),
          const SizedBox(height: 12),
          const NeonCard(child: Text(
            'Данные загружаются из действующего API Production. Историческое сравнение, регистрации по дням и разбивка по тарифам пока не предоставляются сервером.',
            style: TextStyle(color: kFog, fontSize: 12),
          )),
          const SizedBox(height: 16),
          const Text('Выручка по дням', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (revenue.isEmpty) const EmptyBox('Нет данных за выбранный период')
          else NeonCard(child: Column(children: revenue.map((r) {
            final amount = _number(r['revenue']);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                SizedBox(width: 82, child: Text('${r['day'] ?? '—'}', style: const TextStyle(fontSize: 11, color: kFog))),
                Expanded(child: LinearProgressIndicator(value: (amount / maxRevenue).clamp(0.0, 1.0).toDouble(), minHeight: 7, backgroundColor: kElev)),
                const SizedBox(width: 8),
                SizedBox(width: 76, child: Text(_money(amount), textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
              ]),
            );
          }).toList())),
          const SizedBox(height: 16),
          const Text('Регистрации по дням', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (registrations.isEmpty) const EmptyBox('Нет данных о регистрациях')
          else NeonCard(child: Column(children: registrations.map((r) {
            final count = _number(r['registrations']);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                SizedBox(width: 82, child: Text('${r['day'] ?? '—'}', style: const TextStyle(fontSize: 11, color: kFog))),
                Expanded(child: LinearProgressIndicator(value: (count / maxUsers).clamp(0.0, 1.0).toDouble(), minHeight: 7, backgroundColor: kElev)),
                const SizedBox(width: 8),
                SizedBox(width: 34, child: Text('${count.toInt()}', textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
              ]),
            );
          }).toList())),
          const SizedBox(height: 16),
          const Text('Популярные тарифы', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (plans.isEmpty) const EmptyBox('Нет продаж тарифов за период')
          else ...plans.map((p) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: NeonCard(child: Row(children: [
              Expanded(child: Text('${p['plan'] ?? 'Без названия'}', style: const TextStyle(fontWeight: FontWeight.w800))),
              Text('${p['orders'] ?? 0} продаж · ${_money(p['revenue'])}', style: const TextStyle(color: kNeon, fontSize: 12)),
            ])),
          )),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, Color color) => NeonCard(
    accent: color,
    pad: const EdgeInsets.all(13),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: kFog, fontSize: 11)),
      const SizedBox(height: 5),
      Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900)),
    ]),
  );

  Widget _compare(String label, dynamic current, dynamic previous, double? delta) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(color: kFog, fontSize: 12))),
      Text('${current ?? 0}', style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(width: 12),
      Text('было ${previous ?? 0}', style: const TextStyle(color: kFog, fontSize: 11)),
      if (delta != null) ...[
        const SizedBox(width: 8),
        Text('${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)}%',
          style: TextStyle(color: delta >= 0 ? kNeon : kHot, fontSize: 11, fontWeight: FontWeight.w800)),
      ],
    ]),
  );
}
