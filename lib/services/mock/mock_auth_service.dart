import '../interfaces/auth_service.dart';
import '../../models/user_model.dart';
import '../../mock/mock_data.dart';

class MockAuthService implements AuthService {
  UserModel? _currentUser = MockData.defaultUser;

  @override
  Future<UserModel?> getCurrentUser() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _currentUser;
  }

  @override
  Future<UserModel> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _currentUser = UserModel(
      id: 'user_101',
      name: email.split('@')[0].toUpperCase(),
      email: email,
      phone: '+91 98765 43210',
      safetyScore: 84,
      isGuardian: true,
    );
    return _currentUser!;
  }

  @override
  Future<UserModel> signup(
      String name, String email, String phone, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _currentUser = UserModel(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      phone: phone,
      safetyScore: 90,
      isGuardian: false,
    );
    return _currentUser!;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _currentUser = null;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await Future.delayed(const Duration(milliseconds: 400));
  }
}
