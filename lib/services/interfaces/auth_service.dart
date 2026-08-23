import '../../models/user_model.dart';

abstract class AuthService {
  Future<UserModel?> getCurrentUser();
  Future<UserModel> login(String email, String password);
  Future<UserModel> signup(
      String name, String email, String phone, String password);
  Future<void> logout();
  Future<void> sendPasswordReset(String email);
}
