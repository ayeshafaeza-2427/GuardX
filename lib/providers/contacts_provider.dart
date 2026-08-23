import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/emergency_contact.dart';
import '../repositories/user_repository.dart';
import 'auth_provider.dart';

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.read(authServiceProvider));
});

final contactsProvider =
    StateNotifierProvider<ContactsNotifier, AsyncValue<List<EmergencyContact>>>(
        (ref) {
  return ContactsNotifier(ref.read(userRepositoryProvider));
});

class ContactsNotifier
    extends StateNotifier<AsyncValue<List<EmergencyContact>>> {
  final UserRepository _repository;

  ContactsNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadContacts();
  }

  Future<void> loadContacts() async {
    try {
      final list = await _repository.getEmergencyContacts();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addContact(EmergencyContact contact) async {
    await _repository.addContact(contact);
    await loadContacts();
  }

  Future<void> updateContact(EmergencyContact contact) async {
    await _repository.updateContact(contact);
    await loadContacts();
  }

  Future<void> deleteContact(String contactId) async {
    await _repository.deleteContact(contactId);
    await loadContacts();
  }
}
