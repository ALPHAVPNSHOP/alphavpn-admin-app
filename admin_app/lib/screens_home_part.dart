part of 'main.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({required this.token, required this.onLogout, super.key});
  final String token;
  final Future<void> Function() onLogout;

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _index = 0;
  final Map<String, String> _sectionQueries = <String, String>{};
  static const _sections = [
    AdminSection('Обзор', Icons.grid_view_rounded, 'overview'),
    AdminSection('Пользователи', Icons.people_alt_outlined, 'users'),
    AdminSection('Подписки', Icons.card_membership_outlined, 'subscriptions'),
    AdminSection('Платежи', Icons.payments_outlined, 'payments'),
    AdminSection('VPN-серверы', Icons.dns_outlined, 'servers'),
    AdminSection('Поддержка', Icons.support_agent, 'support'),
    AdminSection('Уведомления', Icons.notifications_none, 'notifications'),
    AdminSection('Журнал действий', Icons.receipt_long_outlined, 'audit'),
    AdminSection('Настройки приложения', Icons.tune, 'settings'),
  ];

  int get _mobileSelectedIndex {
    if (_index == 0) return 0;
    if (_index == 1) return 1;
    if (_index == 2) return 2;
    if (_index == 4) return 3;
    return 4;
  }

  Future<void> _showMoreSections() async {
    const indexes = [3, 5, 6, 7, 8];
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .72,
        child: Container(
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: _accent.withValues(alpha: .16)),
          ),
          child: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              children: [
                const Text('Все разделы', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                ...indexes.map((i) {
                  final s = _sections[i];
                  return ListTile(
                    leading: Icon(s.icon, color: _accent),
                    title: Text(s.title),
                    onTap: () => Navigator.pop(sheetContext, i),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected != null && mounted) setState(() => _index = selected);
  }

  @override
  Widget build(BuildContext context) {
    final section = _sections[_index];
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_accent, Color(0xFF75A7FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.shield_rounded, color: Color(0xFF07130F), size: 23),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ALPHA VPN', style: TextStyle(
                    fontSize: 10, letterSpacing: 2.2, color: _accent, fontWeight: FontWeight.w900,
                  )),
                  Text(section.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Выйти',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          if (wide)
            SizedBox(
              width: 240,
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  for (var i = 0; i < _sections.length; i++)
                    ListTile(
                      selected: _index == i,
                      leading: Icon(_sections[i].icon),
                      title: Text(_sections[i].title, style: const TextStyle(fontSize: 13)),
                      onTap: () => setState(() => _index = i),
                    ),
                ],
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _index == 0
                  ? OverviewPage(
                      key: const ValueKey('overview'),
                      token: widget.token,
                      onNavigate: (index) => setState(() => _index = index),
                    )
                  : section.keyName == 'support'
                      ? SupportPage(key: const ValueKey('support'), token: widget.token)
                      : {'servers', 'notifications', 'settings'}.contains(section.keyName)
                          ? _StatusPage(key: ValueKey(section.keyName), section: section, token: widget.token)
                          : _ModulePage(
                              key: ValueKey(section.keyName),
                              section: section,
                              token: widget.token,
                              initialQuery: _sectionQueries[section.keyName],
                            ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: !wide
          ? NavigationBar(
              height: 70,
              selectedIndex: _mobileSelectedIndex,
              onDestinationSelected: (value) {
                if (value == 4) {
                  _showMoreSections();
                } else {
                  const indexes = [0, 1, 2, 4];
                  setState(() => _index = indexes[value]);
                }
              },
              destinations: const [
                NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Обзор'),
                NavigationDestination(icon: Icon(Icons.people_alt_outlined), selectedIcon: Icon(Icons.people_alt), label: 'Клиенты'),
                NavigationDestination(icon: Icon(Icons.vpn_key_outlined), selectedIcon: Icon(Icons.vpn_key), label: 'Подписки'),
                NavigationDestination(icon: Icon(Icons.dns_outlined), selectedIcon: Icon(Icons.dns), label: 'Узлы'),
                NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Ещё'),
              ],
            )
          : null,
    );
  }
}
