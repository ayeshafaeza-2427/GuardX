import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/emergency_contact.dart';
import '../services/interfaces/auth_service.dart';
import '../mock/mock_data.dart';

class UserRepository {
  final AuthService _authService;
  static const String _contactsKey = 'resq_user_emergency_contacts';
  static const String _profileKey = 'resq_user_profile_data';

  List<EmergencyContact>? _cachedContacts;
  UserModel? _cachedUser;

  UserRepository(this._authService);

  Future<UserModel?> getCurrentUser() async {
    if (_cachedUser != null) return _cachedUser;

    final prefs = await SharedPreferences.getInstance();
    final profileJson = prefs.getString(_profileKey);
    if (profileJson != null) {
      try {
        final decoded = jsonDecode(profileJson);
        if (decoded is Map<String, dynamic>) {
          _cachedUser = UserModel.fromJson(decoded);
          return _cachedUser;
        }
      } catch (_) {}
    }

    _cachedUser = await _authService.getCurrentUser() ?? MockData.defaultUser;
    return _cachedUser;
  }

  Future<UserModel> updateProfile(
      {required String name, required String phone}) async {
    final currentUser = await getCurrentUser() ?? MockData.defaultUser;
    final updated = currentUser.copyWith(name: name, phone: phone);
    _cachedUser = updated;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(updated.toJson()));
    return updated;
  }

  Future<List<EmergencyContact>> getEmergencyContacts() async {
    if (_cachedContacts != null) {
      return List.from(_cachedContacts!);
    }

    final prefs = await SharedPreferences.getInstance();
    final contactsList = prefs.getStringList(_contactsKey);

    if (contactsList != null && contactsList.isNotEmpty) {
      final List<EmergencyContact> loaded = [];
      for (final item in contactsList) {
        try {
          final decoded = jsonDecode(item);
          if (decoded is Map<String, dynamic>) {
            loaded.add(EmergencyContact.fromJson(decoded));
          }
        } catch (_) {}
      }
      _cachedContacts = loaded;
      return List.from(loaded);
    }

    // Default to mock contacts if none saved yet
    _cachedContacts = List.from(MockData.contacts);
    await _saveContactsToPrefs(_cachedContacts!);
    return List.from(_cachedContacts!);
  }

  Future<void> addContact(EmergencyContact contact) async {
    final contacts = await getEmergencyContacts();
    // If contact marked as primary, unmark existing primary
    if (contact.isPrimary) {
      for (int i = 0; i < contacts.length; i++) {
        if (contacts[i].isPrimary) {
          contacts[i] = contacts[i].copyWith(isPrimary: false, priority: 'P2');
        }
      }
    }
    contacts.add(contact);
    _cachedContacts = contacts;
    await _saveContactsToPrefs(contacts);
  }

  Future<void> updateContact(EmergencyContact contact) async {
    final contacts = await getEmergencyContacts();
    final index = contacts.indexWhere((c) => c.id == contact.id);
    if (index != -1) {
      if (contact.isPrimary) {
        for (int i = 0; i < contacts.length; i++) {
          if (i != index && contacts[i].isPrimary) {
            contacts[i] =
                contacts[i].copyWith(isPrimary: false, priority: 'P2');
          }
        }
      }
      contacts[index] = contact;
      _cachedContacts = contacts;
      await _saveContactsToPrefs(contacts);
    }
  }

  Future<void> deleteContact(String contactId) async {
    final contacts = await getEmergencyContacts();
    contacts.removeWhere((c) => c.id == contactId);
    _cachedContacts = contacts;
    await _saveContactsToPrefs(contacts);
  }

  Future<void> _saveContactsToPrefs(List<EmergencyContact> list) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = list.map((c) => jsonEncode(c.toJson())).toList();
    await prefs.setStringList(_contactsKey, encoded);
  }
}
