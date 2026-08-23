import '../interfaces/auth_service.dart';
import '../../models/user_model.dart';

/// Firebase Authentication Service Production Placeholder
class FirebaseAuthService implements AuthService {
  @override
  Future<UserModel?> getCurrentUser() async {
    // Production Firebase Auth implementation placeholder
    return null;
  }

  @override
  Future<UserModel> login(String email, String password) async {
    throw UnimplementedError(
        'Configure FIREBASE_PROJECT_ID in .env to use production Firebase Auth.');
  }

  @override
  Future<UserModel> signup(
      String name, String email, String phone, String password) async {
    throw UnimplementedError(
        'Configure FIREBASE_PROJECT_ID in .env to use production Firebase Auth.');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<void> sendPasswordReset(String email) async {}
}
