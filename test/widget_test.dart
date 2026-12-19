import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:water/main.dart';
import 'package:water/services/user_storage_service.dart';

void main() {
  testWidgets('login page renders the role-based authentication form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    // Copy expectations must track the current design — the stale copy here
    // ('Field evidence before the network.', 'Enter field reporting') survived
    // a redesign and left the suite red on main.
    expect(find.text('Clear water reports, even offline.'), findsOneWidget);
    expect(find.text('Field reporter'), findsWidgets);
    expect(find.text('Health officer'), findsWidgets);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  test(
    'offline reports carry workflow metadata and status updates persist',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});

      final saved = await UserStorageService.saveMessage(
        fromEmail: 'demo@water.local',
        fromName: 'Demo Reporter',
        role: 'user',
        message: 'Cloudy water at the school well',
        phone: '9840012345',
        location: '11.0168, 76.9558',
        sourceType: 'School well',
        urgency: 'high',
      );

      expect(saved, isTrue);
      final messages = await UserStorageService.getMessages();
      expect(messages, hasLength(1));
      expect(messages.single['id'].toString(), isNotEmpty);
      expect(messages.single['status'], 'new');
      expect(messages.single['sourceType'], 'School well');
      expect(messages.single['urgency'], 'high');

      final updated = await UserStorageService.updateMessageStatus(
        messages.single['id'],
        'investigating',
      );
      expect(updated, isTrue);
      final after = await UserStorageService.getMessages();
      expect(after.single['status'], 'investigating');
      expect(after.single['updatedAt'].toString(), isNotEmpty);
    },
  );
}
