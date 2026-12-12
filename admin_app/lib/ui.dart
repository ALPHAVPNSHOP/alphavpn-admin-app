part of 'main.dart';

class NeonCard extends StatelessWidget {
  const NeonCard({required this.child, this.pad = const EdgeInsets.all(16), this.onTap, this.accent, super.key});
  final Widget child;
  final EdgeInsets pad;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final a = accent ?? kNeon;
    final box = Container(
      padding: pad,
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: a.withValues(alpha: .22)),
        boxShadow: [
          BoxShadow(color: a.withValues(alpha: .08), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap, child: box),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {this.color = kNeon, super.key});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withValues(alpha: .4)),
        ),
        child: Text(text, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
      );
}

class EmptyBox extends StatelessWidget {
  const EmptyBox(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(children: [
          Icon(Icons.inbox_outlined, size: 40, color: kFog.withValues(alpha: .5)),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(color: kFog)),
        ]),
      );
}

class ErrBox extends StatelessWidget {
  const ErrBox(this.msg, {this.onRetry, super.key});
  final String msg;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => NeonCard(
        accent: kHot,
        child: Row(children: [
          const Icon(Icons.error_outline, color: kHot),
          const SizedBox(width: 10),
          Expanded(child: Text(msg, style: const TextStyle(color: Color(0xFFFFB0C0), fontSize: 13))),
          if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Повторить')),
        ]),
      );
}

String ruStatus(dynamic value) {
  final s = value?.toString() ?? '—';
  const labels = {
    'active': 'Активна', 'ACTIVE': 'Активна',
    'expired': 'Истекла', 'EXPIRED': 'Истекла',
    'blocked': 'Заблокирован', 'BLOCKED': 'Заблокирован',
    'pending': 'Ожидает', 'PENDING': 'Ожидает',
    'paid': 'Оплачен', 'PAID': 'Оплачен',
    'success': 'Успешно', 'SUCCESS': 'Успешно',
    'failed': 'Ошибка', 'FAILED': 'Ошибка',
    'cancelled': 'Отменён', 'CANCELLED': 'Отменён',
    'open': 'Открыто', 'answered': 'Отвечено', 'closed': 'Закрыто',
    'verified': 'Подтверждён', 'unverified': 'Не подтверждён',
  };
  return labels[s] ?? s;
}

String ruAction(String action) {
  const labels = {
    'verify': 'email подтверждён',
    'block': 'пользователь заблокирован',
    'unblock': 'пользователь разблокирован',
    'extend': 'подписка продлена',
    'reset-traffic': 'трафик сброшен',
    'revoke': 'доступ отозван',
  };
  return labels[action] ?? action;
}

void toast(BuildContext c, String m, {bool err = false}) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    content: Text(m),
    backgroundColor: err ? const Color(0xFF3A1020) : kElev,
  ));
}

Future<bool> ask(BuildContext c, String title, {String? body}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      backgroundColor: kSurface,
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Отмена')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('OK')),
      ],
    ),
  );
  return r == true;
}

List<Map<String, dynamic>> asMaps(dynamic data) {
  if (data is Map && data['items'] is List) {
    return (data['items'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
  if (data is List) return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  return [];
}

int asTotal(dynamic data, int fallback) {
  if (data is Map && data['total'] is num) return (data['total'] as num).toInt();
  return fallback;
}
