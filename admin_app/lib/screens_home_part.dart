part of 'main.dart';

class AdminSection {
  const AdminSection(this.title, this.icon, this.keyName);
  final String title;
  final IconData icon;
  final String keyName;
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
  String? _usersQuery;
  String? _subsQuery;
  String? _ordersQuery;

  static const _sections = [
    AdminSection('Обзор', Icons.space_dashboard_rounded, 'overview'),
    AdminSection('Пользователи', Icons.people_alt_outlined, 'users'),
    AdminSection('Подписки', Icons.vpn_key_outlined, 'subscriptions'),
    AdminSection('Платежи', Icons.payments_outlined, 'payments'),
    AdminSection('VPN-серверы', Icons.dns_outlined, 'servers'),
    AdminSection('Поддержка', Icons.support_agent, 'support'),
    AdminSection('Уведомления', Icons.notifications_none, 'notifications'),
    AdminSection('Журнал', Icons.receipt_long_outlined, 'audit'),
    AdminSection('Настройки', Icons.tune, 'settings'),
  ];

  int get _mobileIdx {
    if (_index <= 2) return _index;
    if (_index == 4) return 3;
    return 4;
  }

  Future<void> _more() async {
    const extra = [3, 5, 6, 7, 8];
    final sel = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: _accent.withValues(alpha: .15)),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            shrinkWrap: true,
            children: [
              const Text('Все разделы', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              ...extra.map((i) => ListTile(
                leading: Icon(_sections[i].icon, color: _accent),
                title: Text(_sections[i].title),
                onTap: () => Navigator.pop(ctx, i),
              )),
            ],
          ),
        ),
      ),
    );
    if (sel != null && mounted) setState(() => _index = sel);
  }

  Future<void> _globalSearch() async {
    final c = TextEditingController();
    var loading = false;
    String? err;
    final results = <Map<String, dynamic>>[];

    Future<void> run(StateSetter setSt) async {
      final q = c.text.trim();
      if (q.isEmpty) { setSt(() => err = 'Введите запрос'); return; }
      setSt(() { loading = true; err = null; results.clear(); });
      try {
        final api = AdminApi(widget.token);
        final qp = Uri(queryParameters: {'q_': q, 'limit': '8', 'offset': '0'}).query;
        for (final t in [
          (1, 'users', '/api/admin/mobile/users'),
          (2, 'subscriptions', '/api/admin/mobile/subscriptions'),
          (3, 'payments', '/api/admin/mobile/orders'),
        ]) {
          final data = await api.get('${t.$3}?$qp');
          final raw = data['items'];
          if (raw is List) {
            for (final row in raw.whereType<Map>().take(6)) {
              final m = Map<String, dynamic>.from(row);
              final id = m['id']?.toString() ?? '';
              results.add({
                'index': t.$1,
                'query': q,
                'title': m['email']?.toString() ?? m['username']?.toString() ?? m['remnawave_username']?.toString() ?? '#$id',
                'subtitle': 'ID $id · ${m['status'] ?? t.$2}',
              });
            }
          }
        }
        if (results.isEmpty) err = 'Ничего не найдено';
      } catch (e) {
        err = '$e';
      } finally {
        setSt(() => loading = false);
      }
    }

    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: _panel,
          title: const Text('Глобальный поиск'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: c,
                onSubmitted: (_) => loading ? null : run(setSt),
                decoration: const InputDecoration(hintText: 'email, username, id…', prefixIcon: Icon(Icons.search)),
              ),
              if (loading) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
              if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: _danger))),
              if (results.isNotEmpty)
                SizedBox(
                  height: 220,
                  child: ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      final it = results[i];
                      return ListTile(
                        dense: true,
                        title: Text('${it['title']}'),
                        subtitle: Text('${it['subtitle']}'),
                        onTap: () => Navigator.pop(ctx, it),
                      );
                    },
                  ),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Закрыть')),
            FilledButton(onPressed: loading ? null : () => run(setSt), child: const Text('Искать')),
          ],
        ),
      ),
    );
    c.dispose();
    if (selected != null && mounted) {
      final idx = selected['index'] as int? ?? 1;
      final q = selected['query']?.toString() ?? '';
      setState(() {
        _index = idx;
        if (idx == 1) _usersQuery = q;
        if (idx == 2) _subsQuery = q;
        if (idx == 3) _ordersQuery = q;
      });
    }
  }

  Widget _page() {
    final s = _sections[_index];
    switch (s.keyName) {
      case 'overview':
        return OverviewPage(token: widget.token, onNavigate: (i) => setState(() => _index = i));
      case 'users':
        return UsersPage(token: widget.token, initialQuery: _usersQuery);
      case 'subscriptions':
        return SubsPage(token: widget.token, initialQuery: _subsQuery);
      case 'payments':
        return OrdersPage(token: widget.token, initialQuery: _ordersQuery);
      case 'support':
        return SupportPage(token: widget.token);
      case 'audit':
        return AuditPage(token: widget.token);
      default:
        return StatusPage(section: s, token: widget.token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _sections[_index];
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_accent, _accent2]),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.shield_rounded, color: Color(0xFF04120E), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('ALPHA VPN', style: TextStyle(fontSize: 10, letterSpacing: 2, color: _accent, fontWeight: FontWeight.w900)),
            Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ])),
        ]),
        actions: [
          IconButton(tooltip: 'Поиск', onPressed: _globalSearch, icon: const Icon(Icons.search_rounded)),
          IconButton(tooltip: 'Выйти', onPressed: widget.onLogout, icon: const Icon(Icons.logout_rounded)),
          const SizedBox(width: 6),
        ],
      ),
      body: Row(children: [
        if (wide)
          SizedBox(
            width: 230,
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: [
                for (var i = 0; i < _sections.length; i++)
                  ListTile(
                    selected: _index == i,
                    selectedTileColor: _accent.withValues(alpha: .08),
                    leading: Icon(_sections[i].icon, color: _index == i ? _accent : _muted),
                    title: Text(_sections[i].title, style: TextStyle(fontSize: 13, fontWeight: _index == i ? FontWeight.w800 : FontWeight.w500)),
                    onTap: () => setState(() => _index = i),
                  ),
              ],
            ),
          ),
        Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: KeyedSubtree(key: ValueKey(_index), child: _page()))),
      ]),
      bottomNavigationBar: wide ? null : NavigationBar(
        height: 70,
        selectedIndex: _mobileIdx,
        onDestinationSelected: (v) {
          if (v == 4) {
            _more();
          } else {
            setState(() => _index = const [0, 1, 2, 4][v]);
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Обзор'),
          NavigationDestination(icon: Icon(Icons.people_alt_outlined), selectedIcon: Icon(Icons.people_alt), label: 'Клиенты'),
          NavigationDestination(icon: Icon(Icons.vpn_key_outlined), selectedIcon: Icon(Icons.vpn_key), label: 'Подписки'),
          NavigationDestination(icon: Icon(Icons.dns_outlined), selectedIcon: Icon(Icons.dns), label: 'Узлы'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Ещё'),
        ],
      ),
    );
  }
}
