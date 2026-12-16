import 'package:flutter_test/flutter_test.dart';

import 'package:water/main.dart';

void main() {
  testWidgets('login page renders the role-based authentication form', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('User'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login as User'), findsOneWidget);
  });
}
