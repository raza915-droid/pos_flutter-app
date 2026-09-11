import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border, BorderStyle;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/pages/purchase_page.dart';
import 'package:pos_flutter_app/pages/purchase_form_page.dart';
import 'package:pos_flutter_app/pages/sale_page.dart';
import 'package:pos_flutter_app/pages/sale_return_page.dart';
import 'package:pos_flutter_app/pages/vouchers_page.dart';
import 'package:pos_flutter_app/services/auth_service.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';
import 'package:pos_flutter_app/widgets/menu_header.dart';
import 'package:printing/printing.dart';

enum ReportSubmenu {
  dayBook,
  cashBook,
  saleReport,
  purchaseReport,
  voucherReport,
  stockReport,
  saleOfProduct,
  saleLedger,
  productStatement,
  purchaseLedger,
  purchaseOfProduct,
  profitReport,
}

class _ReportEntry {
  final ReportSubmenu submenu;
  final IconData icon;
  final String title;
  final String subtitle;

  const _ReportEntry({
    required this.submenu,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

const List<_ReportEntry> _reports = [
  _ReportEntry(
    submenu: ReportSubmenu.dayBook,
    icon: Icons.menu_book_outlined,
    title: 'Day Book',
    subtitle: 'All vouchers posted on a given day',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.cashBook,
    icon: Icons.account_balance_wallet_outlined,
    title: 'Cash Book',
    subtitle: 'Cash in/out with running balance',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.saleReport,
    icon: Icons.trending_up,
    title: 'Sale Report',
    subtitle: 'Daily/Monthly sales report',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.purchaseReport,
    icon: Icons.shopping_bag_outlined,
    title: 'Purchase Report',
    subtitle: 'Daily/Monthly purchase report',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.voucherReport,
    icon: Icons.receipt_long_outlined,
    title: 'Voucher Report',
    subtitle: 'Search and review posted vouchers',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.stockReport,
    icon: Icons.bar_chart,
    title: 'Stock Report',
    subtitle: 'Stock and inventory status',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.saleOfProduct,
    icon: Icons.point_of_sale_outlined,
    title: 'Sale Of Product',
    subtitle: 'Product-wise sale breakdown',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.saleLedger,
    icon: Icons.list_alt_outlined,
    title: 'Sale Ledger',
    subtitle: 'Customer-wise sale ledger',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.productStatement,
    icon: Icons.inventory_2_outlined,
    title: 'Product Statement',
    subtitle: 'Product-wise transaction history',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.purchaseLedger,
    icon: Icons.list_alt,
    title: 'Purchase Ledger',
    subtitle: 'Supplier-wise purchase ledger',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.purchaseOfProduct,
    icon: Icons.shopping_cart_outlined,
    title: 'Purchase Of Product',
    subtitle: 'Product-wise purchase breakdown',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.profitReport,
    icon: Icons.pie_chart,
    title: 'Profit Report',
    subtitle: 'Profit and loss analysis',
  ),
];

class ReportsPage extends StatefulWidget {
  final ReportSubmenu initialSubmenu;
  final ValueChanged<ReportSubmenu>? onSubmenuChanged;

  const ReportsPage({
    Key? key,
    this.initialSubmenu = ReportSubmenu.dayBook,
    this.onSubmenuChanged,
  }) : super(key: key);

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _DayBookRow {
  final String id;
  final String invoiceNo;
  final DateTime date;
  final String customerName;
  final String address;
  final String city;
  final double amount;
  final double discount;
  final double netAmount;
  final String type;
  final String posted;

  const _DayBookRow({
    required this.id,
    required this.invoiceNo,
    required this.date,
    required this.customerName,
    required this.address,
    required this.city,
    required this.amount,
    required this.discount,
    required this.netAmount,
    required this.type,
    required this.posted,
  });

  String get typeLabel =>
      type == 'saleReturn' ? 'SALE RETURN' : type.toUpperCase();
}

class _StockSummaryRow {
  final String name;
  final int totalUnits;
  final int productCount;
  final String status;

  const _StockSummaryRow({
    required this.name,
    required this.totalUnits,
    required this.productCount,
    required this.status,
  });
}

class _ProductInfo {
  final String company;
  final String packing;
  final double purchasePrice;
  final double salePrice;

  const _ProductInfo({
    required this.company,
    required this.packing,
    required this.purchasePrice,
    required this.salePrice,
  });
}

class _ProductStockDetailRow {
  final String productName;
  final String company;
  final String packing;
  final double purchasePrice;
  final double salePrice;
  final int quantity;
  final Map<String, int> storeQuantities;

  const _ProductStockDetailRow({
    required this.productName,
    required this.company,
    required this.packing,
    required this.purchasePrice,
    required this.salePrice,
    required this.quantity,
    this.storeQuantities = const {},
  });

  String get status => quantity <= 0 ? 'Out of Stock' : 'Available';
}

class _StockReportExportData {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;

  const _StockReportExportData({
    required this.title,
    required this.headers,
    required this.rows,
  });
}

class _ProductSaleRow {
  final String productName;
  final String company;
  final double pricePerUnit;
  final int totalQty;
  final double totalAmount;
  final double totalDiscount;
  final double totalReturnAmount;
  final double totalNetAmount;

  const _ProductSaleRow({
    required this.productName,
    required this.company,
    required this.pricePerUnit,
    required this.totalQty,
    required this.totalAmount,
    required this.totalDiscount,
    required this.totalReturnAmount,
    required this.totalNetAmount,
  });
}

class _ProductPurchaseRow {
  final String productName;
  final String company;
  final double pricePerUnit;
  final int totalQty;
  final double totalAmount;

  const _ProductPurchaseRow({
    required this.productName,
    required this.company,
    required this.pricePerUnit,
    required this.totalQty,
    required this.totalAmount,
  });
}

class _CashBookEntry {
  final DateTime date;
  final String type;
  final String refNo;
  final String particulars;
  final double cashIn;
  final double cashOut;
  final double journalAmount;
  final double balance;

  const _CashBookEntry({
    required this.date,
    required this.type,
    required this.refNo,
    required this.particulars,
    required this.cashIn,
    required this.cashOut,
    this.journalAmount = 0,
    required this.balance,
  });
}

class _CashBookReport {
  final DateTime date;
  final double openingBalance;
  final List<_CashBookEntry> entries;

  const _CashBookReport({
    required this.date,
    required this.openingBalance,
    required this.entries,
  });

  double get closingBalance =>
      entries.isEmpty ? openingBalance : entries.last.balance;
}

class _ProductStatementEntry {
  final DateTime date;
  final String type;
  final String invoiceNo;
  final String accountName;
  final String storeName;
  final double rate;
  final int qtyIn;
  final int qtyOut;
  final int balance;

  const _ProductStatementEntry({
    required this.date,
    required this.type,
    required this.invoiceNo,
    required this.accountName,
    required this.storeName,
    required this.rate,
    required this.qtyIn,
    required this.qtyOut,
    required this.balance,
  });
}

class _ProductStatementReport {
  final int openingBalance;
  final List<_ProductStatementEntry> entries;

  const _ProductStatementReport({
    required this.openingBalance,
    required this.entries,
  });
}

class _SaleLedgerLineItem {
  final String invoiceNo;
  final DateTime date;
  final String productName;
  final int qty;
  final double bonus;
  final double amount;
  final double discount;
  final double netAmount;

  const _SaleLedgerLineItem({
    required this.invoiceNo,
    required this.date,
    required this.productName,
    required this.qty,
    required this.bonus,
    required this.amount,
    required this.discount,
    required this.netAmount,
  });
}

class _PurchaseLedgerLineItem {
  final String invoiceNo;
  final DateTime date;
  final String productName;
  final int qty;
  final double rate;
  final double amount;

  const _PurchaseLedgerLineItem({
    required this.invoiceNo,
    required this.date,
    required this.productName,
    required this.qty,
    required this.rate,
    required this.amount,
  });
}

class _ProfitReportRow {
  final DateTime date;
  final String invoiceNo;
  final String productName;
  final String company;
  final double pricePerUnit;
  final int qty;
  final double amount;
  final double discount;
  final double costPerUnit;
  final double totalCost;
  final double profit;

  const _ProfitReportRow({
    required this.date,
    required this.invoiceNo,
    required this.productName,
    required this.company,
    required this.pricePerUnit,
    required this.qty,
    required this.amount,
    required this.discount,
    required this.costPerUnit,
    required this.totalCost,
    required this.profit,
  });

  double get netAmount => (amount - discount).clamp(0, double.infinity);
}

class _ReportsPageState extends State<ReportsPage> {
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();

  late ReportSubmenu _selectedSubmenu;
  DateTime _dayBookFromDate = DateTime.now();
  DateTime _dayBookToDate = DateTime.now();
  List<Map<String, dynamic>> _cashVouchersRaw = [];
  List<Map<String, dynamic>> _cashBookClosures = [];
  String _selectedDayBookAccount = 'Select Item...';
  String _selectedDayBookEntry = 'sale';
  List<_DayBookRow> _dayBookRows = [];
  List<String> _dayBookAccountOptions = const ['Select Item...'];
  // Serializes posting operations so overlapping taps (or Post All) can't
  // read a stale list and clobber another entry's just-saved isPosted flag.
  Future<void> _postingChain = Future.value();
  List<_StockSummaryRow> _storeStockRows = [];
  Map<String, _ProductInfo> _productInfoMap = {};
  Map<String, Map<String, int>> _storeProductQty = {};
  List<String> _stockStoreNames = [];
  List<String> _stockCompanyNames = [];
  String _selectedStockStore = 'All Stores';
  String _selectedStockCompany = 'All Companies';
  DateTime _saleOfProductFromDate = DateTime.now();
  DateTime _saleOfProductToDate = DateTime.now();
  String _selectedSaleOfProductCompany = 'All Companies';
  List<Map<String, dynamic>> _saleVouchersRaw = [];
  List<Map<String, dynamic>> _saleReturnVouchersRaw = [];
  DateTime _purchaseOfProductFromDate = DateTime.now();
  DateTime _purchaseOfProductToDate = DateTime.now();
  String _selectedPurchaseOfProductCompany = 'All Companies';
  String _selectedPurchaseOfProductAccount = 'All Accounts';
  List<Map<String, dynamic>> _purchaseVouchersRaw = [];
  List<String> _purchaseOfProductAccountNames = [];
  DateTime _saleLedgerFromDate = DateTime.now();
  DateTime _saleLedgerToDate = DateTime.now();
  String _selectedSaleLedgerCompany = 'All Companies';
  String? _selectedSaleLedgerAccount;
  List<Map<String, dynamic>> _accountsRaw = [];
  DateTime _purchaseLedgerFromDate = DateTime.now();
  DateTime _purchaseLedgerToDate = DateTime.now();
  String _selectedPurchaseLedgerCompany = 'All Companies';
  String? _selectedPurchaseLedgerAccount;
  DateTime _profitReportFromDate = DateTime.now();
  DateTime _profitReportToDate = DateTime.now();
  String _selectedProfitReportCompany = 'All Companies';
  DateTime _productStatementFromDate = DateTime.now();
  DateTime _productStatementToDate = DateTime.now();
  String _selectedProductStatementStore = 'All Stores';
  String? _selectedStatementProduct;
  String _productStatementQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedSubmenu = widget.initialSubmenu;
    _loadDayBookData();
    _loadCashBookData();
    _loadStockReportData();
    _loadSaleOfProductData();
    _loadPurchaseOfProductData();
    _loadSaleLedgerData();
    _loadPurchaseLedgerData();
  }

  @override
  void didUpdateWidget(covariant ReportsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubmenu != widget.initialSubmenu) {
      _selectedSubmenu = widget.initialSubmenu;
    }
  }

  Future<void> _loadStockReportData() async {
    await _persistenceService.init();

    final productsKey = await _businessContextService.scopedKey('products');
    final storesKey = await _businessContextService.scopedKey('stores');
    final saleKey = await _businessContextService.scopedKey('sale_vouchers');
    final purchaseKey =
        await _businessContextService.scopedKey('purchase_vouchers');
    final saleReturnKey =
        await _businessContextService.scopedKey('sale_return_vouchers');

    final products = await _persistenceService.loadList<Map<String, dynamic>>(
      productsKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final stores = await _persistenceService.loadList<Map<String, dynamic>>(
      storesKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final sales = await _persistenceService.loadList<Map<String, dynamic>>(
      saleKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final purchases = await _persistenceService.loadList<Map<String, dynamic>>(
      purchaseKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final saleReturns =
        await _persistenceService.loadList<Map<String, dynamic>>(
      saleReturnKey,
      (json) => Map<String, dynamic>.from(json),
    );

    final productCompanyMap = <String, String>{};
    final productInfoMap = <String, _ProductInfo>{};
    for (final product in products) {
      final productName = (product['productName'] ?? '').toString().trim();
      final companyName = (product['company'] ?? '').toString().trim();
      if (productName.isNotEmpty && companyName.isNotEmpty) {
        productCompanyMap[productName] = companyName;
      }
      if (productName.isNotEmpty) {
        final purchasePrice = (product['purchasePrice'] is num)
            ? (product['purchasePrice'] as num).toDouble()
            : double.tryParse((product['purchasePrice'] ?? '0').toString()) ??
                0;
        final salePrice = (product['salePrice'] is num)
            ? (product['salePrice'] as num).toDouble()
            : double.tryParse((product['salePrice'] ?? '0').toString()) ?? 0;
        productInfoMap[productName] = _ProductInfo(
          company: companyName.isEmpty ? 'Unassigned' : companyName,
          packing: (product['packing'] ?? '').toString(),
          purchasePrice: purchasePrice,
          salePrice: salePrice,
        );
      }
    }

    final storeTotals = <String, int>{};
    final companyTotals = <String, int>{};
    final storeProductNames = <String, Set<String>>{};
    final companyProductNames = <String, Set<String>>{};
    final storeProductQty = <String, Map<String, int>>{};

    void addStockEntry({
      required String? storeName,
      required String productName,
      required int quantity,
    }) {
      final normalizedProductName = productName.trim();
      if (normalizedProductName.isEmpty || quantity == 0) {
        return;
      }

      final normalizedStore = (storeName ?? '').trim();
      if (normalizedStore.isNotEmpty) {
        storeTotals[normalizedStore] =
            (storeTotals[normalizedStore] ?? 0) + quantity;
        storeProductNames.putIfAbsent(normalizedStore, () => <String>{});
        storeProductNames[normalizedStore]!.add(normalizedProductName);
        storeProductQty.putIfAbsent(normalizedStore, () => <String, int>{});
        storeProductQty[normalizedStore]![normalizedProductName] =
            (storeProductQty[normalizedStore]![normalizedProductName] ?? 0) +
                quantity;
      }

      final companyName =
          productCompanyMap[normalizedProductName] ?? 'Unassigned';
      companyTotals[companyName] = (companyTotals[companyName] ?? 0) + quantity;
      companyProductNames.putIfAbsent(companyName, () => <String>{});
      companyProductNames[companyName]!.add(normalizedProductName);
    }

    for (final voucher in sales) {
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString();
        final storeName = (item['storeName'] ?? '').toString();
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        addStockEntry(
          storeName: storeName,
          productName: productName,
          quantity: -qty,
        );
      }
    }

    for (final voucher in purchases) {
      final invoiceNo = (voucher['invoiceNo'] ?? '').toString();
      if (invoiceNo.startsWith('POR-')) {
        continue;
      }
      final isReturn = voucher['isReturn'] == true || invoiceNo.startsWith('PR-');
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString();
        final storeName = (item['storeName'] ?? '').toString();
        final qty = (item['qtyPacks'] is num)
            ? (item['qtyPacks'] as num).toInt()
            : int.tryParse((item['qtyPacks'] ?? '0').toString()) ?? 0;
        addStockEntry(
          storeName: storeName,
          productName: productName,
          quantity: isReturn ? -qty : qty,
        );
      }
    }

    // Returned stock only goes back on the shelf once the return is posted
    // from the Day Book (mirrors _postSaleReturnEntry's deferred behavior).
    for (final voucher in saleReturns) {
      final isPosted = voucher.containsKey('isPosted')
          ? voucher['isPosted'] == true
          : true;
      if (!isPosted) {
        continue;
      }
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString();
        final storeName = (item['storeName'] ?? '').toString();
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        addStockEntry(
          storeName: storeName,
          productName: productName,
          quantity: qty,
        );
      }
    }

    final storeNames = {
      ...stores
          .map((store) => (store['name'] ?? '').toString().trim())
          .where((name) => name.isNotEmpty),
      ...storeTotals.keys,
    };

    final companyNames = {
      ...products
          .map((product) => (product['company'] ?? '').toString().trim())
          .where((name) => name.isNotEmpty),
      ...companyTotals.keys,
    };

    final storeRows = storeNames.map((name) {
      final totalUnits = storeTotals[name] ?? 0;
      return _StockSummaryRow(
        name: name,
        totalUnits: totalUnits,
        productCount: storeProductNames[name]?.length ?? 0,
        status: totalUnits <= 0 ? 'Out of Stock' : 'Available',
      );
    }).toList()
      ..sort((a, b) => b.totalUnits.compareTo(a.totalUnits));

    final sortedStoreNames = storeNames.toList()..sort();
    final sortedCompanyNames = companyNames.toList()..sort();

    if (!mounted) {
      return;
    }

    setState(() {
      _storeStockRows = storeRows;
      _productInfoMap = productInfoMap;
      _storeProductQty = storeProductQty;
      _stockStoreNames = sortedStoreNames;
      _stockCompanyNames = sortedCompanyNames;
      if (!_stockStoreNames.contains(_selectedStockStore)) {
        _selectedStockStore = 'All Stores';
      }
      if (!_stockCompanyNames.contains(_selectedStockCompany)) {
        _selectedStockCompany = 'All Companies';
      }
    });
  }

  _ProductInfo _productInfoFor(String productName) {
    return _productInfoMap[productName] ??
        const _ProductInfo(
            company: 'Unassigned', packing: '', purchasePrice: 0, salePrice: 0);
  }

  int _totalQtyForProduct(String productName) {
    var total = 0;
    for (final storeQty in _storeProductQty.values) {
      total += storeQty[productName] ?? 0;
    }
    return total;
  }

  List<_ProductStockDetailRow> _productRowsFiltered({
    required String store,
    required String company,
  }) {
    final showAllStores = store == 'All Stores';
    final productNames = _productInfoMap.keys.where((name) {
      if (company == 'All Companies') {
        return true;
      }
      return _productInfoFor(name).company == company;
    });

    final rows = productNames.map((name) {
      final info = _productInfoFor(name);
      if (showAllStores) {
        final storeBreakdown = <String, int>{};
        for (final storeName in _stockStoreNames) {
          storeBreakdown[storeName] = _storeProductQty[storeName]?[name] ?? 0;
        }
        return _ProductStockDetailRow(
          productName: name,
          company: info.company,
          packing: info.packing,
          purchasePrice: info.purchasePrice,
          salePrice: info.salePrice,
          quantity: _totalQtyForProduct(name),
          storeQuantities: storeBreakdown,
        );
      }
      return _ProductStockDetailRow(
        productName: name,
        company: info.company,
        packing: info.packing,
        purchasePrice: info.purchasePrice,
        salePrice: info.salePrice,
        quantity: _storeProductQty[store]?[name] ?? 0,
      );
    }).toList()
      ..sort((a, b) => b.quantity.compareTo(a.quantity));
    return rows;
  }

  Future<void> _loadSaleOfProductData() async {
    await _persistenceService.init();
    final saleKey = await _businessContextService.scopedKey('sale_vouchers');
    final saleReturnKey =
        await _businessContextService.scopedKey('sale_return_vouchers');
    final sales = await _persistenceService.loadList<Map<String, dynamic>>(
      saleKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final saleReturns =
        await _persistenceService.loadList<Map<String, dynamic>>(
      saleReturnKey,
      (json) => Map<String, dynamic>.from(json),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _saleVouchersRaw = sales;
      _saleReturnVouchersRaw = saleReturns;
    });
  }

  List<_ProductSaleRow> get _productSaleRows {
    final fromDate = DateTime(
      _saleOfProductFromDate.year,
      _saleOfProductFromDate.month,
      _saleOfProductFromDate.day,
    );
    final toDate = DateTime(
      _saleOfProductToDate.year,
      _saleOfProductToDate.month,
      _saleOfProductToDate.day,
      23,
      59,
      59,
    );

    final qtyTotals = <String, int>{};
    final amountTotals = <String, double>{};
    final discountTotals = <String, double>{};
    final returnQtyTotals = <String, int>{};
    final returnAmountTotals = <String, double>{};

    for (final voucher in _saleVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) {
          continue;
        }
        if (_selectedSaleOfProductCompany != 'All Companies' &&
            _productInfoFor(productName).company !=
                _selectedSaleOfProductCompany) {
          continue;
        }
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;
        final discountAmount = (item['discountAmount'] is num)
            ? (item['discountAmount'] as num).toDouble()
            : double.tryParse((item['discountAmount'] ?? '0').toString()) ?? 0;

        qtyTotals[productName] = (qtyTotals[productName] ?? 0) + qty;
        amountTotals[productName] = (amountTotals[productName] ?? 0) + amount;
        discountTotals[productName] =
            (discountTotals[productName] ?? 0) + discountAmount;
      }
    }

    for (final voucher in _saleReturnVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty ||
            (_selectedSaleOfProductCompany != 'All Companies' &&
                _productInfoFor(productName).company !=
                    _selectedSaleOfProductCompany)) {
          continue;
        }
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;
        returnQtyTotals[productName] =
            (returnQtyTotals[productName] ?? 0) + qty;
        returnAmountTotals[productName] =
            (returnAmountTotals[productName] ?? 0) + amount;
      }
    }

    final productNames = <String>{...qtyTotals.keys, ...returnQtyTotals.keys};
    final rows = productNames.map((productName) {
      final totalQty =
          (qtyTotals[productName] ?? 0) - (returnQtyTotals[productName] ?? 0);
      final totalAmount = amountTotals[productName] ?? 0;
      final totalDiscount = discountTotals[productName] ?? 0;
      final totalReturnAmount = returnAmountTotals[productName] ?? 0;
      return _ProductSaleRow(
        productName: productName,
        company: _productInfoFor(productName).company,
        pricePerUnit: totalQty > 0 ? totalAmount / totalQty : 0,
        totalQty: totalQty,
        totalAmount: totalAmount,
        totalDiscount: totalDiscount,
        totalReturnAmount: totalReturnAmount,
        totalNetAmount: totalAmount - totalDiscount - totalReturnAmount,
      );
    }).toList()
      ..sort((a, b) => b.totalQty.compareTo(a.totalQty));

    return rows;
  }

  Future<void> _loadPurchaseOfProductData() async {
    await _persistenceService.init();
    final purchaseKey =
        await _businessContextService.scopedKey('purchase_vouchers');
    final purchases = await _persistenceService.loadList<Map<String, dynamic>>(
      purchaseKey,
      (json) => Map<String, dynamic>.from(json),
    );

    final accountNames = purchases
        .map((voucher) => (voucher['accountName'] ?? '').toString().trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    if (!mounted) {
      return;
    }

    setState(() {
      _purchaseVouchersRaw = purchases;
      _purchaseOfProductAccountNames = accountNames;
      if (!_purchaseOfProductAccountNames
          .contains(_selectedPurchaseOfProductAccount)) {
        _selectedPurchaseOfProductAccount = 'All Accounts';
      }
    });
  }

  List<_ProductPurchaseRow> get _productPurchaseRows {
    final fromDate = DateTime(
      _purchaseOfProductFromDate.year,
      _purchaseOfProductFromDate.month,
      _purchaseOfProductFromDate.day,
    );
    final toDate = DateTime(
      _purchaseOfProductToDate.year,
      _purchaseOfProductToDate.month,
      _purchaseOfProductToDate.day,
      23,
      59,
      59,
    );

    final qtyTotals = <String, int>{};
    final amountTotals = <String, double>{};

    for (final voucher in _purchaseVouchersRaw) {
      final invoiceNo = (voucher['invoiceNo'] ?? '').toString();
      if (invoiceNo.startsWith('POR-')) {
        continue;
      }
      final isReturn = voucher['isReturn'] == true || invoiceNo.startsWith('PR-');
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final accountName = (voucher['accountName'] ?? '').toString().trim();
      if (_selectedPurchaseOfProductAccount != 'All Accounts' &&
          accountName != _selectedPurchaseOfProductAccount) {
        continue;
      }
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) {
          continue;
        }
        if (_selectedPurchaseOfProductCompany != 'All Companies' &&
            _productInfoFor(productName).company !=
                _selectedPurchaseOfProductCompany) {
          continue;
        }
        final qty = (item['qtyPacks'] is num)
            ? (item['qtyPacks'] as num).toInt()
            : int.tryParse((item['qtyPacks'] ?? '0').toString()) ?? 0;
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;

        final direction = isReturn ? -1 : 1;
        qtyTotals[productName] =
          (qtyTotals[productName] ?? 0) + (qty * direction);
        amountTotals[productName] =
          (amountTotals[productName] ?? 0) + (amount * direction);
      }
    }

    final rows = qtyTotals.keys.map((productName) {
      final totalQty = qtyTotals[productName] ?? 0;
      final totalAmount = amountTotals[productName] ?? 0;
      return _ProductPurchaseRow(
        productName: productName,
        company: _productInfoFor(productName).company,
        pricePerUnit: totalQty > 0 ? totalAmount / totalQty : 0,
        totalQty: totalQty,
        totalAmount: totalAmount,
      );
    }).toList()
      ..sort((a, b) => b.totalQty.compareTo(a.totalQty));

    return rows;
  }

  Future<void> _loadSaleLedgerData() async {
    await _persistenceService.init();
    final accountsKey = await _businessContextService.scopedKey('accounts');
    final accounts = await _persistenceService.loadList<Map<String, dynamic>>(
      accountsKey,
      (json) => Map<String, dynamic>.from(json),
    );

    final sortedAccounts = List<Map<String, dynamic>>.from(accounts)
      ..sort((a, b) => (a['accountName'] ?? '')
          .toString()
          .compareTo((b['accountName'] ?? '').toString()));

    if (!mounted) {
      return;
    }

    setState(() {
      _accountsRaw = sortedAccounts;
      final accountNames =
          sortedAccounts.map((a) => (a['accountName'] ?? '').toString().trim());
      if (_selectedSaleLedgerAccount == null ||
          !accountNames.contains(_selectedSaleLedgerAccount)) {
        _selectedSaleLedgerAccount =
            accountNames.isEmpty ? null : accountNames.first;
      }
    });
  }

  List<_SaleLedgerLineItem> get _saleLedgerLineItems {
    final accountName = _selectedSaleLedgerAccount;
    if (accountName == null || accountName.isEmpty) {
      return const [];
    }

    final fromDate = DateTime(
      _saleLedgerFromDate.year,
      _saleLedgerFromDate.month,
      _saleLedgerFromDate.day,
    );
    final toDate = DateTime(
      _saleLedgerToDate.year,
      _saleLedgerToDate.month,
      _saleLedgerToDate.day,
      23,
      59,
      59,
    );

    final lines = <_SaleLedgerLineItem>[];
    for (final voucher in _saleVouchersRaw) {
      final customerName = (voucher['customerName'] ?? '').toString().trim();
      if (customerName != accountName) {
        continue;
      }
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) {
          continue;
        }
        if (_selectedSaleLedgerCompany != 'All Companies' &&
            _productInfoFor(productName).company !=
                _selectedSaleLedgerCompany) {
          continue;
        }
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;
        final discount = (item['discountAmount'] is num)
            ? (item['discountAmount'] as num).toDouble()
            : double.tryParse((item['discountAmount'] ?? '0').toString()) ?? 0;

        lines.add(
          _SaleLedgerLineItem(
            invoiceNo: invoiceNo,
            date: date,
            productName: productName,
            qty: qty,
            // no bonus tracking exists in the sale item model yet
            bonus: 0,
            amount: amount,
            discount: discount,
            netAmount: (amount - discount).clamp(0, double.infinity),
          ),
        );
      }
    }

    for (final voucher in _saleReturnVouchersRaw) {
      final customerName = (voucher['customerName'] ?? '').toString().trim();
      if (customerName != accountName) {
        continue;
      }
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) {
          continue;
        }
        if (_selectedSaleLedgerCompany != 'All Companies' &&
            _productInfoFor(productName).company !=
                _selectedSaleLedgerCompany) {
          continue;
        }
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;

        // Sale returns reduce what was sold, shown as negative qty/amount.
        lines.add(
          _SaleLedgerLineItem(
            invoiceNo: invoiceNo,
            date: date,
            productName: productName,
            qty: -qty,
            bonus: 0,
            amount: -amount,
            discount: 0,
            netAmount: -amount,
          ),
        );
      }
    }

    lines.sort((a, b) => a.date.compareTo(b.date));
    return lines;
  }

  Future<void> _loadPurchaseLedgerData() async {
    await _persistenceService.init();
    final accountsKey = await _businessContextService.scopedKey('accounts');
    final accounts = await _persistenceService.loadList<Map<String, dynamic>>(
      accountsKey,
      (json) => Map<String, dynamic>.from(json),
    );

    final sortedAccounts = List<Map<String, dynamic>>.from(accounts)
      ..sort((a, b) => (a['accountName'] ?? '')
          .toString()
          .compareTo((b['accountName'] ?? '').toString()));

    if (!mounted) {
      return;
    }

    setState(() {
      _accountsRaw = sortedAccounts;
      final accountNames =
          sortedAccounts.map((a) => (a['accountName'] ?? '').toString().trim());
      if (_selectedPurchaseLedgerAccount == null ||
          !accountNames.contains(_selectedPurchaseLedgerAccount)) {
        _selectedPurchaseLedgerAccount =
            accountNames.isEmpty ? null : accountNames.first;
      }
    });
  }

  List<_PurchaseLedgerLineItem> get _purchaseLedgerLineItems {
    final accountName = _selectedPurchaseLedgerAccount;
    if (accountName == null || accountName.isEmpty) {
      return const [];
    }

    final fromDate = DateTime(
      _purchaseLedgerFromDate.year,
      _purchaseLedgerFromDate.month,
      _purchaseLedgerFromDate.day,
    );
    final toDate = DateTime(
      _purchaseLedgerToDate.year,
      _purchaseLedgerToDate.month,
      _purchaseLedgerToDate.day,
      23,
      59,
      59,
    );

    final lines = <_PurchaseLedgerLineItem>[];
    for (final voucher in _purchaseVouchersRaw) {
      final voucherAccountName =
          (voucher['accountName'] ?? '').toString().trim();
      if (voucherAccountName != accountName) {
        continue;
      }
      final invoiceNo = (voucher['invoiceNo'] ?? '').toString();
      if (invoiceNo.startsWith('POR-')) {
        continue;
      }
      final isReturn = voucher['isReturn'] == true || invoiceNo.startsWith('PR-');
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) {
          continue;
        }
        if (_selectedPurchaseLedgerCompany != 'All Companies' &&
            _productInfoFor(productName).company !=
                _selectedPurchaseLedgerCompany) {
          continue;
        }
        final qty = (item['qtyPacks'] is num)
            ? (item['qtyPacks'] as num).toInt()
            : int.tryParse((item['qtyPacks'] ?? '0').toString()) ?? 0;
        final rate = (item['rate'] is num)
            ? (item['rate'] as num).toDouble()
            : double.tryParse((item['rate'] ?? '0').toString()) ?? 0;
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;

        lines.add(
          _PurchaseLedgerLineItem(
            invoiceNo: invoiceNo,
            date: date,
            productName: productName,
            qty: isReturn ? -qty : qty,
            rate: rate,
            amount: isReturn ? -amount : amount,
          ),
        );
      }
    }

    lines.sort((a, b) => a.date.compareTo(b.date));
    return lines;
  }

  List<String> get _productStatementProductNames {
    final filterByStore = _selectedProductStatementStore != 'All Stores';
    final query = _productStatementQuery.trim().toLowerCase();
    final names = _productInfoMap.keys.where((name) {
      if (filterByStore) {
        final storeQty = _storeProductQty[_selectedProductStatementStore];
        if (storeQty == null || !storeQty.containsKey(name)) {
          return false;
        }
      }
      if (query.isNotEmpty && !name.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList()
      ..sort();
    return names;
  }

  _ProductStatementReport get _productStatementReport {
    final productName = _selectedStatementProduct;
    if (productName == null || productName.isEmpty) {
      return const _ProductStatementReport(openingBalance: 0, entries: []);
    }

    final fromDate = DateTime(
      _productStatementFromDate.year,
      _productStatementFromDate.month,
      _productStatementFromDate.day,
    );
    final toDate = DateTime(
      _productStatementToDate.year,
      _productStatementToDate.month,
      _productStatementToDate.day,
      23,
      59,
      59,
    );
    final filterByStore = _selectedProductStatementStore != 'All Stores';

    final movements = <_ProductStatementEntry>[];
    var openingBalance = 0;

    void addMovement({
      required DateTime date,
      required String type,
      required String invoiceNo,
      required String accountName,
      required String storeName,
      required double rate,
      required int qtyIn,
      required int qtyOut,
    }) {
      if (filterByStore && storeName != _selectedProductStatementStore) {
        return;
      }
      if (date.isBefore(fromDate)) {
        openingBalance += qtyIn - qtyOut;
        return;
      }
      if (date.isAfter(toDate)) {
        return;
      }
      movements.add(
        _ProductStatementEntry(
          date: date,
          type: type,
          invoiceNo: invoiceNo,
          accountName: accountName,
          storeName: storeName,
          rate: rate,
          qtyIn: qtyIn,
          qtyOut: qtyOut,
          balance: 0,
        ),
      );
    }

    for (final voucher in _purchaseVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null) {
        continue;
      }
      final invoiceNo = (voucher['invoiceNo'] ?? '').toString();
      final accountName = (voucher['accountName'] ?? '').toString().trim();
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final name = (item['productName'] ?? '').toString().trim();
        if (name != productName) {
          continue;
        }
        final qty = (item['qtyPacks'] is num)
            ? (item['qtyPacks'] as num).toInt()
            : int.tryParse((item['qtyPacks'] ?? '0').toString()) ?? 0;
        if (qty == 0) {
          continue;
        }
        final rate = (item['rate'] is num)
            ? (item['rate'] as num).toDouble()
            : double.tryParse((item['rate'] ?? '0').toString()) ?? 0;
        addMovement(
          date: date,
          type: 'Purchase',
          invoiceNo: invoiceNo,
          accountName: accountName,
          storeName: (item['storeName'] ?? '').toString().trim(),
          rate: rate,
          qtyIn: qty,
          qtyOut: 0,
        );
      }
    }

    for (final voucher in _saleVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null) {
        continue;
      }
      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final accountName = (voucher['customerName'] ?? '').toString().trim();
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final name = (item['productName'] ?? '').toString().trim();
        if (name != productName) {
          continue;
        }
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        if (qty == 0) {
          continue;
        }
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;
        addMovement(
          date: date,
          type: 'Sale',
          invoiceNo: invoiceNo,
          accountName: accountName,
          storeName: (item['storeName'] ?? '').toString().trim(),
          rate: qty > 0 ? amount / qty : 0,
          qtyIn: 0,
          qtyOut: qty,
        );
      }
    }

    // A return only puts stock back once posted from the Day Book (mirrors
    // _postSaleReturnEntry's deferred behavior / the Stock Report's gating).
    for (final voucher in _saleReturnVouchersRaw) {
      final isPosted = voucher.containsKey('isPosted')
          ? voucher['isPosted'] == true
          : true;
      if (!isPosted) {
        continue;
      }
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null) {
        continue;
      }
      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final accountName = (voucher['customerName'] ?? '').toString().trim();
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final name = (item['productName'] ?? '').toString().trim();
        if (name != productName) {
          continue;
        }
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        if (qty == 0) {
          continue;
        }
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;
        addMovement(
          date: date,
          type: 'Sale Return',
          invoiceNo: invoiceNo,
          accountName: accountName,
          storeName: (item['storeName'] ?? '').toString().trim(),
          rate: qty > 0 ? amount / qty : 0,
          qtyIn: qty,
          qtyOut: 0,
        );
      }
    }

    movements.sort((a, b) => a.date.compareTo(b.date));

    var runningBalance = openingBalance;
    final entries = movements.map((movement) {
      runningBalance += movement.qtyIn - movement.qtyOut;
      return _ProductStatementEntry(
        date: movement.date,
        type: movement.type,
        invoiceNo: movement.invoiceNo,
        accountName: movement.accountName,
        storeName: movement.storeName,
        rate: movement.rate,
        qtyIn: movement.qtyIn,
        qtyOut: movement.qtyOut,
        balance: runningBalance,
      );
    }).toList();

    return _ProductStatementReport(
      openingBalance: openingBalance,
      entries: entries,
    );
  }

  List<_ProfitReportRow> get _profitReportRows {
    final fromDate = DateTime(
      _profitReportFromDate.year,
      _profitReportFromDate.month,
      _profitReportFromDate.day,
    );
    final toDate = DateTime(
      _profitReportToDate.year,
      _profitReportToDate.month,
      _profitReportToDate.day,
      23,
      59,
      59,
    );

    final rows = <_ProfitReportRow>[];
    for (final voucher in _saleVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) {
          continue;
        }
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) {
          continue;
        }
        final info = _productInfoFor(productName);
        if (_selectedProfitReportCompany != 'All Companies' &&
            info.company != _selectedProfitReportCompany) {
          continue;
        }
        final qty = (item['qty'] is num)
            ? (item['qty'] as num).toInt()
            : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
        final rate = (item['rate'] is num)
            ? (item['rate'] as num).toDouble()
            : double.tryParse((item['rate'] ?? '0').toString()) ?? 0;
        final amount = (item['amount'] is num)
            ? (item['amount'] as num).toDouble()
            : double.tryParse((item['amount'] ?? '0').toString()) ?? 0;
        final discount = (item['discountAmount'] is num)
            ? (item['discountAmount'] as num).toDouble()
            : double.tryParse((item['discountAmount'] ?? '0').toString()) ?? 0;
        final totalCost = info.purchasePrice * qty;

        rows.add(
          _ProfitReportRow(
            date: date,
            invoiceNo: invoiceNo,
            productName: productName,
            company: info.company,
            pricePerUnit: rate,
            qty: qty,
            amount: amount,
            discount: discount,
            costPerUnit: info.purchasePrice,
            totalCost: totalCost,
            profit: amount - discount - totalCost,
          ),
        );
      }
    }

    rows.sort((a, b) => a.date.compareTo(b.date));
    return rows;
  }

  Future<void> _loadDayBookData() async {
    final saleKey = await _businessContextService.scopedKey('sale_vouchers');
    final purchaseKey =
        await _businessContextService.scopedKey('purchase_vouchers');
    final voucherKey = await _businessContextService.scopedKey('vouchers');
    final saleReturnKey =
        await _businessContextService.scopedKey('sale_return_vouchers');

    final saleList = await _persistenceService.loadList<Map<String, dynamic>>(
      saleKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final purchaseList =
        await _persistenceService.loadList<Map<String, dynamic>>(
      purchaseKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final voucherList =
        await _persistenceService.loadList<Map<String, dynamic>>(
      voucherKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final saleReturnList =
        await _persistenceService.loadList<Map<String, dynamic>>(
      saleReturnKey,
      (json) => Map<String, dynamic>.from(json),
    );

    final rows = <_DayBookRow>[];
    for (final item in saleList) {
      final rawItems = item['items'];
      double total = 0;
      if (rawItems is List) {
        for (final entry in rawItems) {
          if (entry is Map) {
            total += _toDouble(entry['amount']);
          }
        }
      }
      final discount = _toDouble(item['discount']);
      final customerName = (item['customerName'] ?? '').toString();
      final isPosted = item['isPosted'] == true;
      rows.add(
        _DayBookRow(
          id: (item['id'] ?? item['voucherNo'] ?? '').toString(),
          invoiceNo: (item['voucherNo'] ?? '').toString(),
          date: DateTime.tryParse((item['date'] ?? '').toString()) ??
              DateTime.now(),
          customerName: customerName,
          address: (item['address'] ?? '').toString(),
          city: (item['city'] ?? '').toString(),
          amount: total,
          discount: discount,
          netAmount: (total - discount).clamp(0, double.infinity),
          type: 'sale',
          posted: isPosted ? 'Yes' : 'No',
        ),
      );
    }

    for (final item in saleReturnList) {
      final rawItems = item['items'];
      double total = 0;
      if (rawItems is List) {
        for (final entry in rawItems) {
          if (entry is Map) {
            total += _toDouble(entry['amount']);
          }
        }
      }
      // Returns saved before posting existed already had their stock applied
      // at save time, so treat a missing isPosted flag as posted.
      final isPosted = item.containsKey('isPosted')
          ? item['isPosted'] == true
          : true;
      rows.add(
        _DayBookRow(
          id: (item['id'] ?? item['voucherNo'] ?? '').toString(),
          invoiceNo: (item['voucherNo'] ?? '').toString(),
          date: DateTime.tryParse((item['date'] ?? '').toString()) ??
              DateTime.now(),
          customerName: (item['customerName'] ?? '').toString(),
          address: (item['address'] ?? '').toString(),
          city: (item['city'] ?? '').toString(),
          amount: total,
          discount: 0,
          netAmount: total,
          type: 'saleReturn',
          posted: isPosted ? 'Yes' : 'No',
        ),
      );
    }

    for (final item in purchaseList) {
      final invoiceNo = (item['invoiceNo'] ?? '').toString();
      if (invoiceNo.startsWith('POR-')) {
        continue;
      }
      final total = _toDouble(item['totalAmount']);
      final discount = _toDouble(item['discount']);
      final customerName = (item['accountName'] ?? '').toString();
      final isPosted = item['isPosted'] == true;
      rows.add(
        _DayBookRow(
          id: (item['id'] ?? item['invoiceNo'] ?? '').toString(),
          invoiceNo: invoiceNo,
          date: DateTime.tryParse((item['date'] ?? '').toString()) ??
              DateTime.now(),
          customerName: customerName,
          address: (item['address'] ?? '').toString(),
          city: '',
          amount: total,
          discount: discount,
          netAmount: (total - discount).clamp(0, double.infinity),
          type: 'purchase',
          posted: isPosted ? 'Yes' : 'No',
        ),
      );
    }

    for (final item in voucherList) {
      final amount = _toDouble(item['amountReceived']);
      final customerName = (item['customerName'] ?? '').toString();
      final isPosted = item['isPosted'] == true;
      rows.add(
        _DayBookRow(
          id: (item['id'] ?? item['voucherNo'] ?? '').toString(),
          invoiceNo: (item['voucherNo'] ?? '').toString(),
          date: DateTime.tryParse((item['date'] ?? '').toString()) ??
              DateTime.now(),
          customerName: customerName,
          address: (item['address'] ?? '').toString(),
          city: (item['city'] ?? '').toString(),
          amount: amount,
          discount: 0,
          netAmount: amount,
          type: 'vouchers',
          posted: isPosted ? 'Yes' : 'No',
        ),
      );
    }

    final accounts = rows
        .map((row) => row.customerName.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    if (!mounted) {
      return;
    }

    setState(() {
      _dayBookRows = rows;
      _dayBookAccountOptions = ['Select Item...', ...accounts];
      if (!_dayBookAccountOptions.contains(_selectedDayBookAccount)) {
        _selectedDayBookAccount = 'Select Item...';
      }
    });
  }

  Future<void> _loadCashBookData() async {
    final voucherKey = await _businessContextService.scopedKey('vouchers');
    final closuresKey =
        await _businessContextService.scopedKey('cash_book_closures');
    final vouchers = await _persistenceService.loadList<Map<String, dynamic>>(
      voucherKey,
      (json) => Map<String, dynamic>.from(json),
    );
    final closures = await _persistenceService.loadList<Map<String, dynamic>>(
      closuresKey,
      (json) => Map<String, dynamic>.from(json),
    );
    closures.sort((a, b) =>
        (a['date'] ?? '').toString().compareTo((b['date'] ?? '').toString()));

    if (!mounted) {
      return;
    }

    setState(() {
      _cashVouchersRaw = vouchers;
      _cashBookClosures = closures;
    });
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  // The Cash Book only ever shows the current open business day; once closed
  // via "Close Day" it can't be reopened and the next day starts fresh.
  DateTime get _cashBookActiveDate {
    if (_cashBookClosures.isEmpty) {
      return _dateOnly(DateTime.now());
    }
    final lastClosedDate =
        DateTime.tryParse((_cashBookClosures.last['date'] ?? '').toString()) ??
            _dateOnly(DateTime.now());
    return _dateOnly(lastClosedDate).add(const Duration(days: 1));
  }

  double get _cashBookOpeningBalance {
    if (_cashBookClosures.isEmpty) {
      return 0;
    }
    return _toDouble(_cashBookClosures.last['closingBalance']);
  }

  // Voucher type (Cash Receipt/Cash Paid/Journal) is derived from the
  // voucherNo prefix (CR-/CP-/JV-). Journal vouchers are shown for visibility
  // only — they don't move actual cash so they don't affect cashIn/cashOut/balance.
  _CashBookReport get _cashBookReport {
    final activeDate = _cashBookActiveDate;
    final openingBalance = _cashBookOpeningBalance;

    final entries = <_CashBookEntry>[];

    bool isSameDay(DateTime date) =>
        date.year == activeDate.year &&
        date.month == activeDate.month &&
        date.day == activeDate.day;

    for (final sale in _saleVouchersRaw) {
      final cashReceived = _toDouble(sale['cashReceived']);
      if (cashReceived <= 0) {
        continue;
      }
      final date = DateTime.tryParse((sale['date'] ?? '').toString());
      if (date == null || !isSameDay(date)) {
        continue;
      }
      entries.add(
        _CashBookEntry(
          date: date,
          type: 'Cash Received',
          refNo: (sale['voucherNo'] ?? '').toString(),
          particulars: (sale['customerName'] ?? '').toString(),
          cashIn: cashReceived,
          cashOut: 0,
          balance: 0,
        ),
      );
    }

    for (final purchase in _purchaseVouchersRaw) {
      final cashPaid = _toDouble(purchase['cashPaid']);
      if (cashPaid <= 0) {
        continue;
      }
      final date = DateTime.tryParse((purchase['date'] ?? '').toString());
      if (date == null || !isSameDay(date)) {
        continue;
      }
      entries.add(
        _CashBookEntry(
          date: date,
          type: 'Cash Paid',
          refNo: (purchase['invoiceNo'] ?? '').toString(),
          particulars: (purchase['accountName'] ?? '').toString(),
          cashIn: 0,
          cashOut: cashPaid,
          balance: 0,
        ),
      );
    }

    for (final voucher in _cashVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || !isSameDay(date)) {
        continue;
      }
      final amount = _toDouble(voucher['amountReceived']);
      if (amount <= 0) {
        continue;
      }
      // Voucher type isn't stored explicitly; it's encoded as a voucherNo
      // prefix by vouchers_page.dart's _voucherPrefix (CR/CP/JV).
      final voucherNo = (voucher['voucherNo'] ?? '').toString();
      final normalizedNo = voucherNo.trim().toUpperCase();
      final isJournal = normalizedNo.startsWith('JV-');
      final isCashPaid = normalizedNo.startsWith('CP-');
      entries.add(
        _CashBookEntry(
          date: date,
          type: isJournal
              ? 'Journal'
              : (isCashPaid ? 'Cash Paid' : 'Cash Received'),
          refNo: voucherNo,
          particulars: (voucher['customerName'] ?? '').toString(),
          cashIn: (!isJournal && !isCashPaid) ? amount : 0,
          cashOut: isCashPaid ? amount : 0,
          journalAmount: isJournal ? amount : 0,
          balance: 0,
        ),
      );
    }

    entries.sort((a, b) => a.date.compareTo(b.date));

    var running = openingBalance;
    final result = <_CashBookEntry>[];
    for (final entry in entries) {
      running += entry.cashIn - entry.cashOut;
      result.add(
        _CashBookEntry(
          date: entry.date,
          type: entry.type,
          refNo: entry.refNo,
          particulars: entry.particulars,
          cashIn: entry.cashIn,
          cashOut: entry.cashOut,
          journalAmount: entry.journalAmount,
          balance: running,
        ),
      );
    }

    return _CashBookReport(
        date: activeDate, openingBalance: openingBalance, entries: result);
  }

  Future<void> _closeCashBookDay() async {
    final report = _cashBookReport;
    final totalCashIn =
        report.entries.fold<double>(0, (sum, e) => sum + e.cashIn);
    final totalCashOut =
        report.entries.fold<double>(0, (sum, e) => sum + e.cashOut);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Close Day'),
        content: Text(
          'Close ${_formatDate(report.date)} with closing balance '
          '${report.closingBalance.toStringAsFixed(2)}?\n\n'
          'This day cannot be reopened. The next business day will start '
          'with this amount as its opening balance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Close Day'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final closuresKey =
        await _businessContextService.scopedKey('cash_book_closures');
    final closures = [
      ..._cashBookClosures,
      {
        'date': _formatIsoDate(report.date),
        'openingBalance': report.openingBalance,
        'closingBalance': report.closingBalance,
        'totalCashIn': totalCashIn,
        'totalCashOut': totalCashOut,
        'closedAt': DateTime.now().toIso8601String(),
        'closedBy': AuthService().currentUser?.username ?? 'Unknown',
      },
    ];

    await _persistenceService.saveList<Map<String, dynamic>>(
      closuresKey,
      closures,
      (entry) => entry,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _cashBookClosures = closures;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Day closed. Cash Book moved to ${_formatDate(_cashBookActiveDate)}.',
        ),
      ),
    );
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool _matchesDayBookFilters(_DayBookRow row) {
    if (row.posted == 'Yes') {
      return false;
    }
    if (_selectedDayBookAccount != 'Select Item...' &&
        row.customerName != _selectedDayBookAccount) {
      return false;
    }
    if (row.date.isBefore(
      DateTime(
        _dayBookFromDate.year,
        _dayBookFromDate.month,
        _dayBookFromDate.day,
      ),
    )) {
      return false;
    }
    if (row.date.isAfter(
      DateTime(
        _dayBookToDate.year,
        _dayBookToDate.month,
        _dayBookToDate.day,
        23,
        59,
        59,
        999,
      ),
    )) {
      return false;
    }
    return true;
  }

  List<_DayBookRow> get _filteredDayBookRows {
    // Sale returns are listed inside the sale section of the day book.
    final rows = _dayBookRows
        .where((row) => _selectedDayBookEntry == 'sale'
            ? (row.type == 'sale' || row.type == 'saleReturn')
            : row.type == _selectedDayBookEntry)
        .where(_matchesDayBookFilters)
        .toList();

    rows.sort((a, b) => b.date.compareTo(a.date));
    return rows;
  }

  Future<void> _handleDayBookAction(String action, _DayBookRow row) async {
    switch (action) {
      case 'edit':
        await _openDayBookEdit(row);
        break;
      case 'post':
        if (row.type == 'sale') {
          await _postSaleEntry(row.invoiceNo);
        } else if (row.type == 'saleReturn') {
          await _postSaleReturnEntry(row.invoiceNo);
        } else if (row.type == 'purchase') {
          await _postPurchaseEntry(row.invoiceNo);
        } else {
          await _postVoucherEntry(row.invoiceNo);
        }
        await _loadDayBookData();
        break;
      case 'print':
        await _printDayBookRow(row);
        break;
      case 'pdf':
        await _saveDayBookPdf(row);
        break;
      case 'share':
        await _shareDayBookPdf(row);
        break;
      case 'delete':
        await _deleteDayBookRow(row);
        break;
    }
  }

  Future<void> _openDayBookEdit(_DayBookRow row) async {
    if (row.type == 'sale') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SalePage(initialMode: SaleWindowMode.history),
        ),
      );
    } else if (row.type == 'purchase') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const PurchasePage(initialMode: PurchaseFormMode.history),
        ),
      );
    } else if (row.type == 'saleReturn') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SaleReturnPage(),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const VouchersPage(initialSubmenu: VoucherSubmenu.voucherList),
        ),
      );
    }
  }

  Future<void> _deleteDayBookRow(_DayBookRow row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Delete ${row.invoiceNo}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    final key = await _businessContextService.scopedKey(
      row.type == 'sale'
          ? 'sale_vouchers'
          : row.type == 'saleReturn'
              ? 'sale_return_vouchers'
              : row.type == 'purchase'
                  ? 'purchase_vouchers'
                  : 'vouchers',
    );
    final entries = await _persistenceService.loadList<Map<String, dynamic>>(
      key,
      (json) => Map<String, dynamic>.from(json),
    );
    final nextEntries = entries.where((entry) {
      final number = (entry[row.type == 'sale' ? 'voucherNo' : 'invoiceNo'] ??
              entry['voucherNo'] ??
              '')
          .toString();
      return number != row.invoiceNo;
    }).toList();
    await _persistenceService.saveList<Map<String, dynamic>>(
      key,
      nextEntries,
      (entry) => entry,
    );
    await _loadDayBookData();
  }

  pw.Document _dayBookPdf(_DayBookRow row) {
    final document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Day Book Entry',
                style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 18),
            pw.Text('Invoice No: ${row.invoiceNo}'),
            pw.Text('Date: ${_formatDate(row.date)}'),
            pw.Text('Type: ${row.typeLabel}'),
            pw.Text('Account: ${row.customerName}'),
            pw.Text('Address: ${row.address}'),
            pw.Text('City: ${row.city}'),
            pw.SizedBox(height: 18),
            pw.Table.fromTextArray(
              headers: const ['Amount', 'Discount', 'Net Amount', 'Status'],
              data: [
                [
                  row.amount.toStringAsFixed(2),
                  row.discount.toStringAsFixed(2),
                  row.netAmount.toStringAsFixed(2),
                  row.posted,
                ],
              ],
            ),
          ],
        ),
      ),
    );
    return document;
  }

  Future<void> _printDayBookRow(_DayBookRow row) async {
    final bytes = await _dayBookPdf(row).save();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  Future<void> _saveDayBookPdf(_DayBookRow row) async {
    final bytes = await _dayBookPdf(row).save();
    await FilePicker.saveFile(
      dialogTitle: 'Save Day Book PDF',
      fileName: '${row.invoiceNo}_day_book.pdf',
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: bytes,
    );
  }

  Future<void> _shareDayBookPdf(_DayBookRow row) async {
    final bytes = await _dayBookPdf(row).save();
    await Printing.sharePdf(bytes: bytes, filename: '${row.invoiceNo}.pdf');
  }

  Future<void> _postAllVisibleEntries() async {
    // Post every unposted entry across all types (not just the selected tab)
    // so switching tabs isn't required to fully post the day book.
    final rows = _dayBookRows
        .where(_matchesDayBookFilters)
        .where((row) => row.posted != 'Yes')
        .toList();
    if (rows.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('No unposted entries available to post.')),
        );
      }
      return;
    }

    for (final row in rows) {
      switch (row.type) {
        case 'sale':
          await _postSaleEntry(row.invoiceNo);
          break;
        case 'saleReturn':
          await _postSaleReturnEntry(row.invoiceNo);
          break;
        case 'purchase':
          await _postPurchaseEntry(row.invoiceNo);
          break;
        case 'vouchers':
          await _postVoucherEntry(row.invoiceNo);
          break;
      }
    }

    await _loadDayBookData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Posted ${rows.length} entries across all types.')),
      );
    }
  }

  // Runs [action] only after every previously queued posting operation has
  // finished, so concurrent Post taps can't read-then-overwrite each other.
  Future<T> _runExclusive<T>(Future<T> Function() action) {
    final result = _postingChain.then((_) => action());
    _postingChain = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _postSaleEntry(String voucherNo) {
    return _runExclusive(() => _postSaleEntryImpl(voucherNo));
  }

  Future<void> _postSaleEntryImpl(String voucherNo) async {
    final saleKey = await _businessContextService.scopedKey('sale_vouchers');
    final sales = await _persistenceService.loadList<Map<String, dynamic>>(
      saleKey,
      (json) => Map<String, dynamic>.from(json),
    );
    var updated = false;
    final itemsToApply = <MapEntry<String, int>>[];
    final nextSales = sales.map((entry) {
      final currentNo = (entry['voucherNo'] ?? '').toString();
      if (currentNo != voucherNo) {
        return entry;
      }
      if (entry['isPosted'] == true) {
        return entry;
      }
      final rawItems = entry['items'];
      if (rawItems is List) {
        for (final item in rawItems) {
          if (item is Map) {
            final productName = (item['productName'] ?? '').toString();
            final qty = (item['qty'] is num)
                ? (item['qty'] as num).toInt()
                : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
            if (productName.isNotEmpty && qty > 0) {
              itemsToApply.add(MapEntry(productName, -qty));
            }
          }
        }
      }
      entry['isPosted'] = true;
      updated = true;
      return entry;
    }).toList();

    if (updated) {
      for (final item in itemsToApply) {
        await _businessContextService.updateProductStock(
          productName: item.key,
          qtyDelta: item.value,
        );
      }
      await _persistenceService.saveList<Map<String, dynamic>>(
        saleKey,
        nextSales,
        (entry) => entry,
      );
    }
  }

  Future<void> _postSaleReturnEntry(String voucherNo) {
    return _runExclusive(() => _postSaleReturnEntryImpl(voucherNo));
  }

  Future<void> _postSaleReturnEntryImpl(String voucherNo) async {
    final returnKey =
        await _businessContextService.scopedKey('sale_return_vouchers');
    final returns = await _persistenceService.loadList<Map<String, dynamic>>(
      returnKey,
      (json) => Map<String, dynamic>.from(json),
    );
    var updated = false;
    final itemsToApply = <MapEntry<String, int>>[];
    final nextReturns = returns.map((entry) {
      final currentNo = (entry['voucherNo'] ?? '').toString();
      if (currentNo != voucherNo) {
        return entry;
      }
      if (entry['isPosted'] == true) {
        return entry;
      }
      // Posting a sale return puts the returned stock back on the shelf.
      final rawItems = entry['items'];
      if (rawItems is List) {
        for (final item in rawItems) {
          if (item is Map) {
            final productName = (item['productName'] ?? '').toString();
            final qty = (item['qty'] is num)
                ? (item['qty'] as num).toInt()
                : int.tryParse((item['qty'] ?? '0').toString()) ?? 0;
            if (productName.isNotEmpty && qty > 0) {
              itemsToApply.add(MapEntry(productName, qty));
            }
          }
        }
      }
      entry['isPosted'] = true;
      updated = true;
      return entry;
    }).toList();

    if (updated) {
      for (final item in itemsToApply) {
        await _businessContextService.updateProductStock(
          productName: item.key,
          qtyDelta: item.value,
        );
      }
      await _persistenceService.saveList<Map<String, dynamic>>(
        returnKey,
        nextReturns,
        (entry) => entry,
      );
    }
  }

  Future<void> _postPurchaseEntry(String invoiceNo) {
    return _runExclusive(() => _postPurchaseEntryImpl(invoiceNo));
  }

  Future<void> _postPurchaseEntryImpl(String invoiceNo) async {
    final purchaseKey =
        await _businessContextService.scopedKey('purchase_vouchers');
    final purchases = await _persistenceService.loadList<Map<String, dynamic>>(
      purchaseKey,
      (json) => Map<String, dynamic>.from(json),
    );
    var updated = false;
    final itemsToApply = <MapEntry<String, int>>[];
    final nextPurchases = purchases.map((entry) {
      final currentNo = (entry['invoiceNo'] ?? '').toString();
      if (currentNo != invoiceNo) {
        return entry;
      }
      if (currentNo.startsWith('POR-')) {
        return entry;
      }
      if (entry['isPosted'] == true) {
        return entry;
      }
      final isReturn = entry['isReturn'] == true || currentNo.startsWith('PR-');
      final rawItems = entry['items'];
      if (rawItems is List) {
        for (final item in rawItems) {
          if (item is Map) {
            final productName = (item['productName'] ?? '').toString();
            final qty = (item['qtyPacks'] is num)
                ? (item['qtyPacks'] as num).toInt()
                : int.tryParse((item['qtyPacks'] ?? '0').toString()) ?? 0;
            if (productName.isNotEmpty && qty > 0) {
              itemsToApply.add(MapEntry(productName, isReturn ? -qty : qty));
            }
          }
        }
      }
      entry['isPosted'] = true;
      updated = true;
      return entry;
    }).toList();

    if (updated) {
      for (final item in itemsToApply) {
        await _businessContextService.updateProductStock(
          productName: item.key,
          qtyDelta: item.value,
        );
      }
      await _persistenceService.saveList<Map<String, dynamic>>(
        purchaseKey,
        nextPurchases,
        (entry) => entry,
      );
    }
  }

  Future<void> _postVoucherEntry(String voucherNo) {
    return _runExclusive(() => _postVoucherEntryImpl(voucherNo));
  }

  Future<void> _postVoucherEntryImpl(String voucherNo) async {
    final vouchersKey = await _businessContextService.scopedKey('vouchers');
    final vouchers = await _persistenceService.loadList<Map<String, dynamic>>(
      vouchersKey,
      (json) => Map<String, dynamic>.from(json),
    );
    var updated = false;
    final nextVouchers = vouchers.map((entry) {
      if ((entry['voucherNo'] ?? '').toString() != voucherNo) {
        return entry;
      }
      entry['isPosted'] = true;
      updated = true;
      return entry;
    }).toList();

    if (updated) {
      await _persistenceService.saveList<Map<String, dynamic>>(
        vouchersKey,
        nextVouchers,
        (entry) => entry,
      );
    }
  }

  Future<void> _pickDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _dayBookFromDate : _dayBookToDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _dayBookFromDate = picked;
      } else {
        _dayBookToDate = picked;
      }
    });
  }

  Future<void> _pickSaleOfProductDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _saleOfProductFromDate : _saleOfProductToDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _saleOfProductFromDate = picked;
      } else {
        _saleOfProductToDate = picked;
      }
    });
  }

  Future<void> _pickPurchaseOfProductDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          isFromDate ? _purchaseOfProductFromDate : _purchaseOfProductToDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _purchaseOfProductFromDate = picked;
      } else {
        _purchaseOfProductToDate = picked;
      }
    });
  }

  Future<void> _pickSaleLedgerDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _saleLedgerFromDate : _saleLedgerToDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _saleLedgerFromDate = picked;
      } else {
        _saleLedgerToDate = picked;
      }
    });
  }

  Future<void> _pickPurchaseLedgerDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _purchaseLedgerFromDate : _purchaseLedgerToDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _purchaseLedgerFromDate = picked;
      } else {
        _purchaseLedgerToDate = picked;
      }
    });
  }

  Future<void> _pickProfitReportDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _profitReportFromDate : _profitReportToDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _profitReportFromDate = picked;
      } else {
        _profitReportToDate = picked;
      }
    });
  }

  Future<void> _pickProductStatementDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          isFromDate ? _productStatementFromDate : _productStatementToDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _productStatementFromDate = picked;
      } else {
        _productStatementToDate = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          MenuHeader(section: MenuSection.reports),
          if (_selectedSubmenu == ReportSubmenu.dayBook)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildDayBookForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.cashBook)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildCashBookForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.stockReport)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildStockReportForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.saleOfProduct)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildSaleOfProductForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.purchaseOfProduct)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildPurchaseOfProductForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.saleLedger)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildSaleLedgerForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.purchaseLedger)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildPurchaseLedgerForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.profitReport)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildProfitReportForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.productStatement)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildProductStatementForm(),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final report in _reports) ...[
                    Card(
                      color: _selectedSubmenu == report.submenu
                          ? const Color(0xffe0f2fe)
                          : null,
                      child: ListTile(
                        leading: Icon(report.icon),
                        title: Text(report.title),
                        subtitle: Text(report.subtitle),
                        trailing: const Icon(Icons.arrow_forward),
                        selected: _selectedSubmenu == report.submenu,
                        onTap: () {
                          setState(() {
                            _selectedSubmenu = report.submenu;
                          });
                          widget.onSubmenuChanged?.call(report.submenu);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStockReportForm() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Current Stock Report',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedStockStore,
                  decoration: const InputDecoration(
                    labelText: 'Select Store',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Stores', ..._stockStoreNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedStockStore = value;
                    });
                  },
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedStockCompany,
                  decoration: const InputDecoration(
                    labelText: 'Select Company',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Companies', ..._stockCompanyNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedStockCompany = value;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openStockReportPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print Preview'),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _exportStockReportExcel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1f9d55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.grid_on, size: 18),
                  label: const Text('Export Excel'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildStockReportTable(),
        ],
      ),
    );
  }

  _StockReportExportData _currentStockReportData() {
    if (_selectedStockStore == 'All Stores' &&
        _selectedStockCompany == 'All Companies') {
      return _StockReportExportData(
        title: 'Stock Report - Store Wise Summary',
        headers: const ['Store', 'Total Units', 'Products', 'Status'],
        rows: _storeStockRows
            .map((row) => [
                  row.name,
                  row.totalUnits.toString(),
                  row.productCount.toString(),
                  row.status,
                ])
            .toList(),
      );
    }

    final showStoreBreakdown = _selectedStockStore == 'All Stores';
    final detailRows = _productRowsFiltered(
      store: _selectedStockStore,
      company: _selectedStockCompany,
    );

    final headers = <String>[
      'Product',
      'Company',
      'Packing',
      'Purchase Price',
      'Sale Price'
    ];
    if (showStoreBreakdown) {
      headers.addAll(_stockStoreNames);
    }
    headers.add(showStoreBreakdown ? 'Total Stock' : 'Current Stock');
    headers.add('Status');

    final rows = detailRows.map((row) {
      final cells = <String>[
        row.productName,
        row.company,
        row.packing,
        row.purchasePrice.toStringAsFixed(2),
        row.salePrice.toStringAsFixed(2),
      ];
      if (showStoreBreakdown) {
        for (final storeName in _stockStoreNames) {
          cells.add((row.storeQuantities[storeName] ?? 0).toString());
        }
      }
      cells.add(row.quantity.toString());
      cells.add(row.status);
      return cells;
    }).toList();

    final titleParts = <String>[];
    if (_selectedStockStore != 'All Stores') {
      titleParts.add('Store: $_selectedStockStore');
    }
    if (_selectedStockCompany != 'All Companies') {
      titleParts.add('Company: $_selectedStockCompany');
    }
    final title =
        'Stock Report${titleParts.isEmpty ? '' : ' - ${titleParts.join(', ')}'}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openStockReportPrintPreview() {
    final data = _currentStockReportData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  Future<void> _exportStockReportExcel() async {
    final data = _currentStockReportData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    final bytes = _buildStockReportExcelBytes(
      title: data.title,
      headers: data.headers,
      rows: data.rows,
      printedBy: printedBy,
      generatedAt: generatedAt,
    );

    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Stock Report',
      fileName: 'stock_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedUri == null) {
      return;
    }

    try {
      final savedPath = savedUri.toFilePath();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stock report exported to $savedPath')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export stock report: $e')),
      );
    }
  }

  _StockReportExportData _currentSaleOfProductData() {
    const headers = [
      'Product',
      'Company',
      'Price/Unit',
      'Total Qty',
      'Total Amount',
      'Total Discount',
      'Sale Return',
      'Total Net Amount',
    ];
    final productRows = _productSaleRows;
    final rows = productRows
        .map((row) => [
              row.productName,
              row.company,
              row.pricePerUnit.toStringAsFixed(2),
              row.totalQty.toString(),
              row.totalAmount.toStringAsFixed(2),
              row.totalDiscount.toStringAsFixed(2),
              row.totalReturnAmount.toStringAsFixed(2),
              row.totalNetAmount.toStringAsFixed(2),
            ])
        .toList();

    if (productRows.isNotEmpty) {
      rows.add([
        'Grand Total',
        '',
        '',
        productRows.fold<int>(0, (sum, row) => sum + row.totalQty).toString(),
        productRows
            .fold<double>(0, (sum, row) => sum + row.totalAmount)
            .toStringAsFixed(2),
        productRows
            .fold<double>(0, (sum, row) => sum + row.totalDiscount)
            .toStringAsFixed(2),
        productRows
            .fold<double>(0, (sum, row) => sum + row.totalReturnAmount)
            .toStringAsFixed(2),
        productRows
            .fold<double>(0, (sum, row) => sum + row.totalNetAmount)
            .toStringAsFixed(2),
      ]);
    }

    final titleParts = <String>[];
    if (_selectedSaleOfProductCompany != 'All Companies') {
      titleParts.add('Company: $_selectedSaleOfProductCompany');
    }
    titleParts.add(
        '${_formatDate(_saleOfProductFromDate)} to ${_formatDate(_saleOfProductToDate)}');
    final title = 'Product Sale Report - ${titleParts.join(', ')}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openSaleOfProductPrintPreview() {
    final data = _currentSaleOfProductData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  Future<void> _exportSaleOfProductExcel() async {
    final data = _currentSaleOfProductData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    final bytes = _buildStockReportExcelBytes(
      title: data.title,
      headers: data.headers,
      rows: data.rows,
      printedBy: printedBy,
      generatedAt: generatedAt,
    );

    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Product Sale Report',
      fileName: 'product_sale_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedUri == null) {
      return;
    }

    try {
      final savedPath = savedUri.toFilePath();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product sale report exported to $savedPath')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export product sale report: $e')),
      );
    }
  }

  _StockReportExportData _currentProductStatementData() {
    const headers = [
      'Date',
      'Type',
      'Invoice No',
      'Account',
      'Store',
      'Rate',
      'Qty In',
      'Qty Out',
      'Balance',
    ];
    final report = _productStatementReport;
    final rows = <List<String>>[
      [
        '',
        'Opening Balance',
        '',
        '',
        '',
        '',
        '',
        '',
        report.openingBalance.toString()
      ],
    ];

    rows.addAll(
      report.entries.map(
        (entry) => [
          _formatDate(entry.date),
          entry.type,
          entry.invoiceNo,
          entry.accountName,
          entry.storeName,
          entry.rate.toStringAsFixed(2),
          entry.qtyIn == 0 ? '' : entry.qtyIn.toString(),
          entry.qtyOut == 0 ? '' : entry.qtyOut.toString(),
          entry.balance.toString(),
        ],
      ),
    );

    final totalIn =
        report.entries.fold<int>(0, (sum, entry) => sum + entry.qtyIn);
    final totalOut =
        report.entries.fold<int>(0, (sum, entry) => sum + entry.qtyOut);
    rows.add([
      '',
      'Closing Balance',
      '',
      '',
      '',
      '',
      totalIn.toString(),
      totalOut.toString(),
      (report.openingBalance + totalIn - totalOut).toString(),
    ]);

    final titleParts = <String>[
      'Product: ${_selectedStatementProduct ?? 'None'}'
    ];
    if (_selectedProductStatementStore != 'All Stores') {
      titleParts.add('Store: $_selectedProductStatementStore');
    }
    titleParts.add(
      '${_formatDate(_productStatementFromDate)} to ${_formatDate(_productStatementToDate)}',
    );
    final title = 'Product Statement - ${titleParts.join(', ')}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openProductStatementPrintPreview() {
    final data = _currentProductStatementData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  Future<void> _exportProductStatementExcel() async {
    final data = _currentProductStatementData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    final bytes = _buildStockReportExcelBytes(
      title: data.title,
      headers: data.headers,
      rows: data.rows,
      printedBy: printedBy,
      generatedAt: generatedAt,
    );

    final productSlug = (_selectedStatementProduct ?? 'product')
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .toLowerCase();
    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Product Statement',
      fileName: 'product_statement_$productSlug.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedUri == null) {
      return;
    }

    try {
      final savedPath = savedUri.toFilePath();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product statement exported to $savedPath')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export product statement: $e')),
      );
    }
  }

  _StockReportExportData _currentPurchaseOfProductData() {
    const headers = [
      'Product',
      'Company',
      'Price/Unit',
      'Total Qty',
      'Total Amount'
    ];
    final productRows = _productPurchaseRows;
    final rows = productRows
        .map((row) => [
              row.productName,
              row.company,
              row.pricePerUnit.toStringAsFixed(2),
              row.totalQty.toString(),
              row.totalAmount.toStringAsFixed(2),
            ])
        .toList();

    if (productRows.isNotEmpty) {
      rows.add([
        'Grand Total',
        '',
        '',
        productRows.fold<int>(0, (sum, row) => sum + row.totalQty).toString(),
        productRows
            .fold<double>(0, (sum, row) => sum + row.totalAmount)
            .toStringAsFixed(2),
      ]);
    }

    final titleParts = <String>[];
    if (_selectedPurchaseOfProductCompany != 'All Companies') {
      titleParts.add('Company: $_selectedPurchaseOfProductCompany');
    }
    if (_selectedPurchaseOfProductAccount != 'All Accounts') {
      titleParts.add('Supplier: $_selectedPurchaseOfProductAccount');
    }
    titleParts.add(
      '${_formatDate(_purchaseOfProductFromDate)} to ${_formatDate(_purchaseOfProductToDate)}',
    );
    final title = 'Product Purchase Report - ${titleParts.join(', ')}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openPurchaseOfProductPrintPreview() {
    final data = _currentPurchaseOfProductData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  Future<void> _exportPurchaseOfProductExcel() async {
    final data = _currentPurchaseOfProductData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    final bytes = _buildStockReportExcelBytes(
      title: data.title,
      headers: data.headers,
      rows: data.rows,
      printedBy: printedBy,
      generatedAt: generatedAt,
    );

    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Product Purchase Report',
      fileName: 'product_purchase_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedUri == null) {
      return;
    }

    try {
      final savedPath = savedUri.toFilePath();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Product purchase report exported to $savedPath')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export product purchase report: $e')),
      );
    }
  }

  _StockReportExportData _currentSaleLedgerData() {
    const headers = [
      'Invoice',
      'Date',
      'Product',
      'Qty',
      'Bonus',
      'Amount',
      'Discount',
      'Net Amount'
    ];
    final lineItems = _saleLedgerLineItems;
    final rows = lineItems
        .map((line) => [
              line.invoiceNo,
              _formatDate(line.date),
              line.productName,
              line.qty.toString(),
              line.bonus.toStringAsFixed(2),
              line.amount.toStringAsFixed(2),
              line.discount.toStringAsFixed(2),
              line.netAmount.toStringAsFixed(2),
            ])
        .toList();

    if (lineItems.isNotEmpty) {
      rows.add([
        'Grand Total',
        '',
        '',
        lineItems.fold<int>(0, (sum, line) => sum + line.qty).toString(),
        lineItems
            .fold<double>(0, (sum, line) => sum + line.bonus)
            .toStringAsFixed(2),
        lineItems
            .fold<double>(0, (sum, line) => sum + line.amount)
            .toStringAsFixed(2),
        lineItems
            .fold<double>(0, (sum, line) => sum + line.discount)
            .toStringAsFixed(2),
        lineItems
            .fold<double>(0, (sum, line) => sum + line.netAmount)
            .toStringAsFixed(2),
      ]);
    }

    final accountName = _selectedSaleLedgerAccount ?? 'No Account Selected';
    final titleParts = <String>['Account: $accountName'];
    if (_selectedSaleLedgerCompany != 'All Companies') {
      titleParts.add('Company: $_selectedSaleLedgerCompany');
    }
    titleParts.add(
        '${_formatDate(_saleLedgerFromDate)} to ${_formatDate(_saleLedgerToDate)}');
    final title = 'Sale Ledger - ${titleParts.join(', ')}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openSaleLedgerPrintPreview() {
    final data = _currentSaleLedgerData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  _StockReportExportData _currentPurchaseLedgerData() {
    const headers = ['Invoice', 'Date', 'Product', 'Qty', 'Rate', 'Amount'];
    final lineItems = _purchaseLedgerLineItems;
    final rows = lineItems
        .map((line) => [
              line.invoiceNo,
              _formatDate(line.date),
              line.productName,
              line.qty.toString(),
              line.rate.toStringAsFixed(2),
              line.amount.toStringAsFixed(2),
            ])
        .toList();

    if (lineItems.isNotEmpty) {
      rows.add([
        'Grand Total',
        '',
        '',
        lineItems.fold<int>(0, (sum, line) => sum + line.qty).toString(),
        '',
        lineItems
            .fold<double>(0, (sum, line) => sum + line.amount)
            .toStringAsFixed(2),
      ]);
    }

    final accountName = _selectedPurchaseLedgerAccount ?? 'No Account Selected';
    final titleParts = <String>['Account: $accountName'];
    if (_selectedPurchaseLedgerCompany != 'All Companies') {
      titleParts.add('Company: $_selectedPurchaseLedgerCompany');
    }
    titleParts.add(
        '${_formatDate(_purchaseLedgerFromDate)} to ${_formatDate(_purchaseLedgerToDate)}');
    final title = 'Purchase Ledger - ${titleParts.join(', ')}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openPurchaseLedgerPrintPreview() {
    final data = _currentPurchaseLedgerData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  _StockReportExportData _currentProfitReportData() {
    const headers = [
      'Date',
      'Product',
      'Company',
      'Price/Unit',
      'Qty',
      'Amount',
      'Discount',
      'Net Amount',
      'Cost',
      'Profit',
    ];
    final profitRows = _profitReportRows;
    final rows = profitRows
        .map((row) => [
              _formatDate(row.date),
              row.productName,
              row.company,
              row.pricePerUnit.toStringAsFixed(2),
              row.qty.toString(),
              row.amount.toStringAsFixed(2),
              row.discount.toStringAsFixed(2),
              row.netAmount.toStringAsFixed(2),
              row.totalCost.toStringAsFixed(2),
              row.profit.toStringAsFixed(2),
            ])
        .toList();

    final totalQty = profitRows.fold<int>(0, (sum, row) => sum + row.qty);
    final totalAmount =
        profitRows.fold<double>(0, (sum, row) => sum + row.amount);
    final totalDiscount =
        profitRows.fold<double>(0, (sum, row) => sum + row.discount);
    final totalNetAmount =
        profitRows.fold<double>(0, (sum, row) => sum + row.netAmount);
    final totalCost =
        profitRows.fold<double>(0, (sum, row) => sum + row.totalCost);
    final totalProfit =
        profitRows.fold<double>(0, (sum, row) => sum + row.profit);
    if (profitRows.isNotEmpty) {
      rows.add([
        'Grand Total',
        '',
        '',
        '',
        totalQty.toString(),
        totalAmount.toStringAsFixed(2),
        totalDiscount.toStringAsFixed(2),
        totalNetAmount.toStringAsFixed(2),
        totalCost.toStringAsFixed(2),
        totalProfit.toStringAsFixed(2),
      ]);
    }

    final titleParts = <String>[];
    if (_selectedProfitReportCompany != 'All Companies') {
      titleParts.add('Company: $_selectedProfitReportCompany');
    }
    titleParts.add(
        '${_formatDate(_profitReportFromDate)} to ${_formatDate(_profitReportToDate)}');
    final title = 'Profit Report - ${titleParts.join(', ')}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openProfitReportPrintPreview() {
    final data = _currentProfitReportData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  _StockReportExportData _currentCashBookData() {
    const headers = [
      'Date',
      'Type',
      'Ref No',
      'Particulars',
      'Cash In',
      'Cash Out',
      'Journal',
      'Balance',
    ];
    final report = _cashBookReport;
    final rows = <List<String>>[
      [
        'Opening Balance',
        '',
        '',
        '',
        '',
        '',
        '',
        report.openingBalance.toStringAsFixed(2),
      ],
      ...report.entries.map((entry) => [
            _formatDate(entry.date),
            entry.type,
            entry.refNo,
            entry.particulars,
            entry.cashIn > 0 ? entry.cashIn.toStringAsFixed(2) : '',
            entry.cashOut > 0 ? entry.cashOut.toStringAsFixed(2) : '',
            entry.journalAmount > 0
                ? entry.journalAmount.toStringAsFixed(2)
                : '',
            entry.balance.toStringAsFixed(2),
          ]),
    ];
    rows.add([
      'Closing Balance',
      '',
      '',
      '',
      '',
      '',
      '',
      report.closingBalance.toStringAsFixed(2),
    ]);

    final title = 'Cash Book - ${_formatDate(report.date)}';

    return _StockReportExportData(title: title, headers: headers, rows: rows);
  }

  void _openCashBookPrintPreview() {
    final data = _currentCashBookData();
    final printedBy = AuthService().currentUser?.username ?? 'Unknown';
    final generatedAt = DateTime.now();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _StockReportPrintPreviewPage(
          title: data.title,
          headers: data.headers,
          rows: data.rows,
          printedBy: printedBy,
          generatedAt: generatedAt,
        ),
      ),
    );
  }

  Widget _buildStockReportTable() {
    if (_selectedStockStore == 'All Stores' &&
        _selectedStockCompany == 'All Companies') {
      return _buildStockSummaryTable(_storeStockRows, 'Store');
    }
    final showStoreBreakdown = _selectedStockStore == 'All Stores';
    return _buildProductDetailTable(
      _productRowsFiltered(
          store: _selectedStockStore, company: _selectedStockCompany),
      storeColumns: showStoreBreakdown ? _stockStoreNames : null,
    );
  }

  Widget _buildStockSummaryTable(
      List<_StockSummaryRow> rows, String labelColumn) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
        border: Border.all(color: const Color(0xffdfe3ea)),
        color: const Color(0xfff0f3f7),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateColor.resolveWith(
            (states) => const Color(0xffedf0f2),
          ),
          columnSpacing: 24,
          horizontalMargin: 10,
          columns: [
            DataColumn(label: Text(labelColumn)),
            const DataColumn(label: Text('Total Units')),
            const DataColumn(label: Text('Products')),
            const DataColumn(label: Text('Status')),
          ],
          rows: rows.isEmpty
              ? const [
                  DataRow(
                    cells: [
                      DataCell(Text('No stock data')),
                      DataCell(Text('0')),
                      DataCell(Text('0')),
                      DataCell(Text('No data')),
                    ],
                  ),
                ]
              : rows
                  .map(
                    (row) => DataRow(
                      cells: [
                        DataCell(Text(row.name)),
                        DataCell(Text(row.totalUnits.toString())),
                        DataCell(Text(row.productCount.toString())),
                        DataCell(Text(row.status)),
                      ],
                    ),
                  )
                  .toList(),
        ),
      ),
    );
  }

  Widget _buildProductDetailTable(
    List<_ProductStockDetailRow> rows, {
    List<String>? storeColumns,
  }) {
    final columns = <DataColumn>[
      const DataColumn(label: Text('Product')),
      const DataColumn(label: Text('Company')),
      const DataColumn(label: Text('Packing')),
      const DataColumn(label: Text('Purchase Price')),
      const DataColumn(label: Text('Sale Price')),
    ];

    if (storeColumns != null) {
      for (final storeName in storeColumns) {
        columns.add(DataColumn(label: Text(storeName)));
      }
      columns.add(const DataColumn(label: Text('Total Stock')));
    } else {
      columns.add(const DataColumn(label: Text('Current Stock')));
    }
    columns.add(const DataColumn(label: Text('Status')));

    List<DataRow> dataRows;
    if (rows.isEmpty) {
      dataRows = [
        DataRow(
          cells: List.generate(
            columns.length,
            (index) => DataCell(Text(index == 0 ? 'No stock data' : '')),
          ),
        ),
      ];
    } else {
      dataRows = rows.map((row) {
        final cells = <DataCell>[
          DataCell(Text(row.productName)),
          DataCell(Text(row.company)),
          DataCell(Text(row.packing)),
          DataCell(Text(row.purchasePrice.toStringAsFixed(2))),
          DataCell(Text(row.salePrice.toStringAsFixed(2))),
        ];
        if (storeColumns != null) {
          for (final storeName in storeColumns) {
            cells.add(DataCell(
                Text((row.storeQuantities[storeName] ?? 0).toString())));
          }
        }
        cells.add(DataCell(Text(row.quantity.toString())));
        cells.add(DataCell(Text(row.status)));
        return DataRow(cells: cells);
      }).toList();
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
        border: Border.all(color: const Color(0xffdfe3ea)),
        color: const Color(0xfff0f3f7),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateColor.resolveWith(
            (states) => const Color(0xffedf0f2),
          ),
          columnSpacing: 20,
          horizontalMargin: 10,
          columns: columns,
          rows: dataRows,
        ),
      ),
    );
  }

  Widget _buildSaleOfProductForm() {
    final rows = _productSaleRows;
    final totalQty = rows.fold<int>(0, (sum, row) => sum + row.totalQty);
    final totalAmount =
        rows.fold<double>(0, (sum, row) => sum + row.totalAmount);
    final totalDiscount =
        rows.fold<double>(0, (sum, row) => sum + row.totalDiscount);
    final totalReturnAmount =
        rows.fold<double>(0, (sum, row) => sum + row.totalReturnAmount);
    final totalNetAmount =
        rows.fold<double>(0, (sum, row) => sum + row.totalNetAmount);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product Sale Report',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_saleOfProductFromDate),
                  onTap: () => _pickSaleOfProductDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_saleOfProductToDate),
                  onTap: () => _pickSaleOfProductDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSaleOfProductCompany,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Companies', ..._stockCompanyNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedSaleOfProductCompany = value;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openSaleOfProductPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print Preview'),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _exportSaleOfProductExcel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1f9d55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.grid_on, size: 18),
                  label: const Text('Export Excel'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
              border: Border.all(color: const Color(0xffdfe3ea)),
              color: const Color(0xfff0f3f7),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateColor.resolveWith(
                  (states) => const Color(0xffedf0f2),
                ),
                columnSpacing: 20,
                horizontalMargin: 10,
                columns: const [
                  DataColumn(label: Text('Product')),
                  DataColumn(label: Text('Company')),
                  DataColumn(label: Text('Price/Unit')),
                  DataColumn(label: Text('Total Qty')),
                  DataColumn(label: Text('Total Amount')),
                  DataColumn(label: Text('Total Discount')),
                  DataColumn(label: Text('Sale Return')),
                  DataColumn(label: Text('Total Net Amount')),
                ],
                rows: rows.isEmpty
                    ? const [
                        DataRow(
                          cells: [
                            DataCell(Text('No sales in selected range')),
                            DataCell(Text('')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                          ],
                        ),
                      ]
                    : [
                        ...rows.map(
                          (row) => DataRow(
                            cells: [
                              DataCell(Text(row.productName)),
                              DataCell(Text(row.company)),
                              DataCell(
                                  Text(row.pricePerUnit.toStringAsFixed(2))),
                              DataCell(Text(row.totalQty.toString())),
                              DataCell(
                                  Text(row.totalAmount.toStringAsFixed(2))),
                              DataCell(
                                  Text(row.totalDiscount.toStringAsFixed(2))),
                              DataCell(Text(
                                  row.totalReturnAmount.toStringAsFixed(2))),
                              DataCell(
                                  Text(row.totalNetAmount.toStringAsFixed(2))),
                            ],
                          ),
                        ),
                        DataRow(
                          color:
                              WidgetStateProperty.all(const Color(0xffe2e8f0)),
                          cells: [
                            const DataCell(
                              Text('Grand Total',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            const DataCell(Text('')),
                            const DataCell(Text('')),
                            DataCell(
                              Text(totalQty.toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalAmount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalDiscount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalReturnAmount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalNetAmount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductStatementForm() {
    final productNames = _productStatementProductNames;
    final report = _productStatementReport;
    final selectedProduct = _selectedStatementProduct;
    final selectedInfo =
        selectedProduct == null ? null : _productInfoFor(selectedProduct);
    final totalIn =
        report.entries.fold<int>(0, (sum, entry) => sum + entry.qtyIn);
    final totalOut =
        report.entries.fold<int>(0, (sum, entry) => sum + entry.qtyOut);
    final closingBalance = report.openingBalance + totalIn - totalOut;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product Statement',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 560,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 320,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xffdfe3ea)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                          child: Text(
                            'Select Product:',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedProductStatementStore,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Store',
                              border: OutlineInputBorder(),
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                            items: ['All Stores', ..._stockStoreNames]
                                .map(
                                  (name) => DropdownMenuItem(
                                    value: name,
                                    child: Text(
                                      name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              setState(() {
                                _selectedProductStatementStore = value;
                                if (value != 'All Stores' &&
                                    _selectedStatementProduct != null) {
                                  final storeQty = _storeProductQty[value];
                                  if (storeQty == null ||
                                      !storeQty.containsKey(
                                        _selectedStatementProduct,
                                      )) {
                                    _selectedStatementProduct = null;
                                  }
                                }
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: TextField(
                            decoration: const InputDecoration(
                              hintText: 'Search product...',
                              prefixIcon: Icon(Icons.search, size: 18),
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(),
                            ),
                            onChanged: (value) {
                              setState(() {
                                _productStatementQuery = value;
                              });
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          color: const Color(0xffedf0f2),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: const Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'ProductName',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              SizedBox(
                                width: 70,
                                child: Text(
                                  'SPrice',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: productNames.isEmpty
                              ? const Center(child: Text('No products found'))
                              : ListView.builder(
                                  itemCount: productNames.length,
                                  itemBuilder: (context, index) {
                                    final name = productNames[index];
                                    final info = _productInfoFor(name);
                                    final isSelected =
                                        name == _selectedStatementProduct;
                                    return InkWell(
                                      onTap: () {
                                        setState(() {
                                          _selectedStatementProduct = name;
                                        });
                                      },
                                      child: Container(
                                        color: isSelected
                                            ? const Color(0xffdbeafe)
                                            : index.isEven
                                                ? Colors.white
                                                : const Color(0xfff7f9fc),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                name,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontWeight: isSelected
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: 70,
                                              child: Text(
                                                info.salePrice
                                                    .toStringAsFixed(0),
                                                textAlign: TextAlign.right,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 200,
                            child: _buildDateField(
                              label: 'FROM DATE',
                              value: _formatDate(_productStatementFromDate),
                              onTap: () => _pickProductStatementDate(
                                isFromDate: true,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 200,
                            child: _buildDateField(
                              label: 'TO DATE',
                              value: _formatDate(_productStatementToDate),
                              onTap: () => _pickProductStatementDate(
                                isFromDate: false,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 44,
                            child: ElevatedButton.icon(
                              onPressed: selectedProduct == null
                                  ? null
                                  : _openProductStatementPrintPreview,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xff7c6fee),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.print, size: 18),
                              label: const Text('Print Preview'),
                            ),
                          ),
                          SizedBox(
                            height: 44,
                            child: ElevatedButton.icon(
                              onPressed: selectedProduct == null
                                  ? null
                                  : _exportProductStatementExcel,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xff1f9d55),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.grid_on, size: 18),
                              label: const Text('Export Excel'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: const Color(0xffdfe3ea),
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: selectedProduct == null
                              ? Center(
                                  child: Text(
                                    'Select a product to view its statement',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 16,
                                    ),
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Wrap(
                                        spacing: 16,
                                        runSpacing: 6,
                                        children: [
                                          Text(
                                            selectedProduct,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                              color: Color(0xff2d3d57),
                                            ),
                                          ),
                                          Text(
                                            'Company: ${selectedInfo?.company ?? 'Unassigned'}',
                                            style: TextStyle(
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                          Text(
                                            'Store: $_selectedProductStatementStore',
                                            style: TextStyle(
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                          Text(
                                            'Opening: ${report.openingBalance}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xffb45309),
                                            ),
                                          ),
                                          Text(
                                            'Balance: $closingBalance',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: closingBalance < 0
                                                  ? const Color(0xffdc2626)
                                                  : const Color(0xff1f9d55),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(height: 1),
                                    Expanded(
                                      child: SingleChildScrollView(
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: DataTable(
                                            headingRowColor:
                                                WidgetStateColor.resolveWith(
                                              (states) =>
                                                  const Color(0xffedf0f2),
                                            ),
                                            columnSpacing: 20,
                                            horizontalMargin: 10,
                                            columns: const [
                                              DataColumn(label: Text('Date')),
                                              DataColumn(label: Text('Type')),
                                              DataColumn(
                                                label: Text('Invoice No'),
                                              ),
                                              DataColumn(
                                                label: Text('Account'),
                                              ),
                                              DataColumn(label: Text('Store')),
                                              DataColumn(label: Text('Rate')),
                                              DataColumn(
                                                label: Text('Qty In'),
                                              ),
                                              DataColumn(
                                                label: Text('Qty Out'),
                                              ),
                                              DataColumn(
                                                label: Text('Balance'),
                                              ),
                                            ],
                                            rows: [
                                              DataRow(
                                                color: WidgetStateProperty.all(
                                                  const Color(0xfffef3c7),
                                                ),
                                                cells: [
                                                  const DataCell(Text('')),
                                                  const DataCell(
                                                    Text(
                                                      'Opening Balance',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  DataCell(
                                                    Text(
                                                      report.openingBalance
                                                          .toString(),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              ...report.entries.map(
                                                (entry) => DataRow(
                                                  cells: [
                                                    DataCell(
                                                      Text(
                                                        _formatDate(entry.date),
                                                      ),
                                                    ),
                                                    DataCell(
                                                      Text(
                                                        entry.type,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: entry.type ==
                                                                  'Purchase'
                                                              ? const Color(
                                                                  0xff1f9d55,
                                                                )
                                                              : const Color(
                                                                  0xffdc2626,
                                                                ),
                                                        ),
                                                      ),
                                                    ),
                                                    DataCell(
                                                      Text(entry.invoiceNo),
                                                    ),
                                                    DataCell(
                                                      Text(entry.accountName),
                                                    ),
                                                    DataCell(
                                                      Text(entry.storeName),
                                                    ),
                                                    DataCell(
                                                      Text(
                                                        entry.rate
                                                            .toStringAsFixed(2),
                                                      ),
                                                    ),
                                                    DataCell(
                                                      Text(
                                                        entry.qtyIn == 0
                                                            ? ''
                                                            : entry.qtyIn
                                                                .toString(),
                                                      ),
                                                    ),
                                                    DataCell(
                                                      Text(
                                                        entry.qtyOut == 0
                                                            ? ''
                                                            : entry.qtyOut
                                                                .toString(),
                                                      ),
                                                    ),
                                                    DataCell(
                                                      Text(
                                                        entry.balance
                                                            .toString(),
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              DataRow(
                                                color: WidgetStateProperty.all(
                                                  const Color(0xffe2e8f0),
                                                ),
                                                cells: [
                                                  const DataCell(Text('')),
                                                  const DataCell(
                                                    Text(
                                                      'Closing Balance',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  const DataCell(Text('')),
                                                  DataCell(
                                                    Text(
                                                      totalIn.toString(),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      totalOut.toString(),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Text(
                                                      closingBalance.toString(),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchaseOfProductForm() {
    final rows = _productPurchaseRows;
    final totalQty = rows.fold<int>(0, (sum, row) => sum + row.totalQty);
    final totalAmount =
        rows.fold<double>(0, (sum, row) => sum + row.totalAmount);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product Purchase Report',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_purchaseOfProductFromDate),
                  onTap: () => _pickPurchaseOfProductDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_purchaseOfProductToDate),
                  onTap: () => _pickPurchaseOfProductDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedPurchaseOfProductCompany,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Companies', ..._stockCompanyNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedPurchaseOfProductCompany = value;
                    });
                  },
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedPurchaseOfProductAccount,
                  decoration: const InputDecoration(
                    labelText: 'Account (Supplier)',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Accounts', ..._purchaseOfProductAccountNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedPurchaseOfProductAccount = value;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openPurchaseOfProductPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print Preview'),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _exportPurchaseOfProductExcel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1f9d55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.grid_on, size: 18),
                  label: const Text('Export Excel'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
              border: Border.all(color: const Color(0xffdfe3ea)),
              color: const Color(0xfff0f3f7),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateColor.resolveWith(
                  (states) => const Color(0xffedf0f2),
                ),
                columnSpacing: 20,
                horizontalMargin: 10,
                columns: const [
                  DataColumn(label: Text('Product')),
                  DataColumn(label: Text('Company')),
                  DataColumn(label: Text('Price/Unit')),
                  DataColumn(label: Text('Total Qty')),
                  DataColumn(label: Text('Total Amount')),
                ],
                rows: rows.isEmpty
                    ? const [
                        DataRow(
                          cells: [
                            DataCell(Text('No purchases in selected range')),
                            DataCell(Text('')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0')),
                            DataCell(Text('0.00')),
                          ],
                        ),
                      ]
                    : [
                        ...rows.map(
                          (row) => DataRow(
                            cells: [
                              DataCell(Text(row.productName)),
                              DataCell(Text(row.company)),
                              DataCell(
                                  Text(row.pricePerUnit.toStringAsFixed(2))),
                              DataCell(Text(row.totalQty.toString())),
                              DataCell(
                                  Text(row.totalAmount.toStringAsFixed(2))),
                            ],
                          ),
                        ),
                        DataRow(
                          color:
                              WidgetStateProperty.all(const Color(0xffe2e8f0)),
                          cells: [
                            const DataCell(
                              Text('Grand Total',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            const DataCell(Text('')),
                            const DataCell(Text('')),
                            DataCell(
                              Text(totalQty.toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalAmount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleLedgerForm() {
    final lineItems = _saleLedgerLineItems;
    final totalQty = lineItems.fold<int>(0, (sum, line) => sum + line.qty);
    final totalBonus =
        lineItems.fold<double>(0, (sum, line) => sum + line.bonus);
    final totalAmount =
        lineItems.fold<double>(0, (sum, line) => sum + line.amount);
    final totalDiscount =
        lineItems.fold<double>(0, (sum, line) => sum + line.discount);
    final totalNetAmount =
        lineItems.fold<double>(0, (sum, line) => sum + line.netAmount);
    final accountNames = _accountsRaw
        .map((account) => (account['accountName'] ?? '').toString().trim())
        .where((name) => name.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sale Ledger',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_saleLedgerFromDate),
                  onTap: () => _pickSaleLedgerDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_saleLedgerToDate),
                  onTap: () => _pickSaleLedgerDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSaleLedgerCompany,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Companies', ..._stockCompanyNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedSaleLedgerCompany = value;
                    });
                  },
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openSaleLedgerPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print Report'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 420,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 260,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xffdfe3ea)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(
                            'Please select an Account',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: accountNames.isEmpty
                              ? const Center(child: Text('No accounts found'))
                              : ListView.builder(
                                  itemCount: accountNames.length,
                                  itemBuilder: (context, index) {
                                    final name = accountNames[index];
                                    final isSelected =
                                        name == _selectedSaleLedgerAccount;
                                    return Container(
                                      color: isSelected
                                          ? const Color(0xffdbeafe)
                                          : null,
                                      child: ListTile(
                                        dense: true,
                                        title: Text(name),
                                        selected: isSelected,
                                        onTap: () {
                                          setState(() {
                                            _selectedSaleLedgerAccount = name;
                                          });
                                        },
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xffdfe3ea)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateColor.resolveWith(
                          (states) => const Color(0xffedf0f2),
                        ),
                        columnSpacing: 20,
                        horizontalMargin: 10,
                        columns: const [
                          DataColumn(label: Text('Product')),
                          DataColumn(label: Text('Qty')),
                          DataColumn(label: Text('Bonus')),
                          DataColumn(label: Text('Amount')),
                          DataColumn(label: Text('Discount')),
                          DataColumn(label: Text('Net Amount')),
                        ],
                        rows: lineItems.isEmpty
                            ? const [
                                DataRow(
                                  cells: [
                                    DataCell(
                                        Text('No sales in selected range')),
                                    DataCell(Text('0')),
                                    DataCell(Text('0.00')),
                                    DataCell(Text('0.00')),
                                    DataCell(Text('0.00')),
                                    DataCell(Text('0.00')),
                                  ],
                                ),
                              ]
                            : [
                                ...lineItems.map(
                                  (line) => DataRow(
                                    cells: [
                                      DataCell(Text(line.productName)),
                                      DataCell(Text(line.qty.toString())),
                                      DataCell(
                                          Text(line.bonus.toStringAsFixed(2))),
                                      DataCell(
                                          Text(line.amount.toStringAsFixed(2))),
                                      DataCell(Text(
                                          line.discount.toStringAsFixed(2))),
                                      DataCell(Text(
                                          line.netAmount.toStringAsFixed(2))),
                                    ],
                                  ),
                                ),
                                DataRow(
                                  color: WidgetStateProperty.all(
                                      const Color(0xffe2e8f0)),
                                  cells: [
                                    const DataCell(
                                      Text('Grand Total',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    DataCell(
                                      Text(totalQty.toString(),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    DataCell(
                                      Text(totalBonus.toStringAsFixed(2),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    DataCell(
                                      Text(totalAmount.toStringAsFixed(2),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    DataCell(
                                      Text(totalDiscount.toStringAsFixed(2),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    DataCell(
                                      Text(totalNetAmount.toStringAsFixed(2),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                              ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchaseLedgerForm() {
    final lineItems = _purchaseLedgerLineItems;
    final totalQty = lineItems.fold<int>(0, (sum, line) => sum + line.qty);
    final totalAmount =
        lineItems.fold<double>(0, (sum, line) => sum + line.amount);
    final accountNames = _accountsRaw
        .map((account) => (account['accountName'] ?? '').toString().trim())
        .where((name) => name.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Purchase Ledger',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_purchaseLedgerFromDate),
                  onTap: () => _pickPurchaseLedgerDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_purchaseLedgerToDate),
                  onTap: () => _pickPurchaseLedgerDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedPurchaseLedgerCompany,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Companies', ..._stockCompanyNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedPurchaseLedgerCompany = value;
                    });
                  },
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openPurchaseLedgerPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print Report'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 420,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 260,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xffdfe3ea)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(
                            'Please select an Account',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: accountNames.isEmpty
                              ? const Center(child: Text('No accounts found'))
                              : ListView.builder(
                                  itemCount: accountNames.length,
                                  itemBuilder: (context, index) {
                                    final name = accountNames[index];
                                    final isSelected =
                                        name == _selectedPurchaseLedgerAccount;
                                    return Container(
                                      color: isSelected
                                          ? const Color(0xffdbeafe)
                                          : null,
                                      child: ListTile(
                                        dense: true,
                                        title: Text(name),
                                        selected: isSelected,
                                        onTap: () {
                                          setState(() {
                                            _selectedPurchaseLedgerAccount =
                                                name;
                                          });
                                        },
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xffdfe3ea)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateColor.resolveWith(
                          (states) => const Color(0xffedf0f2),
                        ),
                        columnSpacing: 20,
                        horizontalMargin: 10,
                        columns: const [
                          DataColumn(label: Text('Product')),
                          DataColumn(label: Text('Qty')),
                          DataColumn(label: Text('Rate')),
                          DataColumn(label: Text('Amount')),
                        ],
                        rows: lineItems.isEmpty
                            ? const [
                                DataRow(
                                  cells: [
                                    DataCell(
                                        Text('No purchases in selected range')),
                                    DataCell(Text('0')),
                                    DataCell(Text('0.00')),
                                    DataCell(Text('0.00')),
                                  ],
                                ),
                              ]
                            : [
                                ...lineItems.map(
                                  (line) => DataRow(
                                    cells: [
                                      DataCell(Text(line.productName)),
                                      DataCell(Text(line.qty.toString())),
                                      DataCell(
                                          Text(line.rate.toStringAsFixed(2))),
                                      DataCell(
                                          Text(line.amount.toStringAsFixed(2))),
                                    ],
                                  ),
                                ),
                                DataRow(
                                  color: WidgetStateProperty.all(
                                      const Color(0xffe2e8f0)),
                                  cells: [
                                    const DataCell(
                                      Text('Grand Total',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    DataCell(
                                      Text(totalQty.toString(),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    const DataCell(Text('')),
                                    DataCell(
                                      Text(totalAmount.toStringAsFixed(2),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                              ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfitReportForm() {
    final rows = _profitReportRows;
    final totalQty = rows.fold<int>(0, (sum, row) => sum + row.qty);
    final totalAmount = rows.fold<double>(0, (sum, row) => sum + row.amount);
    final totalDiscount =
        rows.fold<double>(0, (sum, row) => sum + row.discount);
    final totalCost = rows.fold<double>(0, (sum, row) => sum + row.totalCost);
    final totalNetAmount =
        rows.fold<double>(0, (sum, row) => sum + row.netAmount);
    final totalProfit = rows.fold<double>(0, (sum, row) => sum + row.profit);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Profit Report',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_profitReportFromDate),
                  onTap: () => _pickProfitReportDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_profitReportToDate),
                  onTap: () => _pickProfitReportDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: 260,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedProfitReportCompany,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: ['All Companies', ..._stockCompanyNames]
                      .map((name) =>
                          DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() {
                      _selectedProfitReportCompany = value;
                    });
                  },
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openProfitReportPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: totalProfit >= 0
                  ? const Color(0xffdcfce7)
                  : const Color(0xfffee2e2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: totalProfit >= 0
                    ? const Color(0xff86efac)
                    : const Color(0xfffca5a5),
              ),
            ),
            child: Text(
              'Total Profit: ${totalProfit.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: totalProfit >= 0
                    ? const Color(0xff15803d)
                    : const Color(0xffdc2626),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
              border: Border.all(color: const Color(0xffdfe3ea)),
              color: const Color(0xfff0f3f7),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateColor.resolveWith(
                  (states) => const Color(0xffedf0f2),
                ),
                columnSpacing: 20,
                horizontalMargin: 10,
                columns: const [
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Product')),
                  DataColumn(label: Text('Company')),
                  DataColumn(label: Text('Price/Unit')),
                  DataColumn(label: Text('Qty')),
                  DataColumn(label: Text('Amount')),
                  DataColumn(label: Text('Discount')),
                  DataColumn(label: Text('Net Amount')),
                  DataColumn(label: Text('Cost')),
                  DataColumn(label: Text('Profit')),
                ],
                rows: rows.isEmpty
                    ? const [
                        DataRow(
                          cells: [
                            DataCell(Text('No sales in selected range')),
                            DataCell(Text('')),
                            DataCell(Text('')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                          ],
                        ),
                      ]
                    : [
                        ...rows.map(
                          (row) => DataRow(
                            cells: [
                              DataCell(Text(_formatDate(row.date))),
                              DataCell(Text(row.productName)),
                              DataCell(Text(row.company)),
                              DataCell(
                                  Text(row.pricePerUnit.toStringAsFixed(2))),
                              DataCell(Text(row.qty.toString())),
                              DataCell(Text(row.amount.toStringAsFixed(2))),
                              DataCell(Text(row.discount.toStringAsFixed(2))),
                              DataCell(Text(row.netAmount.toStringAsFixed(2))),
                              DataCell(Text(row.totalCost.toStringAsFixed(2))),
                              DataCell(
                                Text(
                                  row.profit.toStringAsFixed(2),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: row.profit >= 0
                                        ? const Color(0xff15803d)
                                        : const Color(0xffdc2626),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataRow(
                          color:
                              WidgetStateProperty.all(const Color(0xffe2e8f0)),
                          cells: [
                            const DataCell(
                              Text('Grand Total',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w700)),
                            ),
                            const DataCell(Text('')),
                            const DataCell(Text('')),
                            const DataCell(Text('')),
                            DataCell(
                              Text(totalQty.toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalAmount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalDiscount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalNetAmount.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(totalCost.toStringAsFixed(2),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                            ),
                            DataCell(
                              Text(
                                totalProfit.toStringAsFixed(2),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: totalProfit >= 0
                                      ? const Color(0xff15803d)
                                      : const Color(0xffdc2626),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashBookForm() {
    final report = _cashBookReport;
    final entries = report.entries;
    final totalCashIn = entries.fold<double>(0, (sum, e) => sum + e.cashIn);
    final totalCashOut = entries.fold<double>(0, (sum, e) => sum + e.cashOut);
    final totalJournal =
        entries.fold<double>(0, (sum, e) => sum + e.journalAmount);
    final closingBalance = report.closingBalance;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cash Book',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 220,
                child: _buildDateField(
                  label: 'CURRENT DATE',
                  value: _formatDate(report.date),
                  onTap: () {},
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openCashBookPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print'),
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _closeCashBookDay,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffdc2626),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.lock_outline, size: 18),
                  label: const Text('Close Day'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xfffef3c7),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xfffcd34d)),
                ),
                child: Text(
                  'Opening Balance: ${report.openingBalance.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xffb45309),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: closingBalance >= 0
                      ? const Color(0xffdcfce7)
                      : const Color(0xfffee2e2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: closingBalance >= 0
                        ? const Color(0xff86efac)
                        : const Color(0xfffca5a5),
                  ),
                ),
                child: Text(
                  'Closing Balance: ${closingBalance.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: closingBalance >= 0
                        ? const Color(0xff15803d)
                        : const Color(0xffdc2626),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
              border: Border.all(color: const Color(0xffdfe3ea)),
              color: const Color(0xfff0f3f7),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateColor.resolveWith(
                  (states) => const Color(0xffedf0f2),
                ),
                columnSpacing: 20,
                horizontalMargin: 10,
                columns: const [
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Type')),
                  DataColumn(label: Text('Ref No')),
                  DataColumn(label: Text('Particulars')),
                  DataColumn(label: Text('Cash In')),
                  DataColumn(label: Text('Cash Out')),
                  DataColumn(label: Text('Journal')),
                  DataColumn(label: Text('Balance')),
                ],
                rows: [
                  DataRow(
                    color: WidgetStateProperty.all(const Color(0xfffef3c7)),
                    cells: [
                      const DataCell(
                        Text('Opening Balance',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      DataCell(
                        Text(
                          report.openingBalance.toStringAsFixed(2),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (entries.isEmpty)
                    const DataRow(
                      cells: [
                        DataCell(Text('No cash movements today')),
                        DataCell(Text('')),
                        DataCell(Text('')),
                        DataCell(Text('')),
                        DataCell(Text('')),
                        DataCell(Text('')),
                        DataCell(Text('')),
                        DataCell(Text('')),
                      ],
                    )
                  else
                    ...entries.map(
                      (entry) => DataRow(
                        cells: [
                          DataCell(Text(_formatDate(entry.date))),
                          DataCell(Text(entry.type)),
                          DataCell(Text(entry.refNo)),
                          DataCell(Text(entry.particulars)),
                          DataCell(Text(entry.cashIn > 0
                              ? entry.cashIn.toStringAsFixed(2)
                              : '')),
                          DataCell(Text(entry.cashOut > 0
                              ? entry.cashOut.toStringAsFixed(2)
                              : '')),
                          DataCell(Text(entry.journalAmount > 0
                              ? entry.journalAmount.toStringAsFixed(2)
                              : '')),
                          DataCell(Text(entry.balance.toStringAsFixed(2))),
                        ],
                      ),
                    ),
                  DataRow(
                    color: WidgetStateProperty.all(const Color(0xffe2e8f0)),
                    cells: [
                      const DataCell(
                        Text('Closing Balance',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      const DataCell(Text('')),
                      DataCell(
                        Text(totalCashIn.toStringAsFixed(2),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      DataCell(
                        Text(totalCashOut.toStringAsFixed(2),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      DataCell(
                        Text(totalJournal.toStringAsFixed(2),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      DataCell(
                        Text(closingBalance.toStringAsFixed(2),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayBookForm() {
    final rows = _filteredDayBookRows;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xfff5f5f6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffdfe3ea)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Day Book',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_dayBookFromDate),
                  onTap: () => _pickDate(isFromDate: true),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_dayBookToDate),
                  onTap: () => _pickDate(isFromDate: false),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _buildSelectField(
                  label: 'ACCOUNT',
                  value: _selectedDayBookAccount,
                  items: _dayBookAccountOptions,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedDayBookAccount = value;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildEntryTypeToggle('SALE', 'sale'),
              const SizedBox(width: 22),
              _buildEntryTypeToggle('PURCHASE', 'purchase'),
              const SizedBox(width: 22),
              _buildEntryTypeToggle('VOUCHERS', 'vouchers'),
              const Spacer(),
              SizedBox(
                width: 70,
                height: 52,
                child: Material(
                  color: const Color(0xff8b5cf6),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() {}),
                    child: const Icon(
                      Icons.search,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
              border: Border.all(color: const Color(0xffdfe3ea)),
              color: const Color(0xfff0f3f7),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateColor.resolveWith(
                  (states) => const Color(0xffedf0f2),
                ),
                columnSpacing: 18,
                horizontalMargin: 10,
                dataRowMinHeight: 56,
                dataRowMaxHeight: 60,
                columns: const [
                  DataColumn(label: Text('Invoice No')),
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Customer Name')),
                  DataColumn(label: Text('Address')),
                  DataColumn(label: Text('City')),
                  DataColumn(label: Text('Amount')),
                  DataColumn(label: Text('Discount')),
                  DataColumn(label: Text('Net Amount')),
                  DataColumn(label: Text('Type')),
                  DataColumn(label: Text('Posted')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: rows.isEmpty
                    ? [
                        const DataRow(
                          cells: [
                            DataCell(Text('')),
                            DataCell(Text('')),
                            DataCell(Text('')),
                            DataCell(Text('')),
                            DataCell(Text('')),
                            DataCell(Text('')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                            DataCell(Text('0.00')),
                            DataCell(Text('')),
                            DataCell(Text('')),
                          ],
                        ),
                      ]
                    : rows.map((row) {
                        return DataRow(
                          cells: [
                            DataCell(Text(row.invoiceNo)),
                            DataCell(Text(_formatShortDate(row.date))),
                            DataCell(Text(row.customerName)),
                            DataCell(Text(row.address)),
                            DataCell(Text(row.city)),
                            DataCell(Text(row.amount.toStringAsFixed(2))),
                            DataCell(Text(row.discount.toStringAsFixed(2))),
                            DataCell(Text(row.netAmount.toStringAsFixed(2))),
                            DataCell(Text(row.typeLabel)),
                            DataCell(Text(row.posted)),
                            DataCell(
                              PopupMenuButton<String>(
                                tooltip: 'Entry actions',
                                onSelected: (action) =>
                                    _handleDayBookAction(action, row),
                                itemBuilder: (context) => [
                                  const PopupMenuItem<String>(
                                    value: 'edit',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.edit,
                                          color: Color(0xff8b5cf6)),
                                      title: Text('Edit'),
                                    ),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'post',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.check,
                                          color: Color(0xffffa000)),
                                      title: Text('Post'),
                                    ),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'print',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.print,
                                          color: Color(0xff22a447)),
                                      title: Text('Print'),
                                    ),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'pdf',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.download,
                                          color: Color(0xff1976d2)),
                                      title: Text('Save PDF'),
                                    ),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'share',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.share,
                                          color: Color(0xff3287d8)),
                                      title: Text('Share'),
                                    ),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'delete',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.delete,
                                          color: Color(0xffef4444)),
                                      title: Text('Delete'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 140,
              height: 48,
              child: Material(
                color: const Color(0xffef4f62),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _postAllVisibleEntries,
                  child: const Center(
                    child: Text(
                      'Post All',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xffd9dde5)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xff55627f),
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Color(0xff2b3344),
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xfff39b36),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.calendar_today,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xffd9dde5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    style: TextStyle(
                      color: item == 'Select Item...'
                          ? const Color(0xff7b8799)
                          : const Color(0xff2a334c),
                      fontSize: 16,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          dropdownColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildEntryTypeToggle(String label, String value) {
    final isSelected = _selectedDayBookEntry == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedDayBookEntry = value;
        });
      },
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? const Color(0xff2d3d57)
                    : const Color(0xff7d8596),
                width: 2,
              ),
              color: isSelected ? const Color(0xff2d3d57) : Colors.transparent,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: isSelected
                  ? const Color(0xff2d3d57)
                  : const Color(0xff55627f),
            ),
          ),
        ],
      ),
    );
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '0') ?? 0;
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatShortDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year.toString()}-$month-$day';
  }
}

class _StockReportPrintPreviewPage extends StatelessWidget {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final String printedBy;
  final DateTime generatedAt;

  const _StockReportPrintPreviewPage({
    Key? key,
    required this.title,
    required this.headers,
    required this.rows,
    required this.printedBy,
    required this.generatedAt,
  }) : super(key: key);

  Future<Uint8List> _buildPdf(PdfPageFormat format) async {
    return _buildStockReportPdfBytes(
      title: title,
      headers: headers,
      rows: rows,
      printedBy: printedBy,
      generatedAt: generatedAt,
    );
  }

  Future<void> _exportExcel(BuildContext context) async {
    final bytes = _buildStockReportExcelBytes(
      title: title,
      headers: headers,
      rows: rows,
      printedBy: printedBy,
      generatedAt: generatedAt,
    );

    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Save Stock Report',
      fileName: 'stock_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedUri == null) {
      return;
    }

    final savedPath = savedUri.toFilePath();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Stock report exported to $savedPath')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff0f8f83),
        foregroundColor: Colors.white,
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Export Excel',
            icon: const Icon(Icons.grid_on),
            onPressed: () => _exportExcel(context),
          ),
        ],
      ),
      body: PdfPreview(
        build: _buildPdf,
        initialPageFormat: PdfPageFormat.a4,
        canChangePageFormat: false,
        canChangeOrientation: false,
        allowPrinting: true,
        allowSharing: true,
        pdfFileName: 'stock_report.pdf',
      ),
    );
  }
}

Future<Uint8List> _buildStockReportPdfBytes({
  required String title,
  required List<String> headers,
  required List<List<String>> rows,
  required String printedBy,
  required DateTime generatedAt,
}) async {
  final document = pw.Document();
  const headerColor = PdfColor.fromInt(0xff0f8f83);
  const accentColor = PdfColor.fromInt(0xffef4444);
  final printDate = _formatStockReportDate(generatedAt);
  final printTime = _formatStockReportTime(generatedAt);

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(24),
      header: (context) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 14),
        padding: const pw.EdgeInsets.only(left: 12, top: 8, bottom: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(left: pw.BorderSide(color: accentColor, width: 4)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: headerColor,
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Printed By: $printedBy',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700)),
                pw.Text('Print Date: $printDate',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700)),
                pw.Text('Print Time: $printTime',
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.grey700)),
              ],
            ),
          ],
        ),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 8),
        child: pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: pw.TextStyle(
              fontSize: 8, color: headerColor, fontWeight: pw.FontWeight.bold),
        ),
      ),
      build: (context) {
        if (rows.isEmpty) {
          return [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 16),
              child: pw.Text('No stock data available.',
                  style: const pw.TextStyle(fontSize: 10)),
            ),
          ];
        }
        return [
          _buildStyledStockTable(
              headers: headers, rows: rows, headerColor: headerColor)
        ];
      },
    ),
  );

  return document.save();
}

pw.Widget _buildStyledStockTable({
  required List<String> headers,
  required List<List<String>> rows,
  required PdfColor headerColor,
}) {
  const stripeColor = PdfColor.fromInt(0xffeef6f5);
  const availableColor = PdfColor.fromInt(0xff15803d);
  const outOfStockColor = PdfColor.fromInt(0xffdc2626);

  pw.TextStyle statusStyle(String value) => pw.TextStyle(
        fontSize: 8,
        fontWeight: pw.FontWeight.bold,
        color: value.trim().toLowerCase() == 'available'
            ? availableColor
            : outOfStockColor,
      );

  return pw.Table(
    border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
    columnWidths: {
      0: const pw.FlexColumnWidth(2),
      for (var i = 1; i < headers.length; i++) i: const pw.FlexColumnWidth(1),
    },
    children: [
      pw.TableRow(
        decoration: pw.BoxDecoration(color: headerColor),
        children: [
          for (final header in headers)
            pw.Padding(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: pw.Text(
                header,
                style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white),
              ),
            ),
        ],
      ),
      for (var r = 0; r < rows.length; r++)
        pw.TableRow(
          decoration:
              pw.BoxDecoration(color: r.isEven ? PdfColors.white : stripeColor),
          children: [
            for (var c = 0; c < rows[r].length; c++)
              pw.Padding(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                child: pw.Text(
                  rows[r][c],
                  style: c == headers.length - 1
                      ? statusStyle(rows[r][c])
                      : const pw.TextStyle(fontSize: 8),
                ),
              ),
          ],
        ),
    ],
  );
}

Uint8List _buildStockReportExcelBytes({
  required String title,
  required List<String> headers,
  required List<List<String>> rows,
  required String printedBy,
  required DateTime generatedAt,
}) {
  final workbook = Excel.createExcel();
  const sheetName = 'Stock Report';
  final sheet = workbook[sheetName];
  if (workbook.getDefaultSheet() != null &&
      workbook.getDefaultSheet() != sheetName) {
    workbook.delete(workbook.getDefaultSheet()!);
  }

  sheet.appendRow([TextCellValue(title)]);
  sheet.appendRow([TextCellValue('Printed By'), TextCellValue(printedBy)]);
  sheet.appendRow([
    TextCellValue('Print Date'),
    TextCellValue(_formatStockReportDate(generatedAt))
  ]);
  sheet.appendRow([
    TextCellValue('Print Time'),
    TextCellValue(_formatStockReportTime(generatedAt))
  ]);
  sheet.appendRow(<CellValue?>[]);
  sheet.appendRow(headers.map((header) => TextCellValue(header)).toList());
  for (final row in rows) {
    sheet.appendRow(row.map((value) => TextCellValue(value)).toList());
  }

  return Uint8List.fromList(workbook.encode()!);
}

String _formatStockReportDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _formatStockReportTime(DateTime date) {
  final hour24 = date.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '${hour12.toString().padLeft(2, '0')}:$minute $period';
}
