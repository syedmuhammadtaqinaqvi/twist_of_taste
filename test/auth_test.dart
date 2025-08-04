import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twist_of_taste/main.dart';

void main() {
  testWidgets('UI Navigation Test', (WidgetTester tester) async {
    // Start the app
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Verify login page is displayed
    expect(find.text('Welcome to Twist of Taste'), findsOneWidget);
    expect(find.text("Don't have an account? Sign up"), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2)); // Email and password fields

    // Navigate to signup by tapping the text button
    await tester.tap(find.text("Don't have an account? Sign up"));
    await tester.pumpAndSettle();

    // Verify signup page is displayed
    expect(find.text('Create Your Account'), findsOneWidget);
    expect(find.text('Already have an account? Login'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3)); // Name, Email and password fields

    // Navigate back to login
    await tester.tap(find.text('Already have an account? Login'));
    await tester.pumpAndSettle();

    // Verify we're back on login page
    expect(find.text('Welcome to Twist of Taste'), findsOneWidget);
    expect(find.text("Don't have an account? Sign up"), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2)); // Back to 2 fields
  });
}

