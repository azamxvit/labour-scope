import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../models/models.dart';
import 'api_client.dart';
import 'token_storage.dart';

enum AuthStatus { unknown, signedOut, signedIn }

class AuthController extends ChangeNotifier {
  AuthController(this._tokens);

  final TokenStorage _tokens;
  late final AuthRepository _repo;

  AuthStatus status = AuthStatus.unknown;
  User? user;

  /// Set when the session ended because the server answered 401.
  bool sessionExpired = false;

  void attach(AuthRepository repo) => _repo = repo;

  Future<void> restore() async {
    final token = await _tokens.read();
    if (token == null) return _set(AuthStatus.signedOut);
    try {
      user = await _repo.me();
      _set(AuthStatus.signedIn);
    } on ApiException catch (e) {
      // Expired token is dropped; on a network error it is kept for the next launch.
      if (e.statusCode == 401) await _tokens.clear();
      _set(AuthStatus.signedOut);
    }
  }

  Future<void> login(String username, String password) async {
    final token = await _repo.login(username.trim(), password);
    await _tokens.write(token);
    user = await _repo.me();
    sessionExpired = false;
    _set(AuthStatus.signedIn);
  }

  Future<void> register({
    required String email,
    required String username,
    required String password,
    String? fullName,
  }) async {
    await _repo.register(email: email.trim(), username: username.trim(), password: password, fullName: fullName?.trim());
    await login(username, password);
  }

  Future<void> refreshProfile() async {
    user = await _repo.me();
    notifyListeners();
  }

  Future<void> changePassword(String oldPassword, String newPassword) =>
      _repo.changePassword(oldPassword, newPassword);

  Future<void> logout() async {
    await _tokens.clear();
    user = null;
    _set(AuthStatus.signedOut);
  }

  /// Called by ApiClient on 401 for any protected request.
  void handleUnauthorized() {
    if (status != AuthStatus.signedIn) return;
    sessionExpired = true;
    logout();
  }

  void _set(AuthStatus s) {
    status = s;
    notifyListeners();
  }
}
