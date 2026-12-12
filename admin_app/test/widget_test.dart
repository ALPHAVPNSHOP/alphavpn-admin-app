import 'package:alphavpn_admin/main.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('login renders neon branding', (tester) async {
    await tester.pumpWidget(MaterialApp(home: LoginView(onLogin: (_, __) async {})));
    expect(find.text('ADMIN\nNEON'), findsOneWidget);
    expect(find.text('ENTER'), findsOneWidget);
  });

  testWidgets('empty login blocked', (tester) async {
    await tester.pumpWidget(MaterialApp(home: LoginView(onLogin: (_, __) async {
      fail('should not call');
    })));
    await tester.tap(find.text('ENTER'));
    await tester.pump();
    expect(find.text('Введите логин и пароль'), findsOneWidget);
  });

  test('ApiErr', () {
    const e = ApiErr('x', 403);
    expect(e.message, 'x');
    expect(e.code, 403);
  });
}
