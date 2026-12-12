enum UserRole { admin, manager, cashier, viewer }

class User {
  final String id;
  final String username;
  final String email;
  final String passwordHash;
  final UserRole role;
  final bool isActive;
  final DateTime createdAt;
  final String? businessId;
  final String? roleName;
  final bool isSuperAdmin; 
  final List<String> permissions; // <-- ADDED THIS

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.passwordHash,
    required this.role,
    required this.isActive,
    required this.createdAt,
    this.businessId,
    this.roleName,
    this.isSuperAdmin = false, 
    this.permissions = const [], // <-- ADDED THIS
  });

  /// Builds a [User] from the POS Node.js API's `/auth/login` or `/auth/me` response.
  factory User.fromApi(Map<String, dynamic> map) {
    // 👈 Safely get the role from either 'role' or 'role_name'
    final rawRole = map['role']?.toString() ?? map['role_name']?.toString();

    return User(
      id: map['id'].toString(),
      username: (map['name'] ?? map['email'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      passwordHash: '',
      role: _roleFromName(rawRole), // 👈 Uses the fixed role
      isActive: map['is_active'] == 1 || map['is_active'] == true,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
      businessId: map['businessid']?.toString(),
      roleName: rawRole, // 👈 Uses the fixed role
      isSuperAdmin: map['is_super_admin'] == 1 || map['is_super_admin'] == true,
      permissions: map['permissions'] != null 
          ? List<String>.from(map['permissions']) 
          : [], 
    );
  }


  static UserRole _roleFromName(String? name) {
    switch (name?.toLowerCase()) {
      case 'owner':
      case 'admin':
        return UserRole.admin;
      case 'manager':
        return UserRole.manager;
      case 'cashier':
        return UserRole.cashier;
      default:
        return UserRole.viewer;
    }
  }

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
      isSuperAdmin: map['isSuperAdmin'] == 1 || map['isSuperAdmin'] == true, 
      permissions: map['permissions'] != null 
          ? List<String>.from(map['permissions']) 
          : [],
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

  // 👇 THIS IS THE METHOD THE DRAWER IS LOOKING FOR 👇
  bool hasPermission(String permissionCode) {
    // Super Admins still bypass (so you don't lock yourself out of the Super Admin panel)
    if (isSuperAdmin) return true; 
    
    // 👇 REMOVED THE OWNER ROLE BYPASS HERE 👇
     // 👈 OWNERS BYPASS (In case their permissions weren't saved correctly during creation)
   // if (roleName?.toLowerCase() == 'owner') return true;
    
    // Everyone else (including Owner) must have the permission in their list
    return permissions.contains(permissionCode);
  }





  bool get canEditUsers => role == UserRole.admin;
  bool get canManageBranches => role == UserRole.admin || role == UserRole.manager;
  bool get canProcessTransactions => role == UserRole.admin || role == UserRole.manager || role == UserRole.cashier;
  bool get canViewReports => role != UserRole.viewer;
}