import 'package:alphavpn_admin/main.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('admin sign-in screen renders', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(onLogin: (email, password) async {}),
      ),
    );
    expect(find.text('Панель администратора'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
  });
}
