import '../config/api_config.dart';
import '../models/user.dart';
import 'api_service.dart';

class AuthService {
  final ApiService _api = ApiService();

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await _api.post(
      ApiConfig.register,
      body: {
        'name': name,
        'email': email,
        'password': password,
        if (phone != null) 'phone': phone,
      },
    );

    if (response.success && response.data != null) {
      final token = response.data['token'];
      await _api.setToken(token);

      return AuthResult(
        success: true,
        user: User.fromJson(response.data),
        token: token,
      );
    }

    return AuthResult(
      success: false,
      message: response.message ?? 'Registration failed',
    );
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _api.post(
      ApiConfig.login,
      body: {'email': email, 'password': password},
    );

    if (response.success && response.data != null) {
      final token = response.data['token'];
      await _api.setToken(token);

      return AuthResult(
        success: true,
        user: User.fromJson(response.data),
        token: token,
      );
    }

    return AuthResult(
      success: false,
      message: response.message ?? 'Login failed',
    );
  }

  Future<User?> getCurrentUser() async {
    final response = await _api.get(ApiConfig.getMe);

    if (response.success && response.data != null) {
      return User.fromJson(response.data);
    }

    return null;
  }

  Future<bool> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _api.put(
      ApiConfig.updatePassword,
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );

    if (response.success && response.data != null) {
      final token = response.data['token'];
      await _api.setToken(token);
    }

    return response.success;
  }

  Future<bool> forgotPassword(String email) async {
    final response = await _api.post(
      ApiConfig.forgotPassword,
      body: {'email': email},
    );

    return response.success;
  }

  Future<void> logout() async {
    await _api.clearToken();
  }

  bool get isAuthenticated => _api.isAuthenticated;
}

class AuthResult {
  final bool success;
  final User? user;
  final String? token;
  final String? message;

  AuthResult({required this.success, this.user, this.token, this.message});
}
