import '../core/api_client.dart';
import '../models/models.dart';

class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  Future<String> login(String username, String password) => _api.call(
        (d) => d.post('/auth/login', data: {'username': username, 'password': password}),
        (data) => data['access_token'] as String,
      );

  Future<User> register({
    required String email,
    required String username,
    required String password,
    String? fullName,
  }) =>
      _api.call(
        (d) => d.post('/auth/register', data: {
          'email': email,
          'username': username,
          'password': password,
          if (fullName != null && fullName.isNotEmpty) 'full_name': fullName,
        }),
        (data) => User.fromJson(data as Map<String, dynamic>),
      );

  Future<User> me() => _api.call((d) => d.get('/auth/me'), (data) => User.fromJson(data as Map<String, dynamic>));

  Future<void> changePassword(String oldPassword, String newPassword) => _api.call(
        (d) => d.post('/auth/change-password', data: {'old_password': oldPassword, 'new_password': newPassword}),
        (_) {},
      );
}
