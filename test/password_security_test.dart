import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:water/services/user_storage_service.dart';
import 'dart:convert';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saveUser never stores plaintext passwords', () async {
    final saved = await UserStorageService.saveUser(
      name: 'Hash Probe',
      email: 'hashprobe@test.local',
      password: 'secret123',
      role: 'user',
    );
    expect(saved, isTrue);
    final prefs = await SharedPreferences.getInstance();
    final users = jsonDecode(prefs.getString('registered_users')!) as List;
    final record = users.firstWhere((u) => u['email'] == 'hashprobe@test.local');
    expect(record.containsKey('password'), isFalse, reason: 'plaintext field must not exist');
    expect(record['passwordHash'], isA<String>());
    expect(record['passwordSalt'], isA<String>());
    expect(record['passwordHash'], isNot('secret123'));
  });

  test('correct password validates, wrong password rejected, verifier never leaks', () async {
    await UserStorageService.saveUser(
      name: 'Login Probe',
      email: 'loginprobe@test.local',
      password: 'correct horse',
      role: 'user',
    );
    final ok = await UserStorageService.validateLogin(
      email: 'loginprobe@test.local',
      password: 'correct horse',
      role: 'user',
    );
    expect(ok, isNotNull);
    expect(ok!.containsKey('passwordHash'), isFalse, reason: 'public user must not carry the verifier');
    expect(ok.containsKey('passwordSalt'), isFalse);
    final bad = await UserStorageService.validateLogin(
      email: 'loginprobe@test.local',
      password: 'wrong horse',
      role: 'user',
    );
    expect(bad, isNull);
  });

  test('legacy plaintext records migrate transparently on successful login', () async {
    SharedPreferences.setMockInitialValues({
      'registered_users': jsonEncode([
        {
          'name': 'Legacy',
          'email': 'legacy@test.local',
          'password': 'legacypass',
          'role': 'user',
          'createdAt': '2024-01-01T00:00:00.000Z',
        }
      ]),
    });
    final user = await UserStorageService.validateLogin(
      email: 'legacy@test.local',
      password: 'legacypass',
      role: 'user',
    );
    expect(user, isNotNull, reason: 'legacy plaintext records must still authenticate');
    final prefs = await SharedPreferences.getInstance();
    final users = jsonDecode(prefs.getString('registered_users')!) as List;
    final record = users.firstWhere((u) => u['email'] == 'legacy@test.local');
    expect(record.containsKey('password'), isFalse, reason: 'migration must remove plaintext');
    expect(record['passwordHash'], isA<String>());
    final wrong = await UserStorageService.validateLogin(
      email: 'legacy@test.local',
      password: 'wrong',
      role: 'user',
    );
    expect(wrong, isNull);
  });

  test('case-variant duplicate registration is refused', () async {
    final first = await UserStorageService.saveUser(
      name: 'Alice',
      email: 'alice@test.local',
      password: 'pass1',
      role: 'user',
    );
    expect(first, isTrue);
    final duplicate = await UserStorageService.saveUser(
      name: 'Alice Two',
      email: 'ALICE@test.local',
      password: 'pass2',
      role: 'user',
    );
    expect(duplicate, isFalse, reason: 'case-variant duplicate must be refused — it would be shadowed at login');
  });
}
