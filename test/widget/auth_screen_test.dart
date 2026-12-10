import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incident_report/screens/auth/auth_screen.dart';

Future<void> _pump(WidgetTester tester) {
  return tester.pumpWidget(const MaterialApp(home: AuthScreen()));
}

void main() {
  testWidgets('login screen shows the main elements', (tester) async {
    await _pump(tester);

    expect(find.text('CampusCare'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('New student? Create an account'), findsOneWidget);
  });

  testWidgets('submitting an empty login form shows validation errors',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Log in'));
    await tester.pump();

    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('switching to registration shows name and confirm fields',
      (tester) async {
    await _pump(tester);

    await tester.tap(find.text('New student? Create an account'));
    await tester.pump();

    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('registration rejects mismatched passwords', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('New student? Create an account'));
    await tester.pump();

    await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Ornella Sifa');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'o.sifa@alu.edu');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'campus2026');
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'campus2025');

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
  });
}
