import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus_link_app/screens/login_screen.dart';

void main() {
  group('LoginScreen tests', () {
    testWidgets('Giriş ekranı doğru şekilde açılır', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('Boş form gönderildiğinde doğrulama mesajları gösterilir', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      final loginButton = find.byType(FilledButton);
      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      final emailField = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );

      final passwordField = tester.widget<TextFormField>(
        find.byType(TextFormField).last,
      );

      expect(emailField.validator, isNotNull);
      expect(passwordField.validator, isNotNull);

      expect(emailField.validator!(''), isNotNull);

      expect(passwordField.validator!(''), isNotNull);
    });
  });
}
