import 'package:flutter/material.dart';
import '../models/user.dart';
import 'api_service.dart';

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static User? _currentUser;
  
  Map<String, dynamic>? _businessData;
  Map<String, dynamic>? get businessData => _businessData;
String get themeColorHex =>
    _businessData?['theme_color']?.toString() ?? '#7c3aed';

  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  String? get defaultStoreId => _businessData?['default_store_id']?.toString();

  // 👇 LOGIN METHOD
  static Future<User> login(String email, String password, {DateTime? businessDate}) async {
    // Call the API

    final dateStr = businessDate != null 
        ? "${businessDate.year}-${businessDate.month.toString().padLeft(2, '0')}-${businessDate.day.toString().padLeft(2, '0')}"
        : null;

    final response = await api.login(email, password, businessDate: dateStr);

    // Save business data (if the backend returns it)
    if (response['business'] != null) {
      _instance._businessData = Map<String, dynamic>.from(response['business']);
    }

    // Parse the user (the backend sends the user object inside response['user'])
    final userJson = response['user'] ?? response; 
    final user = User.fromApi(userJson);
    
    _currentUser = user;

    // 👈 NOTIFY LISTENERS: Tells the UI that a user has logged in
    _instance.notifyListeners();

    print("🔑 LOGGED IN AS: ${user.email} | ROLE: ${user.roleName} | PERMISSIONS: ${user.permissions}");

    return user;
  }

  Future<void> logout() async {
    try {
      await api.logout();
    } catch (_) {}
    _currentUser = null;
    _businessData = null;
    
    // 👈 NOTIFY LISTENERS: Tells the UI that the user has logged out
    notifyListeners();
  }

 

  static Future<User?> restoreSession() async {
    try {
      final me = await api.me();
      if (me == null) return null;
      final user = User.fromApi(me);
      _currentUser = user;
      
      // 👈 NOTIFY LISTENERS: Tells the UI that a session was restored
      _instance.notifyListeners();
      
      return user;
    } catch (_) {
      return null;
    }
  }

  static bool hasRole(List<String> roles) {
    if (_currentUser == null) return false;
    return roles.contains(_currentUser!.roleName);
  }

  static bool get isAdmin => _currentUser?.role == UserRole.admin;

  static bool get canProcessTransactions =>
      _currentUser?.canProcessTransactions ?? false;
}