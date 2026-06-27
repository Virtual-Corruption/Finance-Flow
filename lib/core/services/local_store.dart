import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalStore {
  static const _usersKey = 'finance_flow_users';
  static const _currentUserKey = 'finance_flow_current_user';
  late final SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  String? get currentUserId => _prefs.getString(_currentUserKey);

  Future<void> setCurrentUserId(String? id) async {
    if (id == null) {
      await _prefs.remove(_currentUserKey);
    } else {
      await _prefs.setString(_currentUserKey, id);
    }
  }

  List<Map<String, dynamic>> readUsers() {
    return _readList(_usersKey);
  }

  Future<void> writeUsers(List<Map<String, dynamic>> users) async {
    await _writeList(_usersKey, users);
  }

  Map<String, dynamic> readUserData(String userId) {
    final raw = _prefs.getString(_dataKey(userId));
    if (raw == null || raw.isEmpty) return {};
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> writeUserData(String userId, Map<String, dynamic> data) async {
    await _prefs.setString(_dataKey(userId), jsonEncode(data));
  }

  Future<void> clearUserBusinessData(String userId) async {
    final data = readUserData(userId);
    data['workdays'] = <Map<String, dynamic>>[];
    data['expenses'] = <Map<String, dynamic>>[];
    data['invoices'] = <Map<String, dynamic>>[];
    data['invoiceCounters'] = <String, dynamic>{};
    await writeUserData(userId, data);
  }

  List<Map<String, dynamic>> _readList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    return (jsonDecode(raw) as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<void> _writeList(String key, List<Map<String, dynamic>> value) async {
    await _prefs.setString(key, jsonEncode(value));
  }

  String _dataKey(String userId) => 'finance_flow_data_$userId';
}
