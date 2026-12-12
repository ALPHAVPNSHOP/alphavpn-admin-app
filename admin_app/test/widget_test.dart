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
    expect(find.text('ALPHA VPN'), findsOneWidget);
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

  testWidgets('password visibility toggle works', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(onLogin: (username, password) async {}),
      ),
    );
    expect(find.byIcon(Icons.visibility), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
  });

  testWidgets('shared empty state renders title and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyStateView(
            icon: Icons.inbox_outlined,
            title: 'Пусто',
            subtitle: 'Нет данных',
            actionLabel: 'Обновить',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('Пусто'), findsOneWidget);
    expect(find.text('Нет данных'), findsOneWidget);
    await tester.tap(find.text('Обновить'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('error banner shows message and retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorBanner(
            message: 'Сбой сети',
            onRetry: () => retried = true,
          ),
        ),
      ),
    );
    expect(find.text('Сбой сети'), findsOneWidget);
    await tester.tap(find.text('Повторить'));
    await tester.pump();
    expect(retried, isTrue);
  });

  testWidgets('glass card and section header render', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SectionHeader(title: 'Раздел', subtitle: 'Описание'),
              GlassCard(child: Text('Карточка')),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Раздел'), findsOneWidget);
    expect(find.text('Описание'), findsOneWidget);
    expect(find.text('Карточка'), findsOneWidget);
  });

  test('AdminApiException carries status and message', () {
    const error = AdminApiException('Нет доступа', statusCode: 403);
    expect(error.message, 'Нет доступа');
    expect(error.statusCode, 403);
    expect(error.toString(), 'Нет доступа');
  });

  test('AdminSection holds navigation metadata', () {
    const section = AdminSection('Пользователи', Icons.people_alt_outlined, 'users');
    expect(section.title, 'Пользователи');
    expect(section.keyName, 'users');
  });
}
