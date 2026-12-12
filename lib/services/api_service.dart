import 'api_client.dart';

class ApiService {
  final _c = ApiClient();

  // ---------- AUTH ----------
  Future<Map<String, dynamic>> login(String email, String password, {String? businessDate}) async {
    print("🚨 API_SERVICE: Attempting to call backend...");
    try {
      final res = await _c.post('/auth/login', body: {'email': email, 'password': password, 'businessDate': businessDate});
      print("🚨 API_SERVICE: Backend responded! Token: ${res['token']}");
      await _c.setToken(res['token'] as String);
      return Map<String, dynamic>.from(res); 
    } catch (e) {
      print("🚨 API_SERVICE FATAL ERROR: $e");
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _c.post('/auth/logout', body: {});
    } catch (_) {}
    await _c.setToken(null);
  }
  
  Future<List> getMyMenus() async {
    return await _c.get('/admin/my-menus');
  }
Future<List> getBusinessFeatures(String businessId) async {
  return await _c.get('/admin/businesses/$businessId/features');
}

Future<void> updateBusinessFeatures(String businessId, List<Map<String, dynamic>> features) async {
  await _c.put('/admin/businesses/$businessId/features', body: {'features': features});
}
Future<List> getBusinessMenuTree(String businessId) async {
  return await _c.get('/admin/businesses/$businessId/menus');
}
Future<List> getBusinessUsers(String businessId) async {
  return await _c.get('/admin/businesses/$businessId/users');
}

Future<void> toggleUserActive(String userId, bool isActive) async {
  await _c.put('/admin/users/$userId/toggle-active', body: {'is_active': isActive});
}
Future<void> resetUserPassword(String userId, String newPassword) async {
  await _c.post('/admin/users/$userId/reset-password', body: {'newPassword': newPassword});
}
Future<void> updateUserFull(
  String userId, {
  String? name,
  String? email,
  String? roleId,
  bool? isActive,
  String? newPassword,
}) async {
  await _c.put('/admin/users/$userId', body: {
    if (name != null) 'name': name,
    if (email != null) 'email': email,
    if (roleId != null) 'role_id': roleId,
    if (isActive != null) 'is_active': isActive,
    if (newPassword != null && newPassword.isNotEmpty) 'newPassword': newPassword,
  });
}
Future<List> getRolesForBusiness(String businessId) async {
  return await _c.get('/admin/businesses/$businessId/roles');
}
Future<List> getRolesListForBusiness(String businessId) async {
  return await _c.get('/admin/businesses/$businessId/roles-list');
}

  Future<Map<String, dynamic>?> me() async {
    final res = await _c.get('/auth/me');
    return res == null ? null : Map<String, dynamic>.from(res);
  }

Future<List> getStoresForBusiness(String businessId) async {
  return await _c.get('/admin/businesses/$businessId/stores');
}

//---subscription plans
Future<List> getSubscriptionPlansList() async {
  return await _c.get('/admin/subscription-plans');
}

Future<void> createSubscriptionPlan(Map<String, dynamic> data) async {
  await _c.post('/admin/subscription-plans', body: data);
}

Future<void> updateSubscriptionPlan(String id, Map<String, dynamic> data) async {
  await _c.put('/admin/subscription-plans/$id', body: data);
}

Future<void> deleteSubscriptionPlan(String id) async {
  await _c.delete('/admin/subscription-plans/$id');
}

  // ---------- USERS ----------
  Future<List> getUsers() async => await _c.get('/users');
  Future<List> getRoles() async => await _c.get('/users/roles');
  Future<void> createUser(Map<String, dynamic> u) => _c.post('/users', body: u);
  Future<void> updateUser(int id, Map<String, dynamic> u) => _c.put('/users/$id', body: u);
  Future<void> deleteUser(int id) => _c.delete('/users/$id');

  // ---------- ADMIN (SUPER PANEL) ----------
  Future<List> getAdminBusinesses() async => await _c.get('/admin/businesses');
  
  Future<void> createAdminBusiness(Map<String, dynamic> data) async {
    await _c.post('/admin/businesses', body: data);
  }
  
  Future<void> updateAdminBusiness(String id, Map<String, dynamic> data) async {
    await _c.put('/admin/businesses/$id', body: data);
  }

  Future<List> getSubscriptionPlans() async => await _c.get('/admin/plans');

  Future<void> resetOwnerPassword(String email, String newPassword) async {
    await _c.post('/admin/reset-password', body: {
      'email': email,
      'newPassword': newPassword,
    });
  }

  // 👈 SUPER ADMIN: Get roles & permissions for a specific business
  Future<Map<String, dynamic>> getBusinessRoles(String businessId) async {
    final res = await _c.get('/admin/businesses/$businessId/roles');
    return Map<String, dynamic>.from(res as Map);
  }

  // 👈 SUPER ADMIN: Update role permissions
  Future<void> updateRolePermissions(String roleId, List<String> permissionIds) async  {
    //final intIds = permissionIds.map((e) => int.tryParse(e)).whereType<int>().toList();
    
    // 👈 Ensure this URL matches the backend exactly
    await _c.put('/admin/superadmin-update-perms/$roleId', body: {
      'permissionIds': permissionIds, 
    }); 
  }



  // ---------- BUSINESS PANEL (OWNER/STAFF) ----------
  // 👈 BUSINESS: Get my roles (uses token to find business)
  Future<List> getMyBusinessRoles() async {
    return await _c.get('/admin/roles');
  }

  Future<List> getAllPermissions() async => await _c.get('/admin/permissions');

  // ---------- STAFF MANAGEMENT ----------
  Future<List> getStaffList() async => await _c.get('/users');

  Future<void> createStaffUser(Map<String, dynamic> data) async {
    await _c.post('/users', body: data);
  }

  Future<void> updateStaffUser(String id, Map<String, dynamic> data) async {
    await _c.put('/users/$id', body: data);
  }

  Future<void> deactivateStaffUser(String id) async {
    await _c.delete('/users/$id');
  }

  // ---------- BRANCHES ----------
  Future<List> getBranches() async => await _c.get('/branches');
  Future<Map<String, dynamic>> getBranch(int id) async =>
      Map<String, dynamic>.from(await _c.get('/branches/$id'));
  Future<void> createBranch(Map<String, dynamic> b) => _c.post('/branches', body: b);
  Future<void> updateBranch(int id, Map<String, dynamic> b) => _c.put('/branches/$id', body: b);
  Future<void> deleteBranch(int id) => _c.delete('/branches/$id');

  // ---------- PRODUCTS ----------
  Future<List> getProducts({String? q, int? category, int? status}) async =>
      await _c.get('/products', query: {
        if (q != null) 'q': q,
        if (category != null) 'category': category,
        if (status != null) 'status': status,
      });
  Future<Map<String, dynamic>> getProduct(int id) async =>
      Map<String, dynamic>.from(await _c.get('/products/$id'));
  Future<void> createProduct(Map<String, dynamic> p) => _c.post('/products', body: p);
  Future<void> updateProduct(int id, Map<String, dynamic> p) => _c.put('/products/$id', body: p);
  Future<Map<String, dynamic>> adjustStock(int id, num delta) async =>
      Map<String, dynamic>.from(await _c.patch('/products/$id/stock', body: {'delta': delta}));
  Future<void> deleteProduct(int id) => _c.delete('/products/$id');

  // ==================== MASTER DATA ====================

  // Categories
  Future<List> getCategories() async => await _c.get('/meta/categories');
  Future<void> createCategory(Map<String, dynamic> c) => _c.post('/meta/categories', body: c);
  Future<void> updateCategory(int id, Map<String, dynamic> c) => _c.put('/meta/categories/$id', body: c);
  Future<void> deleteCategory(int id) => _c.delete('/meta/categories/$id');

  // Brands
  Future<List> getBrands() async => await _c.get('/meta/brands');
  Future<void> createBrand(Map<String, dynamic> b) => _c.post('/meta/brands', body: b);
  Future<void> updateBrand(int id, Map<String, dynamic> b) => _c.put('/meta/brands/$id', body: b);
  Future<void> deleteBrand(int id) => _c.delete('/meta/brands/$id');

  // Subcategories
  Future<List> getSubcategories() async => await _c.get('/meta/subcategories');
  Future<void> createSubcategory(Map<String, dynamic> s) => _c.post('/meta/subcategories', body: s);
  Future<void> updateSubcategory(int id, Map<String, dynamic> s) => _c.put('/meta/subcategories/$id', body: s);
  Future<void> deleteSubcategory(int id) => _c.delete('/meta/subcategories/$id');

  // Companies
  Future<List> getCompanies() async => await _c.get('/meta/companies');
  Future<void> createCompany(Map<String, dynamic> co) => _c.post('/meta/companies', body: co);
  Future<void> updateCompany(int id, Map<String, dynamic> co) => _c.put('/meta/companies/$id', body: co);
  Future<void> deleteCompany(int id) => _c.delete('/meta/companies/$id');

  // Cities
  Future<List> getCities() async => await _c.get('/meta/cities');
  Future<void> createCity(Map<String, dynamic> c) => _c.post('/meta/cities', body: c);
  Future<void> updateCity(int id, Map<String, dynamic> c) => _c.put('/meta/cities/$id', body: c);
  Future<void> deleteCity(int id) => _c.delete('/meta/cities/$id');

  // Units
  Future<List> getUnits() async => await _c.get('/meta/units');
  Future<void> createUnit(Map<String, dynamic> u) => _c.post('/meta/units', body: u);
  Future<void> updateUnit(int id, Map<String, dynamic> u) => _c.put('/meta/units/$id', body: u);
  Future<void> deleteUnit(int id) => _c.delete('/meta/units/$id');

  // Stores
  Future<List> getStores() async => await _c.get('/meta/stores');
  Future<void> createStore(Map<String, dynamic> s) => _c.post('/meta/stores', body: s);
  Future<void> updateStore(int id, Map<String, dynamic> s) => _c.put('/meta/stores/$id', body: s);
  Future<void> deleteStore(int id) => _c.delete('/meta/stores/$id');

  // Account Types (meta)
  Future<List> getAccountTypesMeta() async => await _c.get('/meta/accttypes');
  Future<void> createAccountType(Map<String, dynamic> a) => _c.post('/meta/accttypes', body: a);
  Future<void> updateAccountType(int id, Map<String, dynamic> a) => _c.put('/meta/accttypes/$id', body: a);
  Future<void> deleteAccountType(int id) => _c.delete('/meta/accttypes/$id');

  // ---------- SALES ----------
  Future<List> getSales({String? from, String? to, String? type, int? acctId}) async =>
      await _c.get('/sales', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (type != null) 'type': type,
        if (acctId != null) 'acct_id': acctId,
      });
  Future<Map<String, dynamic>> getSale(int id) async =>
      Map<String, dynamic>.from(await _c.get('/sales/$id'));
  Future<Map<String, dynamic>> createSale(Map<String, dynamic> sale) async =>
      Map<String, dynamic>.from(await _c.post('/sales', body: sale));
  Future<void> voidSale(int id) => _c.delete('/sales/$id');

  // ---------- PURCHASES ----------
  Future<List> getPurchases({String? from, String? to, int? acctId}) async =>
      await _c.get('/purchases', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (acctId != null) 'acct_id': acctId,
      });
  Future<Map<String, dynamic>> getPurchase(int id) async =>
      Map<String, dynamic>.from(await _c.get('/purchases/$id'));
  Future<Map<String, dynamic>> createPurchase(Map<String, dynamic> p) async =>
      Map<String, dynamic>.from(await _c.post('/purchases', body: p));
  Future<void> deletePurchase(int id) => _c.delete('/purchases/$id');

  // ---------- ACCOUNTS ----------
  Future<List> getAccounts({int? type}) async =>
      await _c.get('/accounts', query: {if (type != null) 'type': type});
  Future<List> getAccountTypes() async => await _c.get('/accounts/types');
  Future<Map<String, dynamic>> getAccount(int id) async =>
      Map<String, dynamic>.from(await _c.get('/accounts/$id'));
  Future<List> getAccountLedger(int id) async => await _c.get('/accounts/$id/ledger');
  Future<void> createAccount(Map<String, dynamic> a) => _c.post('/accounts', body: a);
  Future<void> updateAccount(int id, Map<String, dynamic> a) => _c.put('/accounts/$id', body: a);
  Future<void> deleteAccount(int id) => _c.delete('/accounts/$id');

  // ---------- VOUCHERS ----------
  Future<List> getVouchers({String? from, String? to, int? acctId}) async =>
      await _c.get('/vouchers', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (acctId != null) 'acct_id': acctId,
      });
  Future<Map<String, dynamic>> createVoucher(Map<String, dynamic> v) async =>
      Map<String, dynamic>.from(await _c.post('/vouchers', body: v));
  Future<void> deleteVoucher(int id) => _c.delete('/vouchers/$id');

  // ---------- REPORTS ----------
  Future<Map<String, dynamic>> salesReport({String? from, String? to, int? acctId}) async =>
      Map<String, dynamic>.from(await _c.get('/reports/sales', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (acctId != null) 'acct_id': acctId,
      }));
  Future<Map<String, dynamic>> inventoryReport() async =>
      Map<String, dynamic>.from(await _c.get('/reports/inventory'));
  Future<Map<String, dynamic>> profitLossReport({String? from, String? to}) async =>
      Map<String, dynamic>.from(await _c.get('/reports/profit-loss', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
      }));
  Future<List> cashbookReport() async => await _c.get('/reports/cashbook');
}

final api = ApiService();