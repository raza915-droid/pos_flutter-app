import 'api_client.dart';

class ApiService {
  final _c = ApiClient();

  // ---------- AUTH ----------
  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _c.post('/auth/login', {'email': email, 'password': password});
    await _c.setToken(res['token'] as String);
    return Map<String, dynamic>.from(res['user']);
  }

  Future<void> logout() async {
    try { await _c.post('/auth/logout', {}); } catch (_) {}
    await _c.setToken(null);
  }

  Future<Map<String, dynamic>?> me() async {
    final res = await _c.get('/auth/me');
    return res == null ? null : Map<String, dynamic>.from(res);
  }

  // ---------- USERS ----------
  Future<List> getUsers() async => await _c.get('/users');
  Future<List> getRoles() async => await _c.get('/users/roles');
  Future<void> createUser(Map<String, dynamic> u) => _c.post('/users', u);
  Future<void> updateUser(int id, Map<String, dynamic> u) => _c.put('/users/$id', u);
  Future<void> deleteUser(int id) => _c.delete('/users/$id');

  // ---------- BRANCHES ----------
  Future<List> getBranches() async => await _c.get('/branches');
  Future<Map<String, dynamic>> getBranch(int id) async =>
      Map<String, dynamic>.from(await _c.get('/branches/$id'));
  Future<void> createBranch(Map<String, dynamic> b) => _c.post('/branches', b);
  Future<void> updateBranch(int id, Map<String, dynamic> b) => _c.put('/branches/$id', b);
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
  Future<void> createProduct(Map<String, dynamic> p) => _c.post('/products', p);
  Future<void> updateProduct(int id, Map<String, dynamic> p) => _c.put('/products/$id', p);
  Future<Map<String, dynamic>> adjustStock(int id, num delta) async =>
      Map<String, dynamic>.from(await _c.patch('/products/$id/stock', {'delta': delta}));
  Future<void> deleteProduct(int id) => _c.delete('/products/$id');

  // Metadata
  Future<List> getCategories() async => await _c.get('/products/meta/categories');
  Future<void> createCategory(Map<String, dynamic> c) => _c.post('/products/meta/categories', c);
  Future<List> getBrands() async => await _c.get('/products/meta/brands');
  Future<List> getUnits() async => await _c.get('/products/meta/units');
  Future<List> getCompanies() async => await _c.get('/products/meta/companies');
  Future<List> getSubcategories() async => await _c.get('/products/meta/subcategories');

  // ---------- SALES (invoices) ----------
  Future<List> getSales({String? from, String? to, String? type, int? acctId}) async =>
      await _c.get('/sales', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (type != null) 'type': type,       // 'CR' or 'DT'
        if (acctId != null) 'acct_id': acctId,
      });
  Future<Map<String, dynamic>> getSale(int id) async =>
      Map<String, dynamic>.from(await _c.get('/sales/$id'));
  Future<Map<String, dynamic>> createSale(Map<String, dynamic> sale) async =>
      Map<String, dynamic>.from(await _c.post('/sales', sale));
  Future<void> voidSale(int id) => _c.delete('/sales/$id');

  // ---------- PURCHASES (pinvoices) ----------
  Future<List> getPurchases({String? from, String? to, int? acctId}) async =>
      await _c.get('/purchases', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (acctId != null) 'acct_id': acctId,
      });
  Future<Map<String, dynamic>> getPurchase(int id) async =>
      Map<String, dynamic>.from(await _c.get('/purchases/$id'));
  Future<Map<String, dynamic>> createPurchase(Map<String, dynamic> p) async =>
      Map<String, dynamic>.from(await _c.post('/purchases', p));
  Future<void> deletePurchase(int id) => _c.delete('/purchases/$id');

  // ---------- ACCOUNTS (customers/suppliers) ----------
  Future<List> getAccounts({int? type}) async =>
      await _c.get('/accounts', query: { if (type != null) 'type': type });
  Future<List> getAccountTypes() async => await _c.get('/accounts/types');
  Future<Map<String, dynamic>> getAccount(int id) async =>
      Map<String, dynamic>.from(await _c.get('/accounts/$id'));
  Future<List> getAccountLedger(int id) async => await _c.get('/accounts/$id/ledger');
  Future<void> createAccount(Map<String, dynamic> a) => _c.post('/accounts', a);
  Future<void> updateAccount(int id, Map<String, dynamic> a) => _c.put('/accounts/$id', a);
  Future<void> deleteAccount(int id) => _c.delete('/accounts/$id');

  // ---------- VOUCHERS ----------
  Future<List> getVouchers({String? from, String? to, int? acctId}) async =>
      await _c.get('/vouchers', query: {
        if (from != null) 'from': from,
        if (to != null) 'to': to,
        if (acctId != null) 'acct_id': acctId,
      });
  Future<Map<String, dynamic>> createVoucher(Map<String, dynamic> v) async =>
      Map<String, dynamic>.from(await _c.post('/vouchers', v));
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
