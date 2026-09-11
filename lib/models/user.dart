enum UserRole { admin, manager, cashier, viewer }

class User {
  final String id;
  final String username;
  final String email;
  final String passwordHash;
  final UserRole role;
  final bool isActive;
  final DateTime createdAt;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.passwordHash,
    required this.role,
    required this.isActive,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'passwordHash': passwordHash,
      'role': role.toString(),
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      username: map['username'] as String,
      email: map['email'] as String,
      passwordHash: map['passwordHash'] as String,
      role: UserRole.values.byName(map['role'].toString().split('.').last),
      isActive: map['isActive'] == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  String get roleDisplayName {
    switch (role) {
      case UserRole.admin:
        return 'Administrator';
      case UserRole.manager:
        return 'Manager';
      case UserRole.cashier:
        return 'Cashier';
      case UserRole.viewer:
        return 'Viewer';
    }
  }

  bool get canEditUsers => role == UserRole.admin;
  bool get canManageBranches => role == UserRole.admin || role == UserRole.manager;
  bool get canProcessTransactions => role == UserRole.admin || role == UserRole.manager || role == UserRole.cashier;
  bool get canViewReports => role != UserRole.viewer;
}
