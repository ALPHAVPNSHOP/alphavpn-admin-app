import 'package:alphavpn_admin/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('admin sign-in screen renders', (tester) async {
    await tester.pumpWidget(
      AlphaAdminApp(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Панель администратора'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
  });
}
