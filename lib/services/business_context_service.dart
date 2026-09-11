import 'dart:convert';

import 'package:pos_flutter_app/services/data_persistence_service.dart';

class BusinessContextService {
  static const String businessesStorageKey = 'businesses';
  static const String activeBusinessIdKey = 'active_business_id';
  static const String currentBusinessDateKey = 'current_business_date';
  static const String lockedBusinessDatesKey = 'locked_business_dates';

  final DataPersistenceService _persistenceService = DataPersistenceService();

  Future<String?> getActiveBusinessId() async {
    return _persistenceService.loadString(activeBusinessIdKey);
  }

  Future<void> setActiveBusinessId(String businessId) async {
    await _persistenceService.saveString(activeBusinessIdKey, businessId);
  }

  Future<String> scopedKey(String baseKey) async {
    final businessId = await getActiveBusinessId();
    if (businessId == null || businessId.trim().isEmpty) {
      return baseKey;
    }
    return '${baseKey}_$businessId';
  }

  Future<DateTime> getCurrentBusinessDate() async {
    final value = _persistenceService.loadString(currentBusinessDateKey);
    if (value == null || value.trim().isEmpty) {
      final today = DateTime.now();
      await setCurrentBusinessDate(today);
      return today;
    }

    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      final today = DateTime.now();
      await setCurrentBusinessDate(today);
      return today;
    }
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  Future<void> setCurrentBusinessDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    await _persistenceService.saveString(
      currentBusinessDateKey,
      normalized.toIso8601String(),
    );
  }

  Future<List<String>> _loadLockedDates() async {
    final raw = _persistenceService.loadString(lockedBusinessDatesKey);
    if (raw == null || raw.trim().isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const [];
      }
      return decoded
          .whereType<String>()
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveLockedDates(List<String> dates) async {
    await _persistenceService.saveString(
      lockedBusinessDatesKey,
      jsonEncode(dates),
    );
  }

  Future<bool> isDateLocked(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final locked = await _loadLockedDates();
    final currentIso = normalized.toIso8601String().split('T').first;
    return locked.contains(currentIso);
  }

  Future<void> lockBusinessDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final currentIso = normalized.toIso8601String().split('T').first;
    final list = await _loadLockedDates();
    if (!list.contains(currentIso)) {
      list.add(currentIso);
      await _saveLockedDates(list);
    }
  }

  Future<void> performDayEnd() async {
    final currentDate = await getCurrentBusinessDate();
    await lockBusinessDate(currentDate);
    final nextDate = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day,
    ).add(const Duration(days: 1));
    await setCurrentBusinessDate(nextDate);
  }

  Future<bool> canUseBusinessDate(DateTime date) async {
    final currentDate = await getCurrentBusinessDate();
    final normalized = DateTime(date.year, date.month, date.day);
    final currentNormalized = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day,
    );
    if (normalized.isBefore(currentNormalized)) {
      return false;
    }
    return !await isDateLocked(normalized);
  }

  Future<void> updateProductStock({
    required String productName,
    required int qtyDelta,
  }) async {
    final productsKey = await scopedKey('products');
    final products = await _persistenceService.loadList<Map<String, dynamic>>(
      productsKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final updated = <Map<String, dynamic>>[];
    var changed = false;

    for (final product in products) {
      final name = (product['productName'] ?? '').toString();
      if (name == productName) {
        final currentQty = (product['stockQuantity'] is num)
            ? (product['stockQuantity'] as num).toInt()
            : int.tryParse((product['stockQuantity'] ?? '0').toString()) ?? 0;
        final nextQty = currentQty + qtyDelta;
        product['stockQuantity'] = nextQty;
        changed = true;
      }
      updated.add(product);
    }

    if (changed) {
      await _persistenceService.saveList<Map<String, dynamic>>(
        productsKey,
        updated,
        (item) => item,
      );
    }
  }

  Future<void> postSaleVoucher(Map<String, dynamic> voucherData) async {
    if (voucherData['items'] is! List) {
      return;
    }
    final items = voucherData['items'] as List;
    for (final item in items) {
      if (item is Map) {
        final itemName = (item['productName'] ?? '').toString();
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        if (itemName.isNotEmpty && qty > 0) {
          await updateProductStock(productName: itemName, qtyDelta: -qty);
        }
      }
    }
  }

  Future<void> postPurchaseVoucher(Map<String, dynamic> voucherData) async {
    if (voucherData['items'] is! List) {
      return;
    }
    final items = voucherData['items'] as List;
    for (final item in items) {
      if (item is Map) {
        final itemName = (item['productName'] ?? '').toString();
        final qty = (item['qtyPacks'] is num)
            ? (item['qtyPacks'] as num).toInt()
            : int.tryParse((item['qtyPacks'] ?? '0').toString()) ?? 0;
        if (itemName.isNotEmpty && qty > 0) {
          final isReturn = voucherData['isReturn'] == true ||
              (voucherData['invoiceNo'] ?? '').toString().startsWith('PR-');
          await updateProductStock(
            productName: itemName,
            qtyDelta: isReturn ? -qty : qty,
          );
        }
      }
    }
  }

  Future<void> postCashVoucher(Map<String, dynamic> voucherData) async {
    return;
  }
}
