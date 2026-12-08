import 'package:alphavpn_admin/main.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('admin sign-in screen renders', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(onLogin: (username, password) async {}),
      ),
    );
    expect(find.text('Панель администратора'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
  });

  testWidgets('empty credentials are rejected locally', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(onLogin: (username, password) async {
          fail('Login API must not be called with empty credentials');
        }),
      ),
    );
    await tester.tap(find.text('Войти'));
    await tester.pump();
    expect(find.text('Введите логин и пароль'), findsOneWidget);
  });
}
