import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'password_security.dart';

class UserStorageService {
  static const String _usersKey = 'registered_users';
  static const String _messagesKey = 'messages';
  static const String _reportsKey = 'reports';
  static const String _samplesKey = 'samples';
  static const String _currentUserKey = 'current_user';
  static const String _demoErasureKey = 'water_demo_data_erased';

  static const _uuid = Uuid();

  // Save a new user
  static Future<bool> saveUser({
    required String name,
    required String email,
    required String password,
    required String role,
    int? age,
    String? address,
    String? phone,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get existing users
      List<Map<String, dynamic>> users = await getUsers();

      // Check if user already exists. Email identity is case-insensitive —
      // validateLogin lowercases both sides, so without this normalization
      // "Alice@x.com" and "alice@x.com" could both register and the second
      // account would be permanently shadowed by the first at login.
      final normalizedEmail = email.trim().toLowerCase();
      bool userExists = users.any(
        (user) => (user['email'] ?? '').toString().toLowerCase() == normalizedEmail,
      );
      if (userExists) {
        return false; // User already exists
      }

      // Add new user. Only a salted one-way verifier is stored locally.
      final verifier = await PasswordSecurity.createVerifier(password);
      final userData = <String, dynamic>{
        'name': name,
        'email': normalizedEmail,
        'role': role,
        'createdAt': DateTime.now().toIso8601String(),
        ...verifier,
      };

      // Add role-specific fields
      if (role == 'user' && age != null) userData['age'] = age.toString();
      if (role == 'user' && address != null) userData['address'] = address;
      if (role == 'user' && phone != null) userData['phone'] = phone;

      users.add(userData);

      // Save updated users list
      String usersJson = jsonEncode(users);
      await prefs.setString(_usersKey, usersJson);

      return true;
    } catch (e) {
      print('Error saving user: $e');
      return false;
    }
  }

  // Get all users
  static Future<List<Map<String, dynamic>>> getUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? usersJson = prefs.getString(_usersKey);

      if (usersJson == null) {
        return [];
      }

      List<dynamic> usersList = jsonDecode(usersJson);
      return usersList.cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error getting users: $e');
      return [];
    }
  }

  // Validate user login without exposing authentication material to app state.
  static Future<Map<String, dynamic>?> validateLogin({
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final users = await getUsers();

      for (var index = 0; index < users.length; index += 1) {
        final user = users[index];
        if ((user['email'] ?? '').toString().toLowerCase() != normalizedEmail ||
            (user['role'] ?? '').toString() != role) {
          continue;
        }

        var valid = false;
        final storedHash = (user['passwordHash'] ?? '').toString();
        if (storedHash.isNotEmpty) {
          valid = await PasswordSecurity.verifyPassword(
            password: password,
            saltBase64: (user['passwordSalt'] ?? '').toString(),
            expectedHashBase64: storedHash,
            iterationCount: user['passwordIterations'] is int
                ? user['passwordIterations'] as int
                : int.tryParse((user['passwordIterations'] ?? '').toString()) ??
                      PasswordSecurity.iterations,
          );
        } else if ((user['password'] ?? '').toString() == password) {
          valid = true;
          final verifier = await PasswordSecurity.createVerifier(password);
          users[index] = <String, dynamic>{...user, ...verifier}
            ..remove('password');
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_usersKey, jsonEncode(users));
        }

        if (valid) {
          return _publicUser(users[index]);
        }
      }
      return null;
    } catch (e) {
      print('Error validating login: $e');
      return null;
    }
  }

  static String _normalizedEmail(Object? email) =>
      (email ?? '').toString().trim().toLowerCase();

  static Map<String, dynamic> _publicUser(Map<String, dynamic> user) {
    return Map<String, dynamic>.from(user)
      ..remove('password')
      ..remove('passwordAlgorithm')
      ..remove('passwordIterations')
      ..remove('passwordSalt')
      ..remove('passwordHash');
  }

  static Future<void> migrateLegacyPasswords() async {
    try {
      final users = await getUsers();
      var changed = false;
      for (var index = 0; index < users.length; index += 1) {
        final legacy = (users[index]['password'] ?? '').toString();
        if (legacy.isEmpty) continue;
        final verifier = await PasswordSecurity.createVerifier(legacy);
        users[index] = <String, dynamic>{...users[index], ...verifier}
          ..remove('password');
        changed = true;
      }
      final prefs = await SharedPreferences.getInstance();
      if (changed) {
        await prefs.setString(_usersKey, jsonEncode(users));
      }

      // Legacy builds persisted a current-user profile even though no product
      // flow restores it. That write-only identity residue is removed rather
      // than sanitized and kept.
      await prefs.remove(_currentUserKey);
    } catch (e) {
      print('Error migrating legacy passwords: $e');
    }
  }

  // Check if user exists by email
  static Future<bool> userExists(String email) async {
    try {
      List<Map<String, dynamic>> users = await getUsers();
      return users.any((user) => user['email'] == email);
    } catch (e) {
      print('Error checking user existence: $e');
      return false;
    }
  }

  // Get user by email
  static Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    try {
      List<Map<String, dynamic>> users = await getUsers();
      return users.cast<Map<String, dynamic>?>().firstWhere(
        (user) => user != null && user['email'] == email,
        orElse: () => null,
      );
    } catch (e) {
      print('Error getting user by email: $e');
      return null;
    }
  }

  // Seed a small, explicit demo dataset for screenshot and review builds.
  static Future<void> seedDemoData() async {
    await migrateLegacyPasswords();
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_demoErasureKey) == true) return;
    await saveUser(
      name: 'Demo Reporter',
      email: 'demo@water.local',
      password: 'demo123',
      role: 'user',
      age: 28,
      address: 'Coimbatore',
      phone: '9840012345',
    );
    await saveUser(
      name: 'Demo Health Officer',
      email: 'admin@water.local',
      password: 'demo123',
      role: 'admin',
    );

    final messages = await getMessages();
    if (messages.isEmpty) {
      await saveMessage(
        fromEmail: 'demo@water.local',
        fromName: 'Demo Reporter',
        role: 'user',
        message:
            'Water appears cloudy after heavy rain near the school well. Children use this source before class.',
        phone: '9840012345',
        location: '11.016800, 76.955800',
        sourceType: 'School well',
        urgency: 'high',
      );
      await saveMessage(
        fromEmail: 'demo@water.local',
        fromName: 'Demo Reporter',
        role: 'user',
        message:
            'Chlorine smell reported at the community tap this morning; residents are asking whether it is safe to drink.',
        phone: '9840012345',
        location: '11.018200, 76.958100',
        sourceType: 'Community tap',
        urgency: 'medium',
        status: 'investigating',
      );
      await saveMessage(
        fromEmail: 'demo@water.local',
        fromName: 'Demo Reporter',
        role: 'user',
        message:
            'River water near the footbridge looks clear today with no visible foam or odour.',
        phone: '9840012345',
        location: '11.020100, 76.960400',
        sourceType: 'River edge',
        urgency: 'low',
        status: 'resolved',
      );
    }
  }

  // Clear all users (for testing purposes)
  static Future<bool> clearAllUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_usersKey);
      return true;
    } catch (e) {
      print('Error clearing users: $e');
      return false;
    }
  }

  // Get users count
  static Future<int> getUsersCount() async {
    try {
      List<Map<String, dynamic>> users = await getUsers();
      return users.length;
    } catch (e) {
      print('Error getting users count: $e');
      return 0;
    }
  }

  // Get users by role
  static Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    try {
      List<Map<String, dynamic>> users = await getUsers();
      return users.where((user) => user['role'] == role).toList();
    } catch (e) {
      print('Error getting users by role: $e');
      return [];
    }
  }

  // ---- Messages API ----
  // Save a new message (e.g., from user Home page submission)
  static Future<bool> saveMessage({
    required String fromEmail,
    required String fromName,
    required String role,
    required String message, // data field
    String? phone,
    String? location, // "lat, lng"
    String? sourceType,
    String? urgency,
    String? status,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<Map<String, dynamic>> messages = await getMessages();

      messages.add({
        'id': _uuid.v4(),
        'fromEmail': fromEmail,
        'fromName': fromName,
        'role': role,
        'message': message,
        'phone': phone,
        'location': location,
        'sourceType': sourceType ?? 'Water source',
        'urgency': urgency ?? 'medium',
        'status': status ?? 'new',
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });

      await prefs.setString(_messagesKey, jsonEncode(messages));
      return true;
    } catch (e) {
      print('Error saving message: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_messagesKey);
      if (jsonStr == null) return [];
      final list = (jsonDecode(jsonStr) as List<dynamic>)
          .cast<Map<String, dynamic>>();
      var migrated = false;
      for (final message in list) {
        if ((message['id'] ?? '').toString().isEmpty) {
          message['id'] = _uuid.v4();
          migrated = true;
        }
        if ((message['status'] ?? '').toString().isEmpty) {
          message['status'] = 'new';
          migrated = true;
        }
        if ((message['urgency'] ?? '').toString().isEmpty) {
          message['urgency'] = 'medium';
          migrated = true;
        }
        if ((message['sourceType'] ?? '').toString().isEmpty) {
          message['sourceType'] = 'Water source';
          migrated = true;
        }
      }
      if (migrated) {
        await prefs.setString(_messagesKey, jsonEncode(list));
      }
      return list;
    } catch (e) {
      print('Error getting messages: $e');
      return [];
    }
  }

  static Future<bool> updateMessageStatus(String id, String status) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final messages = await getMessages();
      var found = false;
      for (final message in messages) {
        if (message['id'] == id) {
          message['status'] = status;
          message['updatedAt'] = DateTime.now().toIso8601String();
          found = true;
          break;
        }
      }
      if (!found) return false;
      await prefs.setString(_messagesKey, jsonEncode(messages));
      return true;
    } catch (e) {
      print('Error updating message status: $e');
      return false;
    }
  }

  static Future<int> getMessagesCount() async {
    try {
      final msgs = await getMessages();
      return msgs.length;
    } catch (e) {
      print('Error getting messages count: $e');
      return 0;
    }
  }

  static Future<bool> clearAllMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_messagesKey);
      return true;
    } catch (e) {
      print('Error clearing messages: $e');
      return false;
    }
  }

  // ---- Current User Management ----
  static Future<bool> setCurrentUser(Map<String, dynamic> user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_currentUserKey, jsonEncode(_publicUser(user)));
      return true;
    } catch (e) {
      print('Error setting current user: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_currentUserKey);
      if (userJson == null) return null;
      return Map<String, dynamic>.from(jsonDecode(userJson));
    } catch (e) {
      print('Error getting current user: $e');
      return null;
    }
  }

  static Future<bool> clearCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_currentUserKey);
      return true;
    } catch (e) {
      print('Error clearing current user: $e');
      return false;
    }
  }

  // ---- Reports Management ----
  static Future<bool> saveReport({
    required String reporterEmail,
    required String reportText,
    required String location,
    required String phone,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final reports = await getReports();

      reports.add({
        'id': _uuid.v4(),
        'reporterEmail': reporterEmail,
        'reportText': reportText,
        'location': location,
        'dateReported': DateTime.now().toIso8601String().split('T')[0],
        'phone': phone,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'new',
      });

      await prefs.setString(_reportsKey, jsonEncode(reports));
      return true;
    } catch (e) {
      print('Error saving report: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getReports() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_reportsKey);
      if (jsonStr == null) return [];
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error getting reports: $e');
      return [];
    }
  }

  static Future<int> getReportsCount() async {
    try {
      final reports = await getReports();
      return reports.length;
    } catch (e) {
      print('Error getting reports count: $e');
      return 0;
    }
  }

  // ---- Samples Management ----
  static Future<bool> saveSample({
    required String collectedBy,
    required String location,
    required String date,
    required String waterbodyName,
    required double ph,
    required double ppm,
    required double temperature,
    required String turbidity,
    required double bod,
    required double cod,
    String? notes,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final samples = await getSamples();

      samples.add({
        'id': _uuid.v4(),
        'collectedBy': collectedBy,
        'location': location,
        'date': date,
        'waterbodyName': waterbodyName,
        'ph': ph,
        'ppm': ppm,
        'temperature': temperature,
        'turbidity': turbidity,
        'bod': bod,
        'cod': cod,
        'notes': notes ?? '',
        'createdAt': DateTime.now().toIso8601String(),
      });

      await prefs.setString(_samplesKey, jsonEncode(samples));
      return true;
    } catch (e) {
      print('Error saving sample: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getSamples() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_samplesKey);
      if (jsonStr == null) return [];
      final list = jsonDecode(jsonStr) as List<dynamic>;
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error getting samples: $e');
      return [];
    }
  }

  // ---- Enhanced Messages ----
  static Future<bool> sendMessage({
    required String toEmail,
    required String fromEmail,
    required String text,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final messages = await getMessages();

      messages.add({
        'id': _uuid.v4(),
        'toEmail': toEmail,
        'fromEmail': fromEmail,
        'text': text,
        'createdAt': DateTime.now().toIso8601String(),
      });

      await prefs.setString(_messagesKey, jsonEncode(messages));
      return true;
    } catch (e) {
      print('Error sending message: $e');
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> getMessagesForUser(
    String email,
  ) async {
    try {
      final messages = await getMessages();
      return messages.where((msg) => msg['toEmail'] == email).toList();
    } catch (e) {
      print('Error getting messages for user: $e');
      return [];
    }
  }

  static Future<void> markDemoDataErased() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_demoErasureKey, true);
  }

  static Future<void> restoreDemoData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_demoErasureKey);
    await seedDemoData();
  }

  // Remove one identity's device-local account and evidence without touching
  // unrelated users or unrelated SharedPreferences keys.
  static Future<bool> eraseUserData(String email) async {
    try {
      final normalized = _normalizedEmail(email);
      if (normalized.isEmpty) return false;
      final prefs = await SharedPreferences.getInstance();

      bool matches(Object? value) => _normalizedEmail(value) == normalized;

      final users = await getUsers();
      users.removeWhere((user) => matches(user['email']));
      await prefs.setString(_usersKey, jsonEncode(users));

      final messages = await getMessages();
      messages.removeWhere(
        (message) => matches(message['fromEmail']) || matches(message['toEmail']),
      );
      await prefs.setString(_messagesKey, jsonEncode(messages));

      final reports = await getReports();
      reports.removeWhere((report) => matches(report['reporterEmail']));
      await prefs.setString(_reportsKey, jsonEncode(reports));

      final samples = await getSamples();
      samples.removeWhere((sample) => matches(sample['collectedBy']));
      await prefs.setString(_samplesKey, jsonEncode(samples));

      final current = await getCurrentUser();
      if (current != null && matches(current['email'])) {
        await prefs.remove(_currentUserKey);
      }
      return true;
    } catch (e) {
      print('Error erasing user data: $e');
      return false;
    }
  }

  // ---- Clear All Data ----
  static Future<bool> clearAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      return true;
    } catch (e) {
      print('Error clearing all data: $e');
      return false;
    }
  }
}
