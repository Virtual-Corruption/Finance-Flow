import 'package:flutter/foundation.dart';

import '../models/finance_models.dart';
import 'local_store.dart';

class AuthService extends ChangeNotifier {
  final LocalStore _store;
  LocalUser? _currentUser;

  AuthService(this._store);

  LocalUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<void> init() async {
    final id = _store.currentUserId;
    if (id == null) return;
    final matches = _users().where((user) => user.id == id);
    if (matches.isNotEmpty) _currentUser = matches.first;
  }

  Future<void> register(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.length < 6) {
      throw Exception(
        'Enter an email and a password with at least 6 characters.',
      );
    }
    final users = _users();
    if (users.any((user) => user.email == cleanEmail)) {
      throw Exception('An account already exists for this email.');
    }
    final user = LocalUser(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      email: cleanEmail,
      password: password,
    );
    await _store.writeUsers(
      [...users, user].map((item) => item.toJson()).toList(),
    );
    await _store.setCurrentUserId(user.id);
    _currentUser = user;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();
    final user = _users().where(
      (item) => item.email == cleanEmail && item.password == password,
    );
    if (user.isEmpty) throw Exception('Email or password is incorrect.');
    _currentUser = user.first;
    await _store.setCurrentUserId(_currentUser!.id);
    notifyListeners();
  }

  Future<void> logout() async {
    _currentUser = null;
    await _store.setCurrentUserId(null);
    notifyListeners();
  }

  bool validatePassword(String password) {
    return _currentUser?.password == password;
  }

  List<LocalUser> _users() {
    return _store.readUsers().map(LocalUser.fromJson).toList();
  }
}
