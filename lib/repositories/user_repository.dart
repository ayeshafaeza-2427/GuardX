import '../models/user_model.dart';
import '../models/emergency_contact.dart';
import '../services/interfaces/auth_service.dart';
import '../mock/mock_data.dart';

class UserRepository {
  final AuthService _authService;
  List<EmergencyContact> _contacts = List.from(MockData.contacts);

  UserRepository(this._authService);

  Future<UserModel?> getCurrentUser() => _authService.getCurrentUser();

  Future<List<EmergencyContact>> getEmergencyContacts() async {
    await Future.delayed(const Duration(milliseconds: 150));
    return List.from(_contacts);
  }

  Future<void> addContact(EmergencyContact contact) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _contacts.add(contact);
  }

  Future<void> updateContact(EmergencyContact contact) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final index = _contacts.indexWhere((c) => c.id == contact.id);
    if (index != -1) {
      _contacts[index] = contact;
    }
  }

  Future<void> deleteContact(String contactId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _contacts.removeWhere((c) => c.id == contactId);
  }
}
