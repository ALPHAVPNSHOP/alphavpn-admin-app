part of 'main.dart';

class CommandShell extends StatefulWidget {
  const CommandShell({required this.token, required this.onLogout, super.key});
  final String token;
  final Future<void> Function() onLogout;
  @override
  State<CommandShell> createState() => _CommandShellState();
}

class _CommandShellState extends State<CommandShell> {
  int _tab = 0;
  late final AlertsWatcher _alerts = AlertsWatcher(widget.token);

  @override
  void initState() {
    super.initState();
    _alerts.onGrow = (n) {
      if (mounted) toast(context, 'Новое событие в админке: непрочитанных $n');
    };
    _alerts.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppUpdater.check(context, silent: true);
      unawaited(AlertsPush.askPermission());
    });
  }

  @override
  void dispose() {
    _alerts.stop();
    _alerts.dispose();
    super.dispose();
  }

  String? _uq, _sq, _oq;
  late final List<Widget?> _pageCache = List<Widget?>.filled(_titles.length, null);

  static const _titles = ['Обзор', 'Клиенты', 'Подписки', 'Заказы', 'Поддержка', 'Серверы', 'Уведомления', 'Аудит', 'Настройки', 'Аналитика', 'Мои инструменты', 'Тарифы', 'Триалы', 'Безопасность', 'Экосистема', 'Агент', 'Узлы', 'Антифрод'];
  static const _icons = [
    Icons.dashboard_outlined, Icons.people_outline, Icons.key_outlined,
    Icons.payments_outlined, Icons.support_agent_outlined, Icons.dns_outlined,
    Icons.notifications_outlined, Icons.history, Icons.tune, Icons.analytics_outlined, Icons.build_circle_outlined,
    Icons.sell_outlined, Icons.timer_outlined, Icons.shield_outlined, Icons.hub_outlined,
    Icons.smart_toy_outlined, Icons.dns_outlined, Icons.policy_outlined,
  ];

  static const _sections = <String, List<int>>{
    'Продажи': [11, 12],
    'Клиенты и поддержка': [4, 6],
    'Инфраструктура': [5, 14, 16],
    'Защита': [13, 7, 17],
    'Прочее': [8, 9, 10, 15],
  };

  Widget _createPage(int index) {
    switch (index) {
      case 0: return DashPage(token: widget.token, go: _go);
      case 1: return UsersPage(token: widget.token, q: _uq);
      case 2: return SubsPage(token: widget.token, q: _sq);
      case 3: return MoneyPage(token: widget.token, q: _oq);
      case 4: return HelpPage(token: widget.token);
      case 5: return MiscPage(token: widget.token, kind: 'servers');
      case 6: return AlertsPage(token: widget.token, watcher: _alerts);
      case 7: return MiscPage(token: widget.token, kind: 'audit');
      case 8: return MiscPage(token: widget.token, kind: 'settings');
      case 9: return AnalyticsPage(token: widget.token);
      case 10: return const LocalToolsPage();
      case 11: return PlansPage(token: widget.token);
      case 12: return TrialsPage(token: widget.token);
      case 13: return SecurityPage(token: widget.token);
      case 14: return EcosystemPage(token: widget.token);
      case 15: return AgentPage(token: widget.token);
      case 16: return NodesPage(token: widget.token);
      case 17: return AntifraudPage(token: widget.token);
      default: return AgentPage(token: widget.token);
    }
  }

  void _go(int index) {
    if (index < 0 || index >= _titles.length) return;
    setState(() => _tab = index);
  }

  /// Бейдж с числом непрочитанных событий на иконке вкладки.
  Widget _badged(Widget child) => AnimatedBuilder(
        animation: _alerts,
        builder: (_, __) => Badge(
          isLabelVisible: _alerts.unread > 0,
          label: Text('${_alerts.unread}'),
          backgroundColor: kHot,
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    _pageCache[_tab] ??= _createPage(_tab);
    final children = List<Widget>.generate(
      _pageCache.length,
      (i) => _pageCache[i] ?? const SizedBox.shrink(),
    );

    final content = Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kHot, kLilac]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.bolt, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ALPHA ADMIN', style: TextStyle(fontSize: 10, letterSpacing: 2, color: kHot, fontWeight: FontWeight.w900)),
            Text(_titles[_tab], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          ])),
          IconButton(tooltip: 'Поиск по системе', onPressed: _search, icon: const Icon(Icons.search)),
          IconButton(
            tooltip: _alerts.unread > 0 ? 'Непрочитанных событий: ${_alerts.unread}' : 'События',
            onPressed: () => _go(6),
            icon: _badged(const Icon(Icons.notifications_active_outlined)),
          ),
          IconButton(
            tooltip: 'Проверить обновление',
            onPressed: () => AppUpdater.check(context),
            icon: const Icon(Icons.system_update_alt),
          ),
          IconButton(tooltip: 'Выйти', onPressed: () => widget.onLogout(), icon: const Icon(Icons.logout)),
        ]),
      ),
      Expanded(child: IndexedStack(index: _tab, children: children)),
    ]);

    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(children: [
                NavigationRail(
                  backgroundColor: kSurface,
                  scrollable: true,
                  selectedIndex: _tab,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: _go,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Icon(Icons.bolt, color: kHot, size: 28),
                  ),
                  destinations: List.generate(_titles.length, (i) => NavigationRailDestination(
                    icon: i == 6 ? _badged(Icon(_icons[i])) : Icon(_icons[i]),
                    selectedIcon: i == 6
                        ? _badged(Icon(_icons[i], color: kNeon))
                        : Icon(_icons[i], color: kNeon),
                    label: Text(_titles[i]),
                  )),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: kElev),
                Expanded(child: content),
              ])
            : content,
      ),
      bottomNavigationBar: wide ? null : NavigationBar(
        height: 68,
        backgroundColor: kSurface,
        indicatorColor: kNeon.withValues(alpha: .15),
        selectedIndex: _tab > 3 ? 4 : _tab,
        onDestinationSelected: (v) async {
          if (v == 4) {
            final i = await showModalBottomSheet<int>(
              context: context,
              isScrollControlled: true,
              backgroundColor: kSurface,
              builder: (c) => SafeArea(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.8),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final section in _sections.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                          child: Text(section.key.toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 10, letterSpacing: 1.6, color: kFog, fontWeight: FontWeight.w900)),
                        ),
                        for (final index in section.value)
                          ListTile(
                            dense: true,
                            leading: index == 6
                                ? _badged(Icon(_icons[index], color: _tab == index ? kNeon : kFog))
                                : Icon(_icons[index], color: _tab == index ? kNeon : kFog),
                            title: Text(_titles[index]),
                            trailing: _tab == index ? const Icon(Icons.check, color: kNeon, size: 18) : null,
                            onTap: () => Navigator.pop(c, index),
                          ),
                      ],
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            );
            if (i != null && mounted) _go(i);
          } else {
            _go(v);
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Обзор'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Клиенты'),
          NavigationDestination(icon: Icon(Icons.key_outlined), selectedIcon: Icon(Icons.key), label: 'Подписки'),
          NavigationDestination(icon: Icon(Icons.payments_outlined), selectedIcon: Icon(Icons.payments), label: 'Оплата'),
          NavigationDestination(icon: Icon(Icons.more_horiz), selectedIcon: Icon(Icons.more_horiz), label: 'Ещё'),
        ],
      ),
    );
  }

  Future<void> _search() async {
    final c = TextEditingController();
    final q = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: kSurface,
        title: const Text('Поиск по системе'),
        content: TextField(
          controller: c,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: (value) => Navigator.pop(d, value.trim()),
          decoration: const InputDecoration(hintText: 'Email или ID пользователя, подписки, заказа'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Найти')),
        ],
      ),
    );
    c.dispose();
    if (q == null || q.isEmpty || !mounted) return;
    setState(() {
      _uq = q;
      _sq = q;
      _oq = q;
      _tab = 1;
    });
  }
}
