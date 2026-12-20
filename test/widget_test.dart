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
    'scoped erasure removes only the target identity\'s device-local evidence',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({
        'registered_users': jsonEncode([
          {
            'name': 'Target Reporter',
            'email': 'target@example.org',
            'role': 'user',
            'phone': '9000000001',
          },
          {
            'name': 'Other Reporter',
            'email': 'other@example.org',
            'role': 'user',
            'phone': '9000000002',
          },
        ]),
        'messages': jsonEncode([
          {
            'id': 'target-report',
            'fromEmail': 'target@example.org',
            'message': 'target report',
            'phone': '9000000001',
          },
          {
            'id': 'target-direct',
            'toEmail': 'target@example.org',
            'fromEmail': 'other@example.org',
            'text': 'direct reply',
          },
          {
            'id': 'other-report',
            'fromEmail': 'other@example.org',
            'message': 'other report',
            'phone': '9000000002',
          },
        ]),
        'reports': jsonEncode([
          {
            'id': 'target-legacy-report',
            'reporterEmail': 'target@example.org',
            'reportText': 'legacy target',
          },
          {
            'id': 'other-legacy-report',
            'reporterEmail': 'other@example.org',
            'reportText': 'legacy other',
          },
        ]),
        'samples': jsonEncode([
          {
            'id': 'target-sample',
            'collectedBy': 'target@example.org',
            'waterbodyName': 'target waterbody',
          },
          {
            'id': 'other-sample',
            'collectedBy': 'other@example.org',
            'waterbodyName': 'other waterbody',
          },
        ]),
        'current_user': jsonEncode({
          'name': 'Target Reporter',
          'email': 'target@example.org',
          'role': 'user',
        }),
        'unrelated-preference': 'keep-me',
      });

      final erased = await UserStorageService.eraseUserData(
        ' TARGET@example.org ',
      );
      expect(erased, isTrue);

      final users = await UserStorageService.getUsers();
      expect(users, hasLength(1));
      expect(users.single['email'], 'other@example.org');

      final messages = await UserStorageService.getMessages();
      expect(messages, hasLength(1));
      expect(messages.single['id'], 'other-report');

      final reports = await UserStorageService.getReports();
      expect(reports, hasLength(1));
      expect(reports.single['id'], 'other-legacy-report');

      final samples = await UserStorageService.getSamples();
      expect(samples, hasLength(1));
      expect(samples.single['id'], 'other-sample');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('current_user'), isNull);
      expect(prefs.getString('unrelated-preference'), 'keep-me');
      for (final key in [
        'registered_users',
        'messages',
        'reports',
        'samples',
      ]) {
        expect(prefs.getString(key)!.contains('target@example.org'), isFalse);
        expect(prefs.getString(key)!.contains('9000000001'), isFalse);
      }
    },
  );

  test(
    'demo erasure pauses automatic seeding until explicit restore',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});

      await UserStorageService.seedDemoData();
      expect(await UserStorageService.getUsers(), hasLength(2));
      expect(await UserStorageService.getMessages(), hasLength(3));

      final erased = await UserStorageService.eraseUserData('demo@water.local');
      expect(erased, isTrue);
      await UserStorageService.markDemoDataErased();
      expect(await UserStorageService.getUsers(), hasLength(1));
      expect(await UserStorageService.getMessages(), isEmpty);

      await UserStorageService.seedDemoData();
      expect(await UserStorageService.getUsers(), hasLength(1));
      expect(await UserStorageService.getMessages(), isEmpty);

      await UserStorageService.restoreDemoData();
      final users = await UserStorageService.getUsers();
      expect(users, hasLength(2));
      expect(
        users.map((user) => user['email']),
        containsAll(['demo@water.local', 'admin@water.local']),
      );
      expect(await UserStorageService.getMessages(), hasLength(3));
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
      expect(prefs.getString('current_user'), isNull);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
