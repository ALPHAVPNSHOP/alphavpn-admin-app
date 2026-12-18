// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:alphavpn_admin/main.dart';

void main() {
  test('alertsAgo переводит время события в человеческий вид', () {
    final now = DateTime.now().toUtc();
    expect(alertsAgo(now.toIso8601String()), 'только что');
    expect(alertsAgo(now.subtract(const Duration(minutes: 5)).toIso8601String()), '5 мин назад');
    expect(alertsAgo(now.subtract(const Duration(hours: 3)).toIso8601String()), '3 ч назад');
    expect(alertsAgo(now.subtract(const Duration(days: 2)).toIso8601String()), '2 дн назад');
    expect(alertsAgo(''), '');
    expect(alertsAgo('не дата'), 'не дата');
  });

  testWidgets('экран событий строится без сети', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: AlertsPage(token: 'test')),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('вкладка уведомлений открывается в оболочке', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: CommandShell(token: 'test', onLogout: () async {}),
    ));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.byTooltip('События'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
