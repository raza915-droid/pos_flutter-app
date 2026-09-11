import 'package:pos_flutter_app/models/user.dart';
import 'package:pos_flutter_app/services/password_manager.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() {
    return _instance;
  }

  AuthService._internal();

  // In-memory user database (replace with MySQL in production)
  final List<User> _users = [
    User(
      id: '1',
      username: 'admin',
      email: 'admin@pos.com',
      passwordHash: PasswordManager.hashPassword('Admin@123'),
      role: UserRole.admin,
      isActive: true,
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
    User(
      id: '2',
      username: 'manager',
      email: 'manager@pos.com',
      passwordHash: PasswordManager.hashPassword('Manager@123'),
      role: UserRole.manager,
      isActive: true,
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
    ),
    User(
      id: '3',
      username: 'cashier',
      email: 'cashier@pos.com',
      passwordHash: PasswordManager.hashPassword('Cashier@123'),
      role: UserRole.cashier,
      isActive: true,
      createdAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
    User(
      id: '4',
      username: 'viewer',
      email: 'viewer@pos.com',
      passwordHash: PasswordManager.hashPassword('Viewer@123'),
      role: UserRole.viewer,
      isActive: true,
      createdAt: DateTime.now(),
    ),
  ];

  User? _currentUser;
  User? get currentUser => _currentUser;

  // Login
  Future<AuthResult> login(String username, String password) async {
    try {
      final user = _users.firstWhere(
        (u) => u.username.toLowerCase() == username.toLowerCase(),
        orElse: () => throw 'User not found',
      );

      if (!user.isActive) {
        throw 'User account is disabled';
      }

      if (!PasswordManager.verifyPassword(password, user.passwordHash)) {
        throw 'Invalid password';
      }

      _currentUser = user;
      return AuthResult(success: true, user: user, message: 'Login successful');
    } catch (e) {
      return AuthResult(success: false, message: e.toString());
    }
  }

  // Register new user
  Future<AuthResult> register(
    String username,
    String email,
    String password,
    String confirmPassword,
    UserRole role,
  ) async {
    try {
      // Validation
      if (username.isEmpty) throw 'Username is required';
      if (email.isEmpty) throw 'Email is required';
      if (password.isEmpty) throw 'Password is required';
      if (password != confirmPassword) throw 'Passwords do not match';

      if (!PasswordManager.isPasswordStrong(password)) {
        throw 'Password must be at least 6 characters with numbers and lowercase letters';
      }

      if (_users.any((u) => u.username.toLowerCase() == username.toLowerCase())) {
        throw 'Username already exists';
      }

      if (_users.any((u) => u.email.toLowerCase() == email.toLowerCase())) {
        throw 'Email already exists';
      }

      final newUser = User(
        id: (int.parse(_users.last.id) + 1).toString(),
        username: username,
        email: email,
        passwordHash: PasswordManager.hashPassword(password),
        role: role,
        isActive: true,
        createdAt: DateTime.now(),
      );

      _users.add(newUser);
      return AuthResult(
        success: true,
        user: newUser,
        message: 'User registered successfully',
      );
    } catch (e) {
      return AuthResult(success: false, message: e.toString());
    }
  }

  // Logout
  void logout() {
    _currentUser = null;
  }

  // Get all users (admin only)
  List<User> getAllUsers() => List.unmodifiable(_users);

  // Update user
  Future<AuthResult> updateUser(User updatedUser) async {
    try {
      final index = _users.indexWhere((u) => u.id == updatedUser.id);
      if (index == -1) throw 'User not found';
      
      _users[index] = updatedUser;
      return AuthResult(success: true, message: 'User updated successfully');
    } catch (e) {
      return AuthResult(success: false, message: e.toString());
    }
  }

  // Change password
  Future<AuthResult> changePassword(
    String oldPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    try {
      if (_currentUser == null) throw 'No user logged in';
      
      if (!PasswordManager.verifyPassword(oldPassword, _currentUser!.passwordHash)) {
        throw 'Old password is incorrect';
      }

      if (newPassword != confirmPassword) throw 'New passwords do not match';
      if (newPassword == oldPassword) throw 'New password must be different';
      if (!PasswordManager.isPasswordStrong(newPassword)) {
        throw 'New password is too weak';
      }

      final updatedUser = User(
        id: _currentUser!.id,
        username: _currentUser!.username,
        email: _currentUser!.email,
        passwordHash: PasswordManager.hashPassword(newPassword),
        role: _currentUser!.role,
        isActive: _currentUser!.isActive,
        createdAt: _currentUser!.createdAt,
      );

      _currentUser = updatedUser;
      return AuthResult(success: true, message: 'Password changed successfully');
    } catch (e) {
      return AuthResult(success: false, message: e.toString());
    }
  }
}

class AuthResult {
  final bool success;
  final User? user;
  final String message;

  AuthResult({
    required this.success,
    this.user,
    required this.message,
  });
}
