import 'api_client.dart';

class VoucherService {
  final ApiClient _api = ApiClient();

  // Used for Cash Receipt (Money In: Customer -> Cash)
  Future<Map<String, dynamic>> createCashReceipt({
    required DateTime date,
    required String vouchNo,
    required double amount,
    required String description,
    required int customerAcctID,
    required int cashAcctID,
  }) async {
    final data = await _api.post('/vouchers/cash-receipt', body: {
      'date': date.toIso8601String().split('T').first,
      'vouchNo': vouchNo,
      'amount': amount,
      'description': description,
      'customerAcctID': customerAcctID,
      'cashAcctID': cashAcctID,
    });
    return Map<String, dynamic>.from(data as Map);
  }

  // Used for Cash Paid (Money Out: Cash -> Customer)
  Future<Map<String, dynamic>> createCashPaid({
    required DateTime date,
    required String vouchNo,
    required double amount,
    required String description,
    required int customerAcctID,
    required int cashAcctID,
  }) async {
    final data = await _api.post('/vouchers/cash-paid', body: {
      'date': date.toIso8601String().split('T').first,
      'vouchNo': vouchNo,
      'amount': amount,
      'description': description,
      'customerAcctID': customerAcctID,
      'cashAcctID': cashAcctID,
    });
    return Map<String, dynamic>.from(data as Map);
  }
 Future<void> postVoucher(int id) async {
    await _api.put('/vouchers/$id/post');
  }
  // Delete a voucher
  Future<void> deleteCashVoucher(int id) async {
    await _api.delete('/vouchers/$id');
  }
}