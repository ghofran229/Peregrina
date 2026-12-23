import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peregrina_final/screens/welcome_screen.dart';

void main() {
  testWidgets('Peregrina welcome screen displays its main elements', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);

    expect(find.text('Wherever you wander.'), findsOneWidget);

    expect(find.widgetWithText(ElevatedButton, 'Get Started'), findsOneWidget);

    expect(
      find.widgetWithText(TextButton, 'Already have an account? Login'),
      findsOneWidget,
    );
  });
}
