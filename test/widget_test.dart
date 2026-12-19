import 'dart:convert';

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
    expect(find.text('Continue as field reporter'), findsOneWidget);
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

  test(
    'new registrations store salted one-way verifiers and sanitize login state',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});

      final saved = await UserStorageService.saveUser(
        name: 'Field Reporter',
        email: 'field@example.org',
        password: 'FieldDemo7',
        role: 'user',
        age: 34,
        address: 'Coimbatore',
        phone: '9840012345',
      );
      expect(saved, isTrue);

      final users = await UserStorageService.getUsers();
      expect(users, hasLength(1));
      final stored = users.single;
      expect(stored.containsKey('password'), isFalse);
      expect(stored['passwordAlgorithm'], 'pbkdf2-hmac-sha256');
      expect(stored['passwordIterations'], 600000);
      expect(stored['passwordSalt'].toString(), isNotEmpty);
      expect(stored['passwordHash'].toString(), isNotEmpty);
      expect(stored['passwordHash'].toString(), isNot('FieldDemo7'));

      final prefs = await SharedPreferences.getInstance();
      final rawUsers = prefs.getString('registered_users') ?? '';
      expect(rawUsers.contains('FieldDemo7'), isFalse);

      final login = await UserStorageService.validateLogin(
        email: 'field@example.org',
        password: 'FieldDemo7',
        role: 'user',
      );
      expect(login, isNotNull);
      expect(login!.containsKey('password'), isFalse);
      expect(login.containsKey('passwordHash'), isFalse);
      expect(login.containsKey('passwordSalt'), isFalse);

      final wrong = await UserStorageService.validateLogin(
        email: 'field@example.org',
        password: 'WrongDemo7',
        role: 'user',
      );
      expect(wrong, isNull);

      await UserStorageService.setCurrentUser({
        ...stored,
        'password': 'FieldDemo7',
      });
      final current = await UserStorageService.getCurrentUser();
      expect(current, isNotNull);
      expect(current!.containsKey('password'), isFalse);
      expect(current.containsKey('passwordHash'), isFalse);
      expect(current.containsKey('passwordSalt'), isFalse);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'legacy plaintext credentials migrate after one successful login',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({
        'registered_users': jsonEncode([
          {
            'name': 'Legacy Reporter',
            'email': 'legacy@example.org',
            'password': 'LegacyDemo7',
            'role': 'user',
            'createdAt': '2026-01-01T00:00:00.000',
          },
        ]),
        'current_user': jsonEncode({
          'name': 'Legacy Reporter',
          'email': 'legacy@example.org',
          'password': 'LegacyDemo7',
          'role': 'user',
        }),
      });

      final login = await UserStorageService.validateLogin(
        email: 'legacy@example.org',
        password: 'LegacyDemo7',
        role: 'user',
      );
      expect(login, isNotNull);
      expect(login!.containsKey('password'), isFalse);

      final users = await UserStorageService.getUsers();
      expect(users.single.containsKey('password'), isFalse);
      expect(users.single['passwordHash'].toString(), isNotEmpty);

      final prefs = await SharedPreferences.getInstance();
      final rawUsers = prefs.getString('registered_users') ?? '';
      expect(rawUsers.contains('LegacyDemo7'), isFalse);

      await UserStorageService.migrateLegacyPasswords();
      final rawCurrent = prefs.getString('current_user') ?? '';
      expect(rawCurrent.contains('LegacyDemo7'), isFalse);
      expect(rawCurrent.contains('password'), isFalse);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
