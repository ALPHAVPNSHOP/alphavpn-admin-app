part of 'main.dart';

class DashPage extends StatefulWidget {
  const DashPage({required this.token, required this.go, super.key});
  final String token;
  final ValueChanged<int> go;
  @override
  State<DashPage> createState() => _DashPageState();
}

class _DashPageState extends State<DashPage> {
  bool _load = true;
  String? _err;
  Map<String, dynamic>? _d;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _load = true; _err = null; });
    try {
      final r = await Api(widget.token).get('/api/admin/mobile/overview');
      if (mounted) setState(() => _d = r is Map ? Map<String, dynamic>.from(r) : null);
    } catch (e) {
      if (mounted) setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _load = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = _d?['orders'] is Map ? Map<String, dynamic>.from(_d!['orders'] as Map) : <String, dynamic>{};
    final users = _d?['users'] is Map ? Map<String, dynamic>.from(_d!['users'] as Map) : <String, dynamic>{};
    final rawRecent = _d?['recent_orders'] ?? _d?['recent'];
    final recent = rawRecent is List ? rawRecent : const [];
    final rawByDay = _d?['by_day'];
    final byDay = rawByDay is List ? rawByDay.whereType<Map>().toList() : const [];
    final revenueValues = byDay.map((e) => (e['revenue'] as num?)?.toDouble() ?? 0.0).toList();
    final maxRevenue = revenueValues.isEmpty ? 1.0 : revenueValues.fold<double>(1.0, (a, b) => a > b ? a : b);

    return RefreshIndicator(
      onRefresh: _fetch,
      color: kNeon,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          NeonCard(
            accent: kHot,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('ПАНЕЛЬ МОНИТОРИНГА', style: TextStyle(color: kHot, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w900))),
                IconButton(onPressed: _load ? null : _fetch, icon: const Icon(Icons.refresh, size: 20)),
              ]),
              const Text('Показатели сервиса', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Pill(_err == null && _d != null ? 'В СЕТИ' : 'НЕТ СВЯЗИ', color: _err == null && _d != null ? kNeon : kHot),
              if (_load) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(color: kNeon)),
              if (_err != null) ...[
                const SizedBox(height: 10),
                ErrBox(_err!, onRetry: _fetch),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const NetDiagPage()),
                    ),
                    icon: const Icon(Icons.troubleshoot, size: 18),
                    label: const Text('Диагностика сети'),
                  ),
                ),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _metric('Клиенты', '${users['total'] ?? '—'}', kNeon)),
            const SizedBox(width: 10),
            Expanded(child: _metric('Заказы', '${orders['total'] ?? '—'}', kLilac)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _metric('Оплачено', '${orders['paid'] ?? '—'}', kHot)),
            const SizedBox(width: 10),
            Expanded(child: _metric('Выручка', '${orders['revenue'] ?? '—'} ₽', kWarn)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _metric('Email подтверждены', '${users['verified'] ?? '—'}', kNeon)),
            const SizedBox(width: 10),
            Expanded(child: _metric('Ожидают оплату', '${orders['pending'] ?? '—'}', kWarn)),
          ]),
          const SizedBox(height: 16),
          const Text('Быстрый переход', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          _jump('Клиенты', Icons.people, () => widget.go(1)),
          _jump('Подписки', Icons.key, () => widget.go(2)),
          _jump('Поддержка', Icons.support_agent, () => widget.go(4)),
          const SizedBox(height: 16),
          const Text('Выручка за последние дни', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (byDay.isEmpty) const EmptyBox('Нет данных по дням')
          else NeonCard(
            child: Column(children: [
              ...byDay.map((raw) {
                final day = raw['day']?.toString() ?? '—';
                final revenue = (raw['revenue'] as num?)?.toDouble() ?? 0.0;
                final ratio = (revenue / maxRevenue).clamp(0.0, 1.0).toDouble();
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(children: [
                    SizedBox(width: 78, child: Text(day, style: const TextStyle(color: kFog, fontSize: 11))),
                    Expanded(child: LinearProgressIndicator(value: ratio, minHeight: 7, backgroundColor: kElev)),
                    const SizedBox(width: 8),
                    SizedBox(width: 72, child: Text('${revenue.toStringAsFixed(0)} ₽',
                      textAlign: TextAlign.end, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))),
                  ]),
                );
              }),
            ]),
          ),
          const SizedBox(height: 16),
          const Text('Последние заказы', style: TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (recent.isEmpty) const EmptyBox('Нет заказов')
          else ...recent.take(6).whereType<Map>().map((raw) {
            final r = Map<String, dynamic>.from(raw);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NeonCard(
                pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('#${r['id'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('${r['email'] ?? ''} · ${r['status'] ?? ''}', style: const TextStyle(color: kFog, fontSize: 12)),
                  ])),
                  Text('${r['amount'] ?? r['sum'] ?? ''}', style: const TextStyle(color: kNeon, fontWeight: FontWeight.w700)),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _metric(String l, String v, Color c) => NeonCard(
        accent: c,
        pad: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, style: const TextStyle(color: kFog, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(v, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: c)),
        ]),
      );

  Widget _jump(String t, IconData i, VoidCallback on) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: NeonCard(
          onTap: on,
          pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Icon(i, color: kNeon),
            const SizedBox(width: 12),
            Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800))),
            const Icon(Icons.chevron_right, color: kFog),
          ]),
        ),
      );
}
