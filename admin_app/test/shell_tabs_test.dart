// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:alphavpn_admin/main.dart';

Future<void> _noop() async {}

void main() {
  testWidgets('every screen opens without throwing', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: CommandShell(token: 'test', onLogout: _noop)),
    );
    await tester.pump(const Duration(milliseconds: 400));

    for (final title in ['Узлы', 'Антифрод', 'Агент', 'Тарифы', 'Экосистема', 'Безопасность']) {
      await tester.tap(find.text('Ещё'));
      await tester.pump(const Duration(milliseconds: 400));
      final sheet = find
          .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
          .first;
      await tester.dragUntilVisible(find.text(title), sheet, const Offset(0, -80));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text(title).last);
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull, reason: 'экран «$title» упал при открытии');
      expect(find.text(title), findsWidgets, reason: 'экран «$title» не открылся');
    }
  });
}
