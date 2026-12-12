import 'dart:convert';
import 'dart:typed_data';
import '../main.dart'; 

import 'package:excel/excel.dart' hide Border, BorderStyle;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/pages/account_management_page.dart' show Account;
import 'package:pos_flutter_app/pages/product_catalog_page.dart' show Product;
import 'package:pos_flutter_app/pages/purchase_page.dart';
import 'package:pos_flutter_app/pages/purchase_form_page.dart';
import 'package:pos_flutter_app/pages/sale_page.dart';
import 'package:pos_flutter_app/pages/sale_return_page.dart';
import 'package:pos_flutter_app/pages/vouchers_page.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/services/auth_service.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';
import 'package:pos_flutter_app/utils/responsive.dart';
import 'package:pos_flutter_app/widgets/menu_header.dart';
import 'package:printing/printing.dart';
import 'login_page.dart'; 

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
  profitAndLoss,
  balanceSheet,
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
    title: 'Profit Report By Product',
    subtitle: 'Profit and loss analysis By Product',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.profitAndLoss,
    icon: Icons.assessment_outlined,
    title: 'Profit & Loss',
    subtitle: 'Revenue, expenses, and net profit',
  ),
  _ReportEntry(
    submenu: ReportSubmenu.balanceSheet,
    icon: Icons.account_balance_outlined,
    title: 'Balance Sheet',
    subtitle: 'Assets, liabilities, and equity',
  ),
];

class ReportsPage extends StatefulWidget {
  final ReportSubmenu initialSubmenu;
  final ValueChanged<ReportSubmenu>? onSubmenuChanged;

  const ReportsPage({
    super.key,
    this.initialSubmenu = ReportSubmenu.dayBook,
    this.onSubmenuChanged,
  });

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

class _ProductPurchaseDetailRow {
  final DateTime date;
  final String invoiceNo;
  final String productName;
  final String company;
  final String storeName;
  final String accountName;
  final double qty;
  final double rate;
  final double amount;
  final bool isReturn;

  const _ProductPurchaseDetailRow({
    required this.date,
    required this.invoiceNo,
    required this.productName,
    required this.company,
    required this.storeName,
    required this.accountName,
    required this.qty,
    required this.rate,
    required this.amount,
    this.isReturn = false,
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
  final String storeName;
  final String productName;
  final int qty;
  final double rate;
  final double amount;

  const _SaleLedgerLineItem({
    required this.invoiceNo,
    required this.date,
    required this.storeName,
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

  double get netAmount => amount - discount; 
}


class _ReportsPageState extends State<ReportsPage> {
  DateTime _cashBookDate = DateTime.now();
  double _dbOpeningBalance = 0.0;

  DateTime _plFromDate = DateTime.now();
  DateTime _plToDate = DateTime.now();
  Map<String, dynamic> _plData = {};
  bool _isLoadingPl = false;
  bool _hasLoadedPl = false;

  DateTime _bsDate = DateTime.now();
  Map<String, dynamic> _bsData = {};
  bool _isLoadingBs = false;
  bool _hasLoadedBs = false;

  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  final ApiClient _apiClient = ApiClient();

  String _normalizeApiDate(dynamic raw) {
    final s = (raw ?? '').toString();
    if (s.isEmpty) return '';
    return s.contains(' ') ? s.replaceFirst(' ', 'T') : s;
  }

  Future<void> _loadProfitAndLossData() async {
    if (_isLoadingPl) return;
    if (mounted) setState(() => _isLoadingPl = true);
    try {
      final query = {
        'fromDate': _formatDate(_plFromDate),
        'toDate': _formatDate(_plToDate),
      };
      final data = await _apiClient.get('/reports/profit-loss', query: query) as Map<String, dynamic>;
      debugPrint("P&L API RESPONSE: $data");
      if (mounted) setState(() => _plData = data);
    } catch (e) {
      debugPrint('[P&L] Failed: $e');
      if (mounted) setState(() => _plData = {});
    } finally {
      if (mounted) setState(() => _isLoadingPl = false);
    }
  }

  Future<void> _loadBalanceSheetData() async {
    if (_isLoadingBs) return;
    if (mounted) setState(() => _isLoadingBs = true);
    try {
      final query = {
        'date': _formatDate(_bsDate),
      };
      final data = await _apiClient.get('/reports/balance-sheet', query: query) as Map<String, dynamic>;
      debugPrint("BS API RESPONSE: $data");
      if (mounted) setState(() => _bsData = data);
    } catch (e) {
      debugPrint('[BalanceSheet] Failed: $e');
      if (mounted) setState(() => _bsData = {});
    } finally {
      if (mounted) setState(() => _isLoadingBs = false);
    }
  }

  List<Map<String, dynamic>> _normalizeItems(dynamic rawItems,
      {bool isPurchase = false}) {
    dynamic items = rawItems;
    if (items is String) {
      try {
        items = jsonDecode(items);
      } catch (_) {}
    }
    final result = <Map<String, dynamic>>[];
    if (items is! List) return result;
    for (final it in items) {
      if (it is! Map) continue;
      result.add({
        'productName': (it['ProductName'] ?? it['productName'] ?? it['Product'] ?? it['product'] ?? it['Item'] ?? it['Name'] ?? '').toString(),
        'storeName': (it['StoreName'] ?? it['storeName'] ?? it['Store'] ?? '').toString(),
        'qty': it['Qty'] ?? it['qty'] ?? it['qtyPacks'] ?? it['Quantity'] ?? 0,
        'qtyPacks': it['Qty'] ?? it['qtyPacks'] ?? 0,
        'rate': it['PPrice'] ?? it['rate'] ?? it['SPrice'] ?? it['Rate'] ?? 0,
        'amount': it['Amount'] ?? it['amount'] ?? it['TotalAmount'] ?? 0,
        'discountAmount': it['DiscountAmount'] ?? it['discountAmount'] ?? it['Discount'] ?? 0,
        'bonus': it['Bonus'] ?? it['bonus'] ?? 0,
      });
    }
    return result;
  }
 
  Map<String, dynamic> _normalizePurchaseRow(Map raw) {
    final invoiceNo = (raw['InvoiceNo'] ?? raw['invoiceNo'] ?? '').toString();
    final isReturn = invoiceNo.startsWith('PR-');
    final isPostedRaw = raw['IsPosted'] ?? raw['isPosted'];
    final isPosted = isPostedRaw == 1 || isPostedRaw == true;

    return <String, dynamic>{
      'id': (raw['InvoiceID'] ?? raw['id'] ?? '').toString(),
      'invoiceNo': invoiceNo,
      'accountName': (raw['AcctName'] ?? raw['accountName'] ?? '').toString(),
      'address': (raw['Address'] ?? raw['address'] ?? '').toString(),
      'city': (raw['City'] ?? raw['city'] ?? '').toString(),
      'date': _normalizeApiDate(raw['InvoiceDate'] ?? raw['date']),
      'totalAmount': raw['Amount'] ?? raw['totalAmount'] ?? 0,
      'discount': raw['Discount'] ?? raw['discount'] ?? 0,
      'netAmount': raw['NetAmount'] ?? raw['netAmount'] ?? 0,
      'cashPaid': raw['Paid'] ?? raw['cashPaid'] ?? 0,
      'isPosted': isPosted,
      'isReturn': isReturn,
      'storeName': (raw['StoreName'] ?? raw['storeName'] ?? '').toString(),
      'items': _normalizeItems(raw['items'] ?? raw['Items'], isPurchase: true),
      'AcctID': raw['AcctID'] ?? raw['acctId'], // 👈 Added for Posting
    };
  }

  Map<String, dynamic> _normalizeSaleRow(Map raw, {bool isReturn = false}) {
    final isPostedRaw = raw['IsPosted'] ?? raw['isPosted'];
    final isPosted = isPostedRaw == 1 || isPostedRaw == true;

    return <String, dynamic>{
      'id': (raw['InvoiceID'] ?? raw['InvoiceNo'] ?? raw['id'] ?? '').toString(),
      'voucherNo': (raw['InvoiceNo'] ?? raw['voucherNo'] ?? raw['VoucherNo'] ?? '').toString(),
      'customerName':
          (raw['AcctName'] ?? raw['customerName'] ?? raw['AccountName'] ?? '').toString(),
      'address': (raw['Address'] ?? raw['address'] ?? '').toString(),
      'city': (raw['City'] ?? raw['city'] ?? '').toString(),
      'date': _normalizeApiDate(raw['InvoiceDate'] ?? raw['Date'] ?? raw['date'] ?? raw['VoucherDate']),
      'totalAmount': raw['Amount'] ?? raw['totalAmount'] ?? raw['TotalAmount'] ?? 0,
      'discount': raw['Discount'] ?? raw['discount'] ?? raw['DiscountAmount'] ?? 0,
      'netAmount': raw['NetAmount'] ?? raw['netAmount'] ?? 0,
      'cashReceived': raw['Paid'] ?? raw['cashReceived'] ?? raw['PaidAmount'] ?? 0,
      'isPosted': isPosted,
      'isReturn': isReturn,
      'items': _normalizeItems(raw['items'] ?? raw['Items']),
    };
  }

  Future<List<Map<String, dynamic>>> _fetchPurchaseVouchersRaw() async {
    try {
      final data = await _apiClient.get('/purchases');
      if (data is! List) return [];
      return data
          .map<Map<String, dynamic>>((json) => _normalizePurchaseRow(json as Map))
          .toList();
    } catch (e) {
      debugPrint('[PurchaseFetch] ✗ Failed: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchSaleVouchersRaw() async {
    try {
      final data = await _apiClient.get('/invoices', query: {'dtcr': 'CR'});
      return (data as List)
          .map((json) => _normalizeSaleRow(json as Map))
          .toList();
    } catch (e) {
      debugPrint('[SaleFetch] Failed: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchSaleReturnVouchersRaw() async {
    try {
      final data = await _apiClient.get('/invoices', query: {'dtcr': 'DT'});
      return (data as List)
          .map((json) => _normalizeSaleRow(json as Map, isReturn: true))
          .toList();
    } catch (e) {
      debugPrint('[SaleReturnFetch] Failed: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchProductsRaw() async {
    try {
      final data = await _apiClient.get('/products');
      return (data as List).map((json) {
        final product =
            Product.fromApi(Map<String, dynamic>.from(json as Map));
        return <String, dynamic>{
          'productName': product.productName,
          'company': product.company,
          'packing': product.packing,
          'purchasePrice': product.purchasePrice,
          'salePrice': product.salePrice,
        };
      }).toList();
    } catch (e) {
      debugPrint('[ProductsFetch] Failed: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAccountsRaw() async {
    try {
      final data = await _apiClient.get('/accounts');
      return (data as List).map((json) {
        final account =
            Account.fromApi(Map<String, dynamic>.from(json as Map));
        return <String, dynamic>{'accountName': account.accountName};
      }).toList();
    } catch (e) {
      debugPrint('[AccountsFetch] Failed: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchStoresRaw() async {
    try {
      final data = await _apiClient.get('/stores');
      return (data as List)
          .map((json) => Map<String, dynamic>.from(json as Map))
          .map((json) => <String, dynamic>{
                'id': (json['StoreID'] ?? '').toString(),
                'name': (json['Name'] ?? '').toString(),
                'location': (json['Location'] ?? '').toString(),
              })
          .toList();
    } catch (e) {
      debugPrint('[StoresFetch] Failed: $e');
      return [];
    }
  }

  late ReportSubmenu _selectedSubmenu;
  DateTime _dayBookFromDate = DateTime.now();
  DateTime _dayBookToDate = DateTime.now();
  List<Map<String, dynamic>> _cashVouchersRaw = [];
  List<Map<String, dynamic>> _cashBookClosures = [];
  String _selectedDayBookAccount = 'Select Item...';
  String _selectedDayBookEntry = 'sale';
  List<_DayBookRow> _dayBookRows = [];
  List<String> _dayBookAccountOptions = const ['Select Item...'];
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
  List<_ProductPurchaseDetailRow> _productPurchaseDetails = [];
  DateTime _saleLedgerFromDate = DateTime.now();
  DateTime _saleLedgerToDate = DateTime.now();
  String _selectedSaleLedgerCompany = 'All Companies';
  String? _selectedSaleLedgerAccount;
  List<Map<String, dynamic>> _accountsRaw = [];
  DateTime _purchaseLedgerFromDate = DateTime.now();
  DateTime _purchaseLedgerToDate = DateTime.now();
  String _selectedPurchaseLedgerCompany = 'All Companies';
  String? _selectedPurchaseLedgerAccount;
  List<_ProductPurchaseDetailRow> _purchaseLedgerRows = [];
  DateTime _profitReportFromDate = DateTime.now();
  DateTime _profitReportToDate = DateTime.now();
  String _selectedProfitReportCompany = 'All Companies';
  DateTime _productStatementFromDate = DateTime.now();
  DateTime _productStatementToDate = DateTime.now();
  String _selectedProductStatementStore = 'All Stores';
  String? _selectedStatementProduct;
  String _productStatementQuery = '';
  int _productStatementOpeningBalance = 0;
  List<_ProductStatementEntry> _productStatementEntries = [];
  Map<String, String> _storeNameToId = {};

  @override
  void initState() {
    super.initState();
    _selectedSubmenu = widget.initialSubmenu;
    _loadDayBookData();
    _loadCashBookData();
    _loadStockReportData().then((_) {
      if (mounted) _loadProductStatementData();
    });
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
    List<Map<String, dynamic>> storeStock = [];
    try {
      final data = await _apiClient.get('/reports/stock');
      storeStock = (data as List)
          .map((json) => Map<String, dynamic>.from(json as Map))
          .toList();
    } catch (e) {
      debugPrint('[StockReport] Failed to load /reports/stock: $e');
    }

    List<Map<String, dynamic>> stockDetail = [];
    try {
      final data = await _apiClient.get('/reports/stock-detail');
      stockDetail = (data as List)
          .map((json) => Map<String, dynamic>.from(json as Map))
          .toList();
    } catch (e) {
      debugPrint('[StockReport] Failed to load /reports/stock-detail: $e');
    }

    final products = await _fetchProductsRaw();

    final productInfoMap = <String, _ProductInfo>{};
    for (final product in products) {
      final productName = (product['productName'] ?? '').toString().trim();
      if (productName.isEmpty) continue;

      final purchasePrice = (product['purchasePrice'] is num)
          ? (product['purchasePrice'] as num).toDouble()
          : double.tryParse((product['purchasePrice'] ?? '0').toString()) ?? 0;
      final salePrice = (product['salePrice'] is num)
          ? (product['salePrice'] as num).toDouble()
          : double.tryParse((product['salePrice'] ?? '0').toString()) ?? 0;

      productInfoMap[productName] = _ProductInfo(
        company: (product['company'] ?? '').toString().trim().isEmpty
            ? 'Unassigned'
            : (product['company'] ?? '').toString(),
        packing: (product['packing'] ?? '').toString(),
        purchasePrice: purchasePrice,
        salePrice: salePrice,
      );
    }

    final storeProductQty = <String, Map<String, int>>{};
    for (final row in stockDetail) {
      // 👈 Check for BOTH camelCase and PascalCase
      final storeName = (row['storeName'] ?? row['StoreName'] ?? row['name'] ?? '').toString().trim();
      final productName = (row['productName'] ?? row['ProductName'] ?? row['name'] ?? '').toString().trim();
      
      final rawQty = row['qty'] ?? row['Qty'] ?? row['Stock'] ?? 0;
      final qty = (rawQty is num) ? rawQty.toInt() : int.tryParse(rawQty.toString()) ?? 0;

      if (storeName.isEmpty || productName.isEmpty) continue;

      storeProductQty.putIfAbsent(storeName, () => <String, int>{});
      storeProductQty[storeName]![productName] =
          (storeProductQty[storeName]![productName] ?? 0) + qty;
    }

    final storeRows = storeStock
        .map((row) => _StockSummaryRow(
              // 👈 Check for BOTH camelCase and PascalCase
              name: (row['storeName'] ?? row['StoreName'] ?? row['name'] ?? row['Name'] ?? '').toString(),
              totalUnits: ((row['totalUnits'] ?? row['TotalUnits'] ?? row['totalunits'] ?? 0) is num)
                  ? ((row['totalUnits'] ?? row['TotalUnits'] ?? row['totalunits'] ?? 0) as num).toInt()
                  : int.tryParse((row['totalUnits'] ?? row['TotalUnits'] ?? row['totalunits'] ?? '0').toString()) ?? 0,
              productCount: ((row['products'] ?? row['Products'] ?? 0) is num)
                  ? ((row['products'] ?? row['Products'] ?? 0) as num).toInt()
                  : int.tryParse((row['products'] ?? row['Products'] ?? '0').toString()) ?? 0,
              status: (row['status'] ?? row['Status'] ?? 'Out of Stock').toString(),
            ))
        .toList()
      ..sort((a, b) => b.totalUnits.compareTo(a.totalUnits));

    final storeNames = storeProductQty.keys.toList()..sort();
    final companyNames = productInfoMap.values
        .map((info) => info.company)
        .where((n) => n.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    if (!mounted) return;

    setState(() {
      _storeStockRows = storeRows;
      _productInfoMap = productInfoMap;
      _storeProductQty = storeProductQty;
      _stockStoreNames = storeNames;
      _stockCompanyNames = companyNames;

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
    final sales = await _fetchSaleVouchersRaw();
    final saleReturns = await _fetchSaleReturnVouchersRaw();

    if (!mounted) {
      return;
    }

    setState(() {
      _saleVouchersRaw = sales;
      _saleReturnVouchersRaw = saleReturns;
    });
  }

  List<_ProductSaleRow> get _productSaleRows {
    final fromDate = DateTime(_saleOfProductFromDate.year,
        _saleOfProductFromDate.month, _saleOfProductFromDate.day);
    final toDate = DateTime(_saleOfProductToDate.year,
        _saleOfProductToDate.month, _saleOfProductToDate.day, 23, 59, 59);

    final qtyTotals = <String, int>{};
    final amountTotals = <String, double>{};
    final discountTotals = <String, double>{};
    final returnQtyTotals = <String, int>{};
    final returnAmountTotals = <String, double>{};

    for (final voucher in _saleVouchersRaw) {
      final rawDate = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (rawDate == null) continue;

      final date = DateTime(rawDate.year, rawDate.month, rawDate.day);

      if (date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final items = voucher['items'];
      if (items is! List) {
        continue;
      }
      for (final item in items) {
        if (item is! Map) continue;

        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) continue;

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
      final rawDate = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (rawDate == null) continue;

      final date = DateTime(rawDate.year, rawDate.month, rawDate.day);

      if (date.isBefore(fromDate) || date.isAfter(toDate)) {
        continue;
      }
      final items = voucher['items'];
      if (items is! List) continue;

      for (final item in items) {
        if (item is! Map) continue;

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
    final purchases = await _fetchPurchaseVouchersRaw();
    final accountNames = purchases
        .map((voucher) => (voucher['accountName'] ?? '').toString().trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final fromStr = _formatDate(_purchaseOfProductFromDate);
    final toStr = _formatDate(_purchaseOfProductToDate);

    final query = <String, String>{
      'fromDate': fromStr,
      'toDate': toStr,
    };

    if (_selectedPurchaseOfProductAccount != 'All Accounts') {
      try {
        final raw = await _apiClient.get('/accounts') as List;
        for (final a in raw) {
          final m = Map<String, dynamic>.from(a as Map);
          final name = (m['AcctName'] ?? '').toString();
          final id = (m['AcctID'] ?? '').toString();
          if (name == _selectedPurchaseOfProductAccount && id.isNotEmpty) {
            query['accountId'] = id;
            break;
          }
        }
      } catch (_) {}
    }

    if (_selectedPurchaseOfProductCompany != 'All Companies') {
      query['company'] = _selectedPurchaseOfProductCompany;
    }

    List<_ProductPurchaseDetailRow> details = [];
    try {
      final data = await _apiClient
          .get('/reports/product-purchase', query: query) as List;
      
      // Debug print to see exactly what the API is sending
      debugPrint("RAW API DATA: $data");

      details = data.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        
        // Defensive string extraction
        String getStr(List<String> keys) {
          for (final k in keys) {
            if (m[k] != null && m[k].toString().isNotEmpty) return m[k].toString();
          }
          return '';
        }
        
        // Defensive double extraction
        double getDouble(List<String> keys) {
          for (final k in keys) {
            if (m[k] != null) {
              final d = double.tryParse(m[k].toString());
              if (d != null) return d;
            }
          }
          return 0.0;
        }

        return _ProductPurchaseDetailRow(
          date: DateTime.tryParse(getStr(['date', 'Date', 'InvoiceDate'])) ?? DateTime.now(),
          invoiceNo: getStr(['invoiceNo', 'InvoiceNo', 'voucherNo', 'VoucherNo']),
          productName: getStr(['productName', 'ProductName', 'product', 'Product', 'name', 'Name']),
          company: getStr(['company', 'Company', 'CompanyName']),
          storeName: getStr(['storeName', 'StoreName', 'store', 'Store']),
          accountName: getStr(['accountName', 'AcctName', 'AccountName', 'account']),
          qty: getDouble(['qty', 'Qty', 'Quantity', 'quantity']),
          rate: getDouble(['rate', 'Rate', 'UnitPrice', 'unitPrice', 'PPrice']),
          amount: getDouble(['amount', 'Amount', 'TotalAmount']),
          isReturn: m['isReturn'] == true || m['isReturn'] == 1,
        );
      }).toList();
    } catch (e) {
      debugPrint('[ProductPurchase] Failed: $e');
    } // 👈 THIS IS THE MISSING BRACKET/CLOSE THAT FIXES THE ERROR

    if (!mounted) return;

    setState(() {
      _purchaseVouchersRaw = purchases;
      _purchaseOfProductAccountNames = accountNames;
      _productPurchaseDetails = details;
      if (!_purchaseOfProductAccountNames
          .contains(_selectedPurchaseOfProductAccount)) {
        _selectedPurchaseOfProductAccount = 'All Accounts';
      }
    });
  }


  Future<void> _loadSaleLedgerData() async {
    await _persistenceService.init();
    final accounts = await _fetchAccountsRaw();

    final sortedAccounts = List<Map<String, dynamic>>.from(accounts)
      ..sort((a, b) => (a['accountName'] ?? '')
          .toString()
          .compareTo((b['accountName'] ?? '').toString()));

    if (!mounted) {
      return;
    }

    setState(() {
      _accountsRaw = sortedAccounts;
      final accountNames = sortedAccounts
          .map((a) => (a['accountName'] ?? '').toString().trim());
      if (_selectedSaleLedgerAccount == null ||
          !accountNames.contains(_selectedSaleLedgerAccount)) {
        _selectedSaleLedgerAccount =
            accountNames.isEmpty ? null : accountNames.first;
      }
    });
  }

  List<_SaleLedgerLineItem> get _saleLedgerLineItems {
    final accountName = _selectedSaleLedgerAccount?.trim().toLowerCase();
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

    // Process Sales
    for (final voucher in _saleVouchersRaw) {
      final customerName = (voucher['customerName'] ?? '').toString().trim().toLowerCase();
      if (customerName != accountName) continue;

      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate))
        continue;

      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final items = voucher['items'];
      if (items is! List) continue;

      for (final item in items) {
        if (item is! Map) continue;
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) continue;

        if (_selectedSaleLedgerCompany != 'All Companies' &&
            _productInfoFor(productName).company != _selectedSaleLedgerCompany) {
          continue;
        }

        final storeName = (item['storeName'] ?? '').toString();
        final qty = _toDouble(item['qty']).toInt();
        final rate = _toDouble(item['rate']);
        final amount = _toDouble(item['amount']);

        lines.add(
          _SaleLedgerLineItem(
            invoiceNo: invoiceNo,
            date: date,
            storeName: storeName,
            productName: productName,
            qty: qty,
            rate: rate,
            amount: amount,
          ),
        );
      }
    }

    // Process Sale Returns
    for (final voucher in _saleReturnVouchersRaw) {
      final customerName = (voucher['customerName'] ?? '').toString().trim().toLowerCase();
      if (customerName != accountName) continue;

      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate))
        continue;

      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final items = voucher['items'];
      if (items is! List) continue;

      for (final item in items) {
        if (item is! Map) continue;
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) continue;

        if (_selectedSaleLedgerCompany != 'All Companies' &&
            _productInfoFor(productName).company != _selectedSaleLedgerCompany) {
          continue;
        }

        final storeName = (item['storeName'] ?? '').toString();
        final qty = _toDouble(item['qty']).toInt();
        final rate = _toDouble(item['rate']);
        final amount = _toDouble(item['amount']);

        lines.add(
          _SaleLedgerLineItem(
            invoiceNo: invoiceNo,
            date: date,
            storeName: storeName,
            productName: productName,
            qty: -qty, // Negative for returns
            rate: rate,
            amount: -amount, // Negative for returns
          ),
        );
      }
    }

    lines.sort((a, b) => a.date.compareTo(b.date));
    return lines;
  }

  Future<void> _loadPurchaseLedgerData() async {
    final accounts = await _fetchAccountsRaw();
    final sortedAccounts = List<Map<String, dynamic>>.from(accounts)
      ..sort((a, b) => (a['accountName'] ?? '')
          .toString()
          .compareTo((b['accountName'] ?? '').toString()));

    List<_ProductPurchaseDetailRow> rows = [];
    final accountName = _selectedPurchaseLedgerAccount;
    if (accountName != null && accountName.isNotEmpty) {
      final fromStr = _formatDate(_purchaseLedgerFromDate);
      final toStr = _formatDate(_purchaseLedgerToDate);

      final query = <String, String>{
        'fromDate': fromStr,
        'toDate': toStr,
      };

      try {
        final raw = await _apiClient.get('/accounts') as List;
        for (final a in raw) {
          final m = Map<String, dynamic>.from(a as Map);
          final name = (m['AcctName'] ?? '').toString();
          final id = (m['AcctID'] ?? '').toString();
          if (name == accountName && id.isNotEmpty) {
            query['accountId'] = id;
            break;
          }
        }
      } catch (_) {}

      if (_selectedPurchaseLedgerCompany != 'All Companies') {
        query['company'] = _selectedPurchaseLedgerCompany;
      }

      try {
        final data = await _apiClient
            .get('/reports/product-purchase', query: query) as List;
        rows = data.map((e) {
          final m = Map<String, dynamic>.from(e as Map);
          return _ProductPurchaseDetailRow(
            date: DateTime.tryParse(m['date']?.toString() ?? m['Date']?.toString() ?? '') ?? DateTime.now(),
            invoiceNo: (m['invoiceNo'] ?? m['InvoiceNo'] ?? '').toString(),
            productName: (m['productName'] ?? m['ProductName'] ?? '').toString(),
            company: (m['company'] ?? m['Company'] ?? '').toString(),
            storeName: (m['storeName'] ?? m['StoreName'] ?? '').toString(),
            accountName: (m['accountName'] ?? m['AcctName'] ?? m['AccountName'] ?? '').toString(),
            qty: (m['qty'] is num) ? (m['qty'] as num).toDouble() : double.tryParse(m['qty']?.toString() ?? '0') ?? 0,
            rate: (m['rate'] is num) ? (m['rate'] as num).toDouble() : double.tryParse(m['rate']?.toString() ?? '0') ?? 0,
            amount: (m['amount'] is num) ? (m['amount'] as num).toDouble() : double.tryParse(m['amount']?.toString() ?? '0') ?? 0,
            isReturn: m['isReturn'] == true || m['isReturn'] == 1,
          );
        }).toList();
      } catch (e) {
        debugPrint('[PurchaseLedger] Failed: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      _accountsRaw = sortedAccounts;
      _purchaseLedgerRows = rows;
      final accountNames = sortedAccounts
          .map((a) => (a['accountName'] ?? '').toString().trim());
      if (_selectedPurchaseLedgerAccount == null ||
          !accountNames.contains(_selectedPurchaseLedgerAccount)) {
        _selectedPurchaseLedgerAccount =
            accountNames.isEmpty ? null : accountNames.first;
      }
    });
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
    return _ProductStatementReport(
      openingBalance: _productStatementOpeningBalance,
      entries: _productStatementEntries,
    );
  }

  Future<void> _loadProductStatementData() async {
    if (_storeNameToId.isEmpty) {
      final stores = await _fetchStoresRaw();
      for (final s in stores) {
        final name = (s['name'] ?? '').toString().trim();
        final id = (s['id'] ?? '').toString();
        if (name.isNotEmpty && id.isNotEmpty) {
          _storeNameToId[name] = id;
        }
      }
    }

    final productName = _selectedStatementProduct;
    if (productName == null || productName.isEmpty) {
      if (!mounted) return;
      setState(() {
        _productStatementOpeningBalance = 0;
        _productStatementEntries = [];
      });
      return;
    }

    final productId = _productInfoMap.keys.contains(productName)
        ? await _resolveProductIdByName(productName)
        : null;

    if (productId == null) {
      if (!mounted) return;
      setState(() {
        _productStatementOpeningBalance = 0;
        _productStatementEntries = [];
      });
      return;
    }

    final storeId = _selectedProductStatementStore == 'All Stores'
        ? null
        : _storeNameToId[_selectedProductStatementStore];

    final fromStr = _formatDate(_productStatementFromDate);
    final toStr = _formatDate(_productStatementToDate);

    final query = <String, String>{
      'productId': productId,
      'fromDate': fromStr,
      'toDate': toStr,
      if (storeId != null) 'storeId': storeId,
    };

    try {
      final data = await _apiClient
          .get('/reports/product-statement', query: query) as Map<String, dynamic>;

      final opening = (data['openingBalance'] is num)
          ? (data['openingBalance'] as num).toInt()
          : int.tryParse(data['openingBalance'].toString()) ?? 0;

      final rawEntries = (data['entries'] as List? ?? []);
      final entries = rawEntries.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return _ProductStatementEntry(
          date: DateTime.tryParse(m['date']?.toString() ?? '') ?? DateTime.now(),
          type: (m['type'] ?? '').toString(),
          invoiceNo: (m['invoiceNo'] ?? '').toString(),
          accountName: (m['accountName'] ?? '').toString(),
          storeName: (m['storeName'] ?? '').toString(),
          rate: (m['rate'] is num)
              ? (m['rate'] as num).toDouble()
              : double.tryParse(m['rate'].toString()) ?? 0,
          qtyIn: (m['qtyIn'] is num)
              ? (m['qtyIn'] as num).toInt()
              : int.tryParse(m['qtyIn'].toString()) ?? 0,
          qtyOut: (m['qtyOut'] is num)
              ? (m['qtyOut'] as num).toInt()
              : int.tryParse(m['qtyOut'].toString()) ?? 0,
          balance: (m['balance'] is num)
              ? (m['balance'] as num).toInt()
              : int.tryParse(m['balance'].toString()) ?? 0,
        );
      }).toList();

      if (!mounted) return;
      setState(() {
        _productStatementOpeningBalance = opening;
        _productStatementEntries = entries;
      });
    } catch (e) {
      debugPrint('[ProductStatement] Failed: $e');
      if (!mounted) return;
      setState(() {
        _productStatementOpeningBalance = 0;
        _productStatementEntries = [];
      });
    }
  }

  final Map<String, String> _productIdByName = {};
  Future<String?> _resolveProductIdByName(String name) async {
    if (_productIdByName.containsKey(name)) return _productIdByName[name];
    try {
      final data = await _apiClient.get('/products');
      for (final p in (data as List)) {
        final m = Map<String, dynamic>.from(p as Map);
        final pname = (m['ProductName'] ?? m['productName'] ?? '').toString();
        final pid = (m['ProductID'] ?? m['productId'] ?? '').toString();
        if (pname.isNotEmpty && pid.isNotEmpty) {
          _productIdByName[pname] = pid;
        }
      }
    } catch (e) {
      debugPrint('[ProductStatement] Failed to fetch products: $e');
    }
    return _productIdByName[name];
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
      23, 59, 59,
    );

    final rows = <_ProfitReportRow>[];

    // 1. PROCESS SALES (Positive values)
    for (final voucher in _saleVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) continue;

      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final items = voucher['items'];
      if (items is! List) continue;

      for (final item in items) {
        if (item is! Map) continue;
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) continue;

        final info = _productInfoFor(productName);
        if (_selectedProfitReportCompany != 'All Companies' &&
            info.company != _selectedProfitReportCompany) continue;

        final qty = _toDouble(item['qty']).toInt();
        final rate = _toDouble(item['rate']);
        final amount = _toDouble(item['amount']);
        final discount = _toDouble(item['discountAmount']);
        final totalCost = info.purchasePrice * qty;

        rows.add(
          _ProfitReportRow(
            date: date,
            invoiceNo: invoiceNo,
            productName: productName,
            company: info.company,
            pricePerUnit: rate,
            qty: qty, // Positive
            amount: amount, // Positive
            discount: discount, // Positive
            costPerUnit: info.purchasePrice,
            totalCost: totalCost, // Positive
            profit: amount - discount - totalCost, // Positive
          ),
        );
      }
    }

    // 👇 2. PROCESS SALE RETURNS (Negative values)
    for (final voucher in _saleReturnVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || date.isBefore(fromDate) || date.isAfter(toDate)) continue;

      final invoiceNo = (voucher['voucherNo'] ?? '').toString();
      final items = voucher['items'];
      if (items is! List) continue;

      for (final item in items) {
        if (item is! Map) continue;
        final productName = (item['productName'] ?? '').toString().trim();
        if (productName.isEmpty) continue;

        final info = _productInfoFor(productName);
        if (_selectedProfitReportCompany != 'All Companies' &&
            info.company != _selectedProfitReportCompany) continue;

        final qty = _toDouble(item['qty']).toInt();
        final rate = _toDouble(item['rate']);
        final amount = _toDouble(item['amount']);
        final discount = _toDouble(item['discountAmount']);
        final totalCost = info.purchasePrice * qty;

        rows.add(
          _ProfitReportRow(
            date: date,
            invoiceNo: invoiceNo,
            productName: productName,
            company: info.company,
            pricePerUnit: rate,
            qty: -qty, // 👈 NEGATIVE
            amount: -amount, // 👈 NEGATIVE
            discount: -discount, // 👈 NEGATIVE
            costPerUnit: info.purchasePrice,
            totalCost: -totalCost, // 👈 NEGATIVE
            profit: -(amount - discount - totalCost), // 👈 NEGATIVE
          ),
        );
      }
    }

    rows.sort((a, b) => a.date.compareTo(b.date));
    return rows;
  }


  Future<void> _loadDayBookData() async {
    final purchaseList = await _fetchPurchaseVouchersRaw();
    final saleList = await _fetchSaleVouchersRaw();
    final saleReturnList = await _fetchSaleReturnVouchersRaw();

    List<Map<String, dynamic>> voucherList = [];
    try {
      final apiData = await _apiClient.get('/vouchers');
      voucherList = (apiData as List).map((json) {
        final map = Map<String, dynamic>.from(json);
        final isReceipt = map['RefType'] == 1;
        final customerName = isReceipt
            ? (map['FromAcctName'] ?? 'Unknown')
            : (map['ToAcctName'] ?? 'Unknown');
        return {
          'id': map['DetailID'].toString(),
          'voucherNo': map['VouchNo'] ?? '',
          'date': map['Date'] ?? '',
          'customerName': customerName,
          'address': '',
          'city': '',
          'amountReceived': map['amount'] ?? 0,
          'isPosted': map['IsPosted'] == 1,
        };
      }).toList();
    } catch (e) {
      debugPrint('[DayBook] Failed to load vouchers from API: $e');
    }

    debugPrint('[DayBook] Counts → sales=${saleList.length}, '
        'purchases=${purchaseList.length}, '
        'saleReturns=${saleReturnList.length}, '
        'vouchers=${voucherList.length}');

    final rows = <_DayBookRow>[];
    for (final item in saleList) {
      double total = _toDouble(item['totalAmount'] ?? item['Amount']);

      final discount = _toDouble(item['discount'] ?? item['Discount']);
      final customerName =
          (item['customerName'] ?? item['CustomerName'] ?? '').toString();
      final isPosted = item['isPosted'] == true || item['IsPosted'] == 1;
      rows.add(
        _DayBookRow(
          id: (item['id'] ?? item['voucherNo'] ?? '').toString(),
          invoiceNo: (item['voucherNo'] ?? item['InvoiceNo'] ?? '').toString(),
          date: DateTime.tryParse(
                  (item['date'] ?? item['Date'] ?? '').toString()) ??
              DateTime.now(),
          customerName: customerName,
          address: (item['address'] ?? item['Address'] ?? '').toString(),
          city: (item['city'] ?? item['City'] ?? '').toString(),
          amount: total,
          discount: discount,
          netAmount: (total - discount).clamp(0, double.infinity),
          type: 'sale',
          posted: isPosted ? 'Yes' : 'No',
        ),
      );
    }

    for (final item in saleReturnList) {
      double total = _toDouble(item['totalAmount'] ?? item['Amount']);

      final isPosted = item['isPosted'] == true || item['IsPosted'] == 1;
      rows.add(
        _DayBookRow(
          id: (item['id'] ?? item['voucherNo'] ?? '').toString(),
          invoiceNo: (item['voucherNo'] ?? item['InvoiceNo'] ?? '').toString(),
          date: DateTime.tryParse(
                  (item['date'] ?? item['Date'] ?? '').toString()) ??
              DateTime.now(),
          customerName:
              (item['customerName'] ?? item['CustomerName'] ?? '').toString(),
          address: (item['address'] ?? item['Address'] ?? '').toString(),
          city: (item['city'] ?? item['City'] ?? '').toString(),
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
      if (invoiceNo.startsWith('POR-')) continue;

      final total = _toDouble(item['totalAmount'] ?? item['Amount']);
      final discount = _toDouble(item['discount'] ?? item['Discount']);
      final customerName =
          (item['accountName'] ?? item['AcctName'] ?? '').toString();
      final isPosted = item['isPosted'] == true || item['IsPosted'] == 1;
      rows.add(
        _DayBookRow(
          id: (item['id'] ?? item['invoiceNo'] ?? '').toString(),
          invoiceNo: invoiceNo,
          date: DateTime.tryParse(
                  (item['date'] ?? item['Date'] ?? '').toString()) ??
              DateTime.now(),
          customerName: customerName,
          address: (item['address'] ?? item['Address'] ?? '').toString(),
          city: (item['city'] ?? item['City'] ?? '').toString(),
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

    if (!mounted) return;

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
    final vouchers = await _persistenceService.loadList<Map<String, dynamic>>(
      voucherKey,
      (json) => Map<String, dynamic>.from(json),
    );

    // FETCH OPENING BALANCE FROM DATABASE
    double dbOpening = 0.0;
    try {
      final formattedDate = _formatDate(_cashBookDate);
      final res = await _apiClient.get('/reports/closing-details?date=$formattedDate');
      dbOpening = _toDouble(res['openingAmount']);
    } catch (e) {
      debugPrint('[CashBook] Failed to fetch DB opening balance: $e');
    }

    if (!mounted) return;

    setState(() {
      _cashVouchersRaw = vouchers;
      _dbOpeningBalance = dbOpening; // 👈 Save it to state
    });
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

 _CashBookReport get _cashBookReport {
    // Use the selected date from the picker
    final activeDate = _dateOnly(_cashBookDate);
     
    // 👇 USE THE FETCHED DB BALANCE (Removed the duplicate declarations here)
    double openingBalance = _dbOpeningBalance; 

    final entries = <_CashBookEntry>[];

    bool isSameDay(DateTime date) =>
        date.year == activeDate.year &&
        date.month == activeDate.month &&
        date.day == activeDate.day;

    // Process Sales
    for (final sale in _saleVouchersRaw) {
      final cashReceived = _toDouble(sale['cashReceived']);
      if (cashReceived <= 0) continue;
      final date = DateTime.tryParse((sale['date'] ?? '').toString());
      if (date == null || !isSameDay(date)) continue;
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

    // Process Purchases
    for (final purchase in _purchaseVouchersRaw) {
      final cashPaid = _toDouble(purchase['cashPaid']);
      if (cashPaid <= 0) continue;
      final date = DateTime.tryParse((purchase['date'] ?? '').toString());
      if (date == null || !isSameDay(date)) continue;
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

    // Process Vouchers
    for (final voucher in _cashVouchersRaw) {
      final date = DateTime.tryParse((voucher['date'] ?? '').toString());
      if (date == null || !isSameDay(date)) continue;
      final amount = _toDouble(voucher['amountReceived']);
      if (amount <= 0) continue;
      final voucherNo = (voucher['voucherNo'] ?? '').toString();
      final normalizedNo = voucherNo.trim().toUpperCase();
      final isJournal = normalizedNo.startsWith('JV-');
      final isCashPaid = normalizedNo.startsWith('CP-');
      entries.add(
        _CashBookEntry(
          date: date,
          type: isJournal ? 'Journal' : (isCashPaid ? 'Cash Paid' : 'Cash Received'),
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
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Close Day?'),
        content: const Text('You will not be able to log in for this date again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true), 
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yes, Close Day')
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // 👇 Use actual data from the report
      final currentReport = _cashBookReport;
      double openingBal = currentReport.openingBalance; 
      double closingBal = currentReport.closingBalance; 

      await _apiClient.post('/reports/close-day', body: {
        'openingAmount': openingBal,
        'closingAmount': closingBal,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Day Closed Successfully!'), backgroundColor: Colors.green),
        );

        // Instantly log them out and send them back to the Login Page
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => LoginPage()),
          (route) => false,
        );
      }
    } catch (e) {
       debugPrint("🔥 FLUTTER CLOSE DAY ERROR: $e"); // 👈 ADD THIS
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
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
        try {
          if (row.type == 'sale') {
            await _postSaleEntry(row.invoiceNo);
          } else if (row.type == 'saleReturn') {
            await _postSaleReturnEntry(row.invoiceNo);
          } else if (row.type == 'purchase') {
            await _postPurchaseEntry(row.invoiceNo);
          } else {
            await _postVoucherEntry(row.id, row.invoiceNo);
          }
          await _loadDayBookData();
        }  catch (e) {
          // 👇 SHOW THE ERROR TO THE USER
          debugPrint('[DayBook Post Error] $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(backgroundColor: Colors.red, content: Text('Failed to post: $e')),
            );
          }
        }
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
          builder: (_) => PurchaseFormPage(
            mode: PurchaseFormMode.edit,
            initialVoucherId: row.id,
          ),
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
          builder: (_) =>
              const VouchersPage(initialSubmenu: VoucherSubmenu.voucherList),
        ),
      );
    }

    await _loadDayBookData();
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
    if (confirmed != true) return;

    if (row.type == 'purchase') {
      try {
        await _apiClient.delete('/purchases/${row.id}');
      } catch (e) {
        debugPrint('[Delete] ✗ Failed to delete purchase ${row.invoiceNo}: $e');
        return;
      }
      await _loadDayBookData();
      return;
    }

    if (row.type == 'sale' || row.type == 'saleReturn') {
      try {
        await _apiClient.delete('/invoices/${row.id}');
      } catch (e) {
        debugPrint('[Delete] ✗ Failed to delete ${row.invoiceNo}: $e');
      }
      await _loadDayBookData();
      return;
    }

    if (row.type == 'vouchers') {
      try {
        await _apiClient.delete('/vouchers/${row.id}');
        debugPrint('[Delete] ✓ Deleted voucher ${row.invoiceNo}');
      } catch (e) {
        debugPrint('[Delete] ✗ Failed to delete voucher ${row.invoiceNo}: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Delete failed: $e')),
          );
        }
        return;
      }
      await _loadDayBookData();
      return;
    }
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
                style:
                    pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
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
    await FilePicker.platform.saveFile(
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
          await _postVoucherEntry(row.id, row.invoiceNo);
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

  Future<T> _runExclusive<T>(Future<T> Function() action) {
    final result = _postingChain.then((_) => action());
    _postingChain = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _postSaleEntry(String voucherNo) {
    return _runExclusive(() => _postSaleEntryImpl(voucherNo));
  }

  Future<void> _postSaleEntryImpl(String voucherNo) async {
    final sales = await _fetchSaleVouchersRaw();
    Map<String, dynamic>? match;
    for (final entry in sales) {
      if ((entry['voucherNo'] ?? '').toString() == voucherNo) {
        match = entry;
        break;
      }
    }
    if (match == null || match['isPosted'] == true) {
      return;
    }

    final id = (match['id'] ?? '').toString();
    if (id.isEmpty) {
      debugPrint('[Post] Cannot post sale $voucherNo — no id');
      return;
    }

    try {
      await _apiClient.put('/invoices/$id/post', body: {'isPosted': true});
      debugPrint('[Post] ✓ Posted sale: $voucherNo (id=$id)');
    } catch (e) {
      debugPrint('[Post] ✗ Failed to post sale $voucherNo: $e');
      rethrow;
    }
  }

  Future<void> _postSaleReturnEntry(String voucherNo) {
    return _runExclusive(() => _postSaleReturnEntryImpl(voucherNo));
  }

  Future<void> _postSaleReturnEntryImpl(String voucherNo) async {
    final returns = await _fetchSaleReturnVouchersRaw();
    Map<String, dynamic>? match;
    for (final entry in returns) {
      if ((entry['voucherNo'] ?? '').toString() == voucherNo) {
        match = entry;
        break;
      }
    }
    if (match == null || match['isPosted'] == true) {
      return;
    }

    final id = (match['id'] ?? '').toString();
    if (id.isEmpty) {
      debugPrint('[Post] Cannot post sale return $voucherNo — no id');
      return;
    }

    try {
      await _apiClient.put('/invoices/$id/post', body: {'isPosted': true});
      debugPrint('[Post] ✓ Posted sale return: $voucherNo (id=$id)');
    } catch (e) {
      debugPrint('[Post] ✗ Failed to post sale return $voucherNo: $e');
      rethrow;
    }
  }

  Future<void> _postPurchaseEntry(String invoiceNo) {
    return _runExclusive(() => _postPurchaseEntryImpl(invoiceNo));
  }

  Future<void> _postPurchaseEntryImpl(String invoiceNo) async {
    final purchases = await _fetchPurchaseVouchersRaw();
    Map<String, dynamic>? match;
    
    // 👈 1. Find the matching purchase
    for (final entry in purchases) {
      if ((entry['invoiceNo'] ?? '').toString() == invoiceNo) {
        match = entry;
        break;
      }
    }

    // 👈 2. If not found or already posted, stop
    if (match == null || match['isPosted'] == true) {
      return;
    }

    // 👈 3. Extract ID and AcctID safely
    final id = (match['id'] ?? '').toString();
    final acctId = match['AcctID'] ?? match['acctId'] ?? match['AcctID']; 

    if (id.isEmpty) {
      debugPrint('[Post] Cannot post purchase $invoiceNo — no id');
      return;
    }

    try {
      // 👈 4. Post to the backend
      await _apiClient.post('/purchases/$id/post', body: {
        'isPosted': true,
        'AcctID': acctId, 
      });
      debugPrint('[Post] ✓ Posted purchase: $invoiceNo (id=$id)');
    } catch (e) {
      debugPrint('[Post] ✗ Failed to post purchase $invoiceNo: $e');
      rethrow;
    }
  }


  Future<void> _postVoucherEntry(String id, String voucherNo) {
    return _runExclusive(() => _postVoucherEntryImpl(id, voucherNo));
  }

 Future<void> _postVoucherEntryImpl(String id, String voucherNo) async {
    if (id.isEmpty) {
      debugPrint('[Post] Cannot post voucher $voucherNo — no id');
      return;
    }

    try {
      debugPrint('[Post] Attempting to post voucher $voucherNo (ID: $id)...');

      // 👈 CHANGE THIS LINE TO .put
      await _apiClient.put('/vouchers/$id/post');

      debugPrint('[Post] ✓ Posted voucher: $voucherNo (id=$id)');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voucher $voucherNo posted successfully!')),
        );
      }
    } catch (e)  {
      debugPrint('[Post] ✗ Failed to post voucher $voucherNo: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text('Error posting $voucherNo: $e'),
          ),
        );
      }
      rethrow;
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

    await _loadPurchaseOfProductData();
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

    await _loadPurchaseLedgerData();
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

    await _loadProductStatementData();
  }

  EdgeInsets _pagePad(BuildContext context) => EdgeInsets.all(
      Responsive.value(context, mobile: 8.0, tablet: 12.0, desktop: 16.0));

  // Caps a preferred field width so it never exceeds the visible card width.
  double _fw(double preferred) {
    final max = MediaQuery.sizeOf(context).width - 72;
    return preferred > max ? max : preferred;
  }

  @override
  Widget build(BuildContext context) {
    // 👇 Trigger load only ONCE without causing infinite rebuild loops
    if (_selectedSubmenu == ReportSubmenu.profitAndLoss && !_hasLoadedPl) {
      _hasLoadedPl = true;
      _loadProfitAndLossData();
    }
    if (_selectedSubmenu == ReportSubmenu.balanceSheet && !_hasLoadedBs) {
      _hasLoadedBs = true;
      _loadBalanceSheetData();
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          MenuHeader(section: MenuSection.reports),
          if (_selectedSubmenu == ReportSubmenu.dayBook)
            Padding(
              padding: _pagePad(context),
              child: _buildDayBookForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.cashBook)
            Padding(
              padding: _pagePad(context),
              child: _buildCashBookForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.stockReport)
            Padding(
              padding: _pagePad(context),
              child: _buildStockReportForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.saleOfProduct)
            Padding(
              padding: _pagePad(context),
              child: _buildSaleOfProductForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.purchaseOfProduct)
            Padding(
              padding: _pagePad(context),
              child: _buildPurchaseOfProductForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.saleLedger)
            Padding(
              padding: _pagePad(context),
              child: _buildSaleLedgerForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.purchaseLedger)
            Padding(
              padding: _pagePad(context),
              child: _buildPurchaseLedgerForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.profitReport)
            Padding(
              padding: _pagePad(context),
              child: _buildProfitReportForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.productStatement)
            Padding(
              padding: _pagePad(context),
              child: _buildProductStatementForm(),
            )
          else if (_selectedSubmenu == ReportSubmenu.profitAndLoss)
            Padding(
              padding: _pagePad(context),
              child: _buildProfitAndLossForm()
            )
          else if (_selectedSubmenu == ReportSubmenu.balanceSheet)
            Padding(
              padding: _pagePad(context),
              child: _buildBalanceSheetForm()
            )
          else
            Padding(
              padding: _pagePad(context),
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
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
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
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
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
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await _loadStockReportData();
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Filter'),
                ),
              ),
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

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Stock Report',
      fileName: 'stock_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedPath == null) {
      return;
    }

    try {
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

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Product Sale Report',
      fileName: 'product_sale_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedPath == null) {
      return;
    }

    try {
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
    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Product Statement',
      fileName: 'product_statement_$productSlug.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedPath == null) {
      return;
    }

    try {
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
      'Date',
      'Invoice No',
      'Product',
      'Company',
      'Store',
      'Account',
      'Qty',
      'Rate',
      'Amount',
    ];
    final detailRows = _productPurchaseDetails;
    final rows = detailRows
        .map((row) => [
              _formatDate(row.date),
              row.invoiceNo,
              row.isReturn ? '${row.productName} (Return)' : row.productName,
              row.company,
              row.storeName,
              row.accountName,
              row.qty.toStringAsFixed(
                  row.qty == row.qty.roundToDouble() ? 0 : 2),
              row.rate.toStringAsFixed(2),
              row.amount.toStringAsFixed(2),
            ])
        .toList();

    if (detailRows.isNotEmpty) {
      final totalQty =
          detailRows.fold<double>(0, (sum, row) => sum + row.qty);
      final totalAmount =
          detailRows.fold<double>(0, (sum, row) => sum + row.amount);
      rows.add([
        'Grand Total',
        '',
        '',
        '',
        '',
        '',
        totalQty.toStringAsFixed(
            totalQty == totalQty.roundToDouble() ? 0 : 2),
        '',
        totalAmount.toStringAsFixed(2),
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

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Product Purchase Report',
      fileName: 'product_purchase_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedPath == null) {
      return;
    }

    try {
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
      'Date',
      'Invoice No',
      'Store',
      'Product',
      'Qty',
      'SPrice',
      'Amount',
    ];

    final lineItems = _saleLedgerLineItems;
    final rows = lineItems
        .map((line) => [
              _formatDate(line.date),
              line.invoiceNo,
              line.storeName,
              line.qty < 0
                  ? '${line.productName} (Return)'
                  : line.productName,
              line.qty.toString(),
              line.rate.toStringAsFixed(2),
              line.amount.toStringAsFixed(2),
            ])
        .toList();

    if (lineItems.isNotEmpty) {
      final totalQty = lineItems.fold<int>(0, (sum, line) => sum + line.qty);
      final totalAmount = lineItems.fold<double>(0, (sum, line) => sum + line.amount);

      rows.add([
        'Grand Total',
        '',
        '',
        '',
        totalQty.toString(),
        '',
        totalAmount.toStringAsFixed(2),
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
    const headers = [
      'Date',
      'Invoice No',
      'Store',
      'Product',
      'Qty',
      'PPrice',
      'Amount',
    ];
    final detailRows = _purchaseLedgerRows;
    final rows = detailRows
        .map((row) => [
              _formatDate(row.date),
              row.invoiceNo,
              row.storeName,
              row.isReturn ? '${row.productName} (Return)' : row.productName,
              row.qty.toStringAsFixed(
                  row.qty == row.qty.roundToDouble() ? 0 : 2),
              row.rate.toStringAsFixed(2),
              row.amount.toStringAsFixed(2),
            ])
        .toList();

    if (detailRows.isNotEmpty) {
      final totalQty =
          detailRows.fold<double>(0, (sum, row) => sum + row.qty);
      final totalAmount =
          detailRows.fold<double>(0, (sum, row) => sum + row.amount);
      rows.add([
        'Grand Total',
        '',
        '',
        '',
        totalQty.toStringAsFixed(
            totalQty == totalQty.roundToDouble() ? 0 : 2),
        '',
        totalAmount.toStringAsFixed(2),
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
                width: _fw(220),
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_saleOfProductFromDate),
                  onTap: () => _pickSaleOfProductDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: _fw(220),
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_saleOfProductToDate),
                  onTap: () => _pickSaleOfProductDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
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
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await _loadSaleOfProductData();
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Filter'),
                ),
              ),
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
          LayoutBuilder(builder: (context, constraints) {
            final stacked = constraints.maxWidth < 760;
            final productPanel = SizedBox(
                  width: stacked ? double.infinity : 320,
                  height: stacked ? 360 : null,
                  child: Material( // 👈 FIXED: Replaced Container with Material
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Color(0xffdfe3ea)),
                    ),
                    clipBehavior: Clip.antiAlias,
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
                              if (value == null) return;
                              setState(() {
                                _selectedProductStatementStore = value;
                              });
                              _loadProductStatementData();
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
                              : ListView.builder( // 👈 FIXED: No longer needs Material wrapper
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
                                        _loadProductStatementData();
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
                );
            final statementPanel = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: _fw(200),
                            child: _buildDateField(
                              label: 'FROM DATE',
                              value: _formatDate(_productStatementFromDate),
                              onTap: () => _pickProductStatementDate(
                                isFromDate: true,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: _fw(200),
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
                                  : () async {
                                      await _loadProductStatementData();
                                      if (mounted) setState(() {});
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xff7c6fee),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: const Icon(Icons.filter_alt, size: 18),
                              label: const Text('Filter'),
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
                  );
            if (stacked) {
              return Column(
                children: [
                  productPanel,
                  const SizedBox(height: 16),
                  SizedBox(height: 560, child: statementPanel),
                ],
              );
            }
            return SizedBox(
              height: 560,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  productPanel,
                  const SizedBox(width: 16),
                  Expanded(child: statementPanel),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPurchaseOfProductForm() {
    // 👈 1. Ensure we filter out nulls or broken rows that might crash the UI
    final rows = _productPurchaseDetails; 

    final totalQty = rows.fold<double>(0, (sum, row) => sum + row.qty);
    final totalAmount = rows.fold<double>(0, (sum, row) => sum + row.amount);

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
                width: _fw(220),
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_purchaseOfProductFromDate),
                  onTap: () => _pickPurchaseOfProductDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: _fw(220),
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_purchaseOfProductToDate),
                  onTap: () => _pickPurchaseOfProductDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedPurchaseOfProductCompany,
                  decoration: const InputDecoration(
                    labelText: 'Company',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: ['All Companies', ..._stockCompanyNames]
                      .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedPurchaseOfProductCompany = value);
                    _loadPurchaseOfProductData();
                  },
                ),
              ),
              SizedBox(
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedPurchaseOfProductAccount,
                  decoration: const InputDecoration(
                    labelText: 'Account (Supplier)',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: ['All Accounts', ..._purchaseOfProductAccountNames]
                      .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedPurchaseOfProductAccount = value);
                    _loadPurchaseOfProductData();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _loadPurchaseOfProductData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('Filter'),
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openPurchaseOfProductPrintPreview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.print, size: 18),
                  label: const Text('Print Preview'),
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _exportPurchaseOfProductExcel,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1f9d55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
              border: Border.all(color: const Color(0xffdfe3ea)),
              color: const Color(0xfff0f3f7),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateColor.resolveWith((states) => const Color(0xffedf0f2)),
                columnSpacing: 20,
                horizontalMargin: 10,
                columns: const [
                  DataColumn(label: Text('Date')),
                  DataColumn(label: Text('Invoice No')),
                  DataColumn(label: Text('Product')),
                  DataColumn(label: Text('Company')),
                  DataColumn(label: Text('Store')),
                  DataColumn(label: Text('Account')),
                  DataColumn(label: Text('Qty')),
                  DataColumn(label: Text('Rate')),
                  DataColumn(label: Text('Amount')),
                ],
                rows: rows.isEmpty
                    ? const [
                        DataRow(
                          cells: [
                            DataCell(Text('No purchases in selected range')),
                            DataCell(Text('')), DataCell(Text('')), DataCell(Text('')),
                            DataCell(Text('')), DataCell(Text('')), DataCell(Text('0')),
                            DataCell(Text('0.00')), DataCell(Text('0.00')),
                          ],
                        ),
                      ]
                    : [
                        ...rows.map(
                          (row) => DataRow(
                            cells: [
                              DataCell(Text(_formatDate(row.date))),
                              DataCell(Text(row.invoiceNo)),
                              DataCell(Text(row.isReturn ? '${row.productName} (Return)' : row.productName)),
                              DataCell(Text(row.company)),
                              DataCell(Text(row.storeName)),
                              DataCell(Text(row.accountName)),
                              DataCell(Text(row.qty.toStringAsFixed(row.qty == row.qty.roundToDouble() ? 0 : 2))),
                              DataCell(Text(row.rate.toStringAsFixed(2))),
                              DataCell(Text(row.amount.toStringAsFixed(2))),
                            ],
                          ),
                        ),
                        DataRow(
                          color: WidgetStateProperty.all(const Color(0xffe2e8f0)),
                          cells: [
                            const DataCell(Text('Grand Total', style: TextStyle(fontWeight: FontWeight.w700))),
                            const DataCell(Text('')), const DataCell(Text('')), const DataCell(Text('')),
                            const DataCell(Text('')), const DataCell(Text('')),
                            DataCell(Text(totalQty.toStringAsFixed(totalQty == totalQty.roundToDouble() ? 0 : 2), style: const TextStyle(fontWeight: FontWeight.w700))),
                            const DataCell(Text('')),
                            DataCell(Text(totalAmount.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w700))),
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
    final totalAmount = lineItems.fold<double>(0, (sum, line) => sum + line.amount);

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
                width: _fw(220),
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_saleLedgerFromDate),
                  onTap: () => _pickSaleLedgerDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: _fw(220),
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_saleLedgerToDate),
                  onTap: () => _pickSaleLedgerDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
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
                    if (value == null) return;
                    setState(() {
                      _selectedSaleLedgerCompany = value;
                    });
                  },
                ),
              ),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await _loadSaleOfProductData();
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Filter'),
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
          LayoutBuilder(builder: (context, constraints) {
            final stacked = constraints.maxWidth < 700;
            final accountPanel = SizedBox(
                  width: stacked ? double.infinity : 260,
                  height: stacked ? 240 : null,
                  child: Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Color(0xffdfe3ea)),
                    ),
                    clipBehavior: Clip.antiAlias,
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
                                    return ListTile(
                                      dense: true,
                                      title: Text(name),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xffdbeafe),
                                      onTap: () {
                                        setState(() {
                                          _selectedSaleLedgerAccount = name;
                                        });
                                      },
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                );
            final tablePanel = Container(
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
                          DataColumn(label: Text('Date')),
                          DataColumn(label: Text('Invoice No')),
                          DataColumn(label: Text('Store')),
                          DataColumn(label: Text('Product')),
                          DataColumn(label: Text('Qty')),
                          DataColumn(label: Text('SPrice')),
                          DataColumn(label: Text('Amount')),
                        ],
                        rows: lineItems.isEmpty
                            ? const [
                                DataRow(
                                  cells: [
                                    DataCell(Text('No sales in selected range')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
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
                                      DataCell(Text(_formatDate(line.date))),
                                      DataCell(Text(line.invoiceNo)),
                                      DataCell(Text(line.storeName)),
                                      DataCell(Text(
                                        line.qty < 0
                                            ? '${line.productName} (Return)'
                                            : line.productName,
                                        style: TextStyle(
                                          color: line.qty < 0
                                              ? const Color(0xffdc2626)
                                              : null,
                                        ),
                                      )),
                                      DataCell(Text(
                                        line.qty.toString(),
                                        style: TextStyle(
                                          color: line.qty < 0
                                              ? const Color(0xffdc2626)
                                              : null,
                                        ),
                                      )),
                                      DataCell(Text(line.rate.toStringAsFixed(2))),
                                      DataCell(Text(
                                        line.amount.toStringAsFixed(2),
                                        style: TextStyle(
                                          color: line.amount < 0
                                              ? const Color(0xffdc2626)
                                              : null,
                                        ),
                                      )),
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
                                    const DataCell(Text('')),
                                    const DataCell(Text('')),
                                    const DataCell(Text('')),
                                    DataCell(
                                      Text(
                                        totalQty.toString(),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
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
                  );
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  accountPanel,
                  const SizedBox(height: 16),
                  tablePanel,
                ],
              );
            }
            return SizedBox(
              height: 500,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  accountPanel,
                  const SizedBox(width: 16),
                  Expanded(child: tablePanel),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPurchaseLedgerForm() {
    final rows = _purchaseLedgerRows;
    final totalQty = rows.fold<double>(0, (sum, row) => sum + row.qty);
    final totalAmount = rows.fold<double>(0, (sum, row) => sum + row.amount);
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
                width: _fw(220),
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_purchaseLedgerFromDate),
                  onTap: () => _pickPurchaseLedgerDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: _fw(220),
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_purchaseLedgerToDate),
                  onTap: () => _pickPurchaseLedgerDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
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
                  onPressed: _loadPurchaseLedgerData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('Filter'),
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
          LayoutBuilder(builder: (context, constraints) {
            final stacked = constraints.maxWidth < 700;
            final accountPanel = SizedBox(
                  width: stacked ? double.infinity : 260,
                  height: stacked ? 240 : null,
                  child: Material( // 👈 FIXED: Replaced Container with Material
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Color(0xffdfe3ea)),
                    ),
                    clipBehavior: Clip.antiAlias,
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
                              : ListView.builder( // 👈 FIXED: No longer needs Material wrapper
                                  itemCount: accountNames.length,
                                  itemBuilder: (context, index) {
                                    final name = accountNames[index];
                                    final isSelected =
                                        name == _selectedPurchaseLedgerAccount;
                                    return ListTile(
                                      dense: true,
                                      title: Text(name),
                                      selected: isSelected,
                                      selectedTileColor: const Color(0xffdbeafe),
                                      onTap: () {
                                        setState(() {
                                          _selectedPurchaseLedgerAccount =
                                              name;
                                        });
                                        _loadPurchaseLedgerData();
                                      },
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                );
            final tablePanel = Container(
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
                          DataColumn(label: Text('Date')),
                          DataColumn(label: Text('Invoice No')),
                          DataColumn(label: Text('Store')),
                          DataColumn(label: Text('Product')),
                          DataColumn(label: Text('Qty')),
                          DataColumn(label: Text('PPrice')),
                          DataColumn(label: Text('Amount')),
                        ],
                        rows: rows.isEmpty
                            ? const [
                                DataRow(
                                  cells: [
                                    DataCell(
                                        Text('No purchases in selected range')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('0')),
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
                                      DataCell(Text(row.invoiceNo)),
                                      DataCell(Text(row.storeName)),
                                      DataCell(Text(
                                        row.isReturn
                                            ? '${row.productName} (Return)'
                                            : row.productName,
                                        style: TextStyle(
                                          color: row.isReturn
                                              ? const Color(0xffdc2626)
                                              : null,
                                        ),
                                      )),
                                      DataCell(Text(
                                        row.qty.toStringAsFixed(
                                            row.qty == row.qty.roundToDouble()
                                                ? 0
                                                : 2),
                                        style: TextStyle(
                                          color: row.qty < 0
                                              ? const Color(0xffdc2626)
                                              : null,
                                        ),
                                      )),
                                      DataCell(
                                          Text(row.rate.toStringAsFixed(2))),
                                      DataCell(Text(
                                        row.amount.toStringAsFixed(2),
                                        style: TextStyle(
                                          color: row.amount < 0
                                              ? const Color(0xffdc2626)
                                              : null,
                                        ),
                                      )),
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
                                    const DataCell(Text('')),
                                    const DataCell(Text('')),
                                    const DataCell(Text('')),
                                    DataCell(
                                      Text(
                                        totalQty.toStringAsFixed(
                                            totalQty ==
                                                    totalQty.roundToDouble()
                                                ? 0
                                                : 2),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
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
                  );
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  accountPanel,
                  const SizedBox(height: 16),
                  tablePanel,
                ],
              );
            }
            return SizedBox(
              height: 500,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  accountPanel,
                  const SizedBox(width: 16),
                  Expanded(child: tablePanel),
                ],
              ),
            );
          }),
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
                width: _fw(220),
                child: _buildDateField(
                  label: 'FROM DATE',
                  value: _formatDate(_profitReportFromDate),
                  onTap: () => _pickProfitReportDate(isFromDate: true),
                ),
              ),
              SizedBox(
                width: _fw(220),
                child: _buildDateField(
                  label: 'TO DATE',
                  value: _formatDate(_profitReportToDate),
                  onTap: () => _pickProfitReportDate(isFromDate: false),
                ),
              ),
              SizedBox(
                width: _fw(260),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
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
                  onPressed: () async {
                    await _loadSaleOfProductData();
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Filter'),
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
                width: _fw(220),
                child: _buildDateField(
                  label: 'CURRENT DATE',
                  value: _formatDate(report.date),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _cashBookDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        _cashBookDate = picked;
                      });
                      // 👇 Reload data when date changes
                      await _loadCashBookData();
                      await _loadSaleOfProductData();
                      await _loadPurchaseOfProductData();
                    }
                  },
                ),
              ),

              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await _loadSaleOfProductData();
                    await _loadPurchaseOfProductData();
                    await _loadCashBookData();
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Filter'),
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
          LayoutBuilder(builder: (context, constraints) {
            final fromField = _buildDateField(
              label: 'FROM DATE',
              value: _formatDate(_dayBookFromDate),
              onTap: () => _pickDate(isFromDate: true),
            );
            final toField = _buildDateField(
              label: 'TO DATE',
              value: _formatDate(_dayBookToDate),
              onTap: () => _pickDate(isFromDate: false),
            );
            final accountField = _buildSelectField(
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
            );
            if (constraints.maxWidth < 640) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  fromField,
                  const SizedBox(height: 12),
                  toField,
                  const SizedBox(height: 12),
                  accountField,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: fromField),
                const SizedBox(width: 18),
                Expanded(child: toField),
                const SizedBox(width: 18),
                Expanded(child: accountField),
              ],
            );
          }),
          const SizedBox(height: 20),
          LayoutBuilder(builder: (context, constraints) {
            final toggles = [
              _buildEntryTypeToggle('SALE', 'sale'),
              _buildEntryTypeToggle('PURCHASE', 'purchase'),
              _buildEntryTypeToggle('VOUCHERS', 'vouchers'),
            ];
            final actions = [
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _loadDayBookData();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff7c6fee),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Filter'),
                ),
              ),
              const SizedBox(width: 12),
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
            ];
            if (constraints.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(spacing: 22, runSpacing: 10, children: toggles),
                  const SizedBox(height: 14),
                  Row(children: actions),
                ],
              );
            }
            return Row(
              children: [
                toggles[0],
                const SizedBox(width: 22),
                toggles[1],
                const SizedBox(width: 22),
                toggles[2],
                const Spacer(),
                ...actions,
              ],
            );
          }),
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
                    overflow: TextOverflow.ellipsis,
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
    Container( // ✅ Removed the [] here
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected
              ? const Color(0xff2d3d57)
              : const Color(0xff7d8596),
          width: 2,
        ), // ✅ Moved the comma and closing parenthesis here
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

  // 👇 THESE 4 METHODS WERE MOVED HERE FROM THE BOTTOM OF THE FILE
 Widget _buildProfitAndLossForm() {
    // Extract numbers safely
    final grossSales = _toDouble(_plData['grossSales']);
    final salesReturns = _toDouble(_plData['salesReturns']);
    final netSalesRevenue = _toDouble(_plData['netSalesRevenue']);
    
    final beginningInventory = _toDouble(_plData['beginningInventory']);
    final purchases = _toDouble(_plData['purchases']);
    final freightIn = _toDouble(_plData['freightIn']);
    final costOfGoodsAvailable = _toDouble(_plData['costOfGoodsAvailable']);
    final endingInventory = _toDouble(_plData['endingInventory']);
    final totalCogs = _toDouble(_plData['totalCogs']);
    
    final grossProfit = _toDouble(_plData['grossProfit']);
    
    final expenses = (_plData['expenses'] as List? ?? []);
    final totalOpex = _toDouble(_plData['totalOpex']);
    final operatingProfit = _toDouble(_plData['operatingProfit']);
    
    final otherIncome = _toDouble(_plData['otherIncome']);
    final interestExpense = _toDouble(_plData['interestExpense']);
    final netProfitBeforeTax = _toDouble(_plData['netProfitBeforeTax']);
    final incomeTax = _toDouble(_plData['incomeTax']);
    final netProfitAfterTax = _toDouble(_plData['netProfitAfterTax']);

    // Helper to build standard rows
    Widget row(String label, double amount, {bool isTotal = false, bool isNegative = false, bool isHeader = false}) {
      final valStr = amount == 0 && !isTotal ? '-' : amount.toStringAsFixed(2);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        color: isHeader ? const Color(0xfff1f5f9) : Colors.transparent,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: isTotal ? FontWeight.bold : (isHeader ? FontWeight.w700 : FontWeight.normal),
                  color: isHeader ? const Color(0xff1e293b) : const Color(0xff475569),
                ),
              ),
            ),
            Text(
              isNegative ? '($valStr)' : valStr, // Show in brackets if negative
              style: TextStyle(
                fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
                color: isNegative ? const Color(0xffdc2626) : const Color(0xff1e293b),
              ),
            ),
          ],
        ),
      );
    }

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
        children: [// 👇 UPDATED HEADER WITH PRINT BUTTON
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text('Profit & Loss Statement', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xff2d3d57))),
              ElevatedButton.icon(
                onPressed: () => _printProfitAndLoss(),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff2563eb), foregroundColor: Colors.white),
                icon: const Icon(Icons.print, size: 18),
                label: const Text('Print P&L'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(width: _fw(220), child: _buildDateField(label: 'FROM DATE', value: _formatDate(_plFromDate), onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: _plFromDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (picked != null) { setState(() => _plFromDate = picked); _loadProfitAndLossData(); }
              })),
              SizedBox(width: _fw(220), child: _buildDateField(label: 'TO DATE', value: _formatDate(_plToDate), onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: _plToDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (picked != null) { setState(() => _plToDate = picked); _loadProfitAndLossData(); }
              })),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _loadProfitAndLossData,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff7c6fee), foregroundColor: Colors.white),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Refresh'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // MAIN PROFIT & LOSS TABLE
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xffdfe3ea)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. REVENUE
                row('Gross Sales Revenue', grossSales, isHeader: true),
                row('Less: Sales Returns & Discounts', salesReturns, isNegative: true),
                row('NET SALES REVENUE', netSalesRevenue, isTotal: true),
                const Divider(height: 1),

                // 2. COGS
                row('Cost of Goods Sold (COGS)', 0, isHeader: true),
                row('Beginning Inventory', beginningInventory),
                row('Add: Purchases', purchases),
                row('Add: Freight / Transport Costs', freightIn),
                row('Cost of Goods Available for Sale', costOfGoodsAvailable, isTotal: true),
                row('Less: Ending Inventory', endingInventory, isNegative: true),
                row('TOTAL COST OF GOODS SOLD (COGS)', totalCogs, isTotal: true, isNegative: true),
                const Divider(height: 1),

                // 3. GROSS PROFIT
                row('GROSS PROFIT', grossProfit, isTotal: true),
                const Divider(height: 1),

                // 4. OPEX
                row('Operating Expenses (OPEX)', 0, isHeader: true),
                ...expenses.map((e) => row(e['name'] ?? '', _toDouble(e['amount']))),
                row('TOTAL OPERATING EXPENSES', totalOpex, isTotal: true, isNegative: true),
                const Divider(height: 1),

                // 5. OPERATING PROFIT
                row('OPERATING PROFIT / EBIT', operatingProfit, isTotal: true),
                const Divider(height: 1),

                // 6. OTHER INCOME & EXPENSES
                row('Other Income & Expenses', 0, isHeader: true),
                row('Add: Other Income', otherIncome),
                row('Less: Bank Interest / Loan Charges', interestExpense, isNegative: true),
                row('NET PROFIT BEFORE TAX', netProfitBeforeTax, isTotal: true),
                row('Less: Income Tax Expense', incomeTax, isNegative: true),
                const Divider(height: 1),

                // 7. NET INCOME
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  color: netProfitAfterTax >= 0 ? const Color(0xffdcfce7) : const Color(0xfffee2e2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'NET PROFIT AFTER TAX (NET INCOME)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: netProfitAfterTax >= 0 ? const Color(0xff15803d) : const Color(0xffdc2626),
                          ),
                        ),
                      ),
                      Text(
                        netProfitAfterTax.toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: netProfitAfterTax >= 0 ? const Color(0xff15803d) : const Color(0xffdc2626),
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

 Widget _buildBalanceSheetForm() {
    final assets = (_bsData['assets'] as List? ?? []);
    final liabilities = (_bsData['liabilities'] as List? ?? []);
    final equity = (_bsData['equity'] as List? ?? []);
    
    final totalAssets = _toDouble(_bsData['totalAssets']);
    final totalLiabilities = _toDouble(_bsData['totalLiabilities']);
    final totalEquity = _toDouble(_bsData['totalEquity']);

    // Helper to build grouped lists
    Widget buildSection(String title, List items, Color color, {bool isTotal = false, double total = 0}) {
      if (items.isEmpty && !isTotal) return const SizedBox.shrink();
      
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: color.withValues(alpha: 0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
                if (isTotal) Text(total.toStringAsFixed(2), style: TextStyle(fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(item['name'] ?? '', style: const TextStyle(color: Color(0xff475569)))),
                Text(_toDouble(item['amount']).toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w500)),
              ],
            ),
          )),
          const Divider(height: 1),
        ],
      );
    }

    // Filter lists by group
    final currentAssets = assets.where((a) => a['group'] == 'Current Assets').toList();
    final fixedAssets = assets.where((a) => a['group'] == 'Fixed Assets').toList();
    final currentLiabilities = liabilities.where((a) => a['group'] == 'Current Liabilities').toList();
    final longTermLiabilities = liabilities.where((a) => a['group'] == 'Long-Term Liabilities').toList();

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
        children: [ // 👇 UPDATED HEADER WITH PRINT BUTTON
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Text('Balance Sheet', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xff2d3d57))),
              ElevatedButton.icon(
                onPressed: () => _printBalanceSheet(),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff2563eb), foregroundColor: Colors.white),
                icon: const Icon(Icons.print, size: 18),
                label: const Text('Print Sheet'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              SizedBox(width: _fw(220), child: _buildDateField(label: 'AS OF DATE', value: _formatDate(_bsDate), onTap: () async {
                final picked = await showDatePicker(context: context, initialDate: _bsDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (picked != null) { setState(() => _bsDate = picked); _loadBalanceSheetData(); }
              })),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _loadBalanceSheetData,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff7c6fee), foregroundColor: Colors.white),
                  icon: const Icon(Icons.filter_alt, size: 18),
                  label: const Text('Refresh'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // TOP SUMMARY CARDS
          LayoutBuilder(builder: (context, constraints) {
            final cards = [
              _buildSummaryCard('Total Assets', totalAssets, const Color(0xff2563eb)),
              _buildSummaryCard('Total Liabilities', totalLiabilities, const Color(0xffdc2626)),
              _buildSummaryCard('Total Equity', totalEquity, const Color(0xff15803d)),
            ];
            if (constraints.maxWidth < 600) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cards[0],
                  const SizedBox(height: 12),
                  cards[1],
                  const SizedBox(height: 12),
                  cards[2],
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 16),
                Expanded(child: cards[1]),
                const SizedBox(width: 16),
                Expanded(child: cards[2]),
              ],
            );
          }),
          const SizedBox(height: 24),

          // TWO COLUMN LAYOUT
          LayoutBuilder(builder: (context, constraints) {
            final stacked = constraints.maxWidth < 700;
            final assetsPanel = Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xffdfe3ea))),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        color: const Color(0xff2563eb).withValues(alpha: 0.1),
                        child: const Row(
                          children: [Text('ASSETS', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xff2563eb)))],
                        ),
                      ),
                      buildSection('Current Assets', currentAssets, const Color(0xff2563eb)),
                      buildSection('Fixed / Non-Current Assets', fixedAssets, const Color(0xff2563eb)),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL ASSETS', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            Text(totalAssets.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
            final liabilitiesPanel = Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xffdfe3ea))),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        color: const Color(0xffdc2626).withValues(alpha: 0.1),
                        child: const Row(
                          children: [Text('LIABILITIES & OWNER\'S EQUITY', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xffdc2626)))],
                        ),
                      ),
                      buildSection('Current Liabilities', currentLiabilities, const Color(0xffdc2626)),
                      buildSection('Long-Term Liabilities', longTermLiabilities, const Color(0xffdc2626)),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('TOTAL LIABILITIES', style: TextStyle(fontWeight: FontWeight.w700)),
                            Text(totalLiabilities.toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      buildSection('Owner\'s Equity', equity, const Color(0xff15803d)),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(child: Text('TOTAL LIABILITIES & EQUITY', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                            Text((totalLiabilities + totalEquity).toStringAsFixed(2), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  assetsPanel,
                  const SizedBox(height: 16),
                  liabilitiesPanel,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: assetsPanel),
                const SizedBox(width: 16),
                Expanded(child: liabilitiesPanel),
              ],
            );
          }),
        ],
      ),
    );
  }


  Widget _buildSummaryCard(String title, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(amount.toStringAsFixed(2), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildBalanceSheetTable(String title, List data, double total, Color color) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: const Color(0xffdfe3ea)), borderRadius: BorderRadius.circular(8), color: Colors.white),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: color.withValues(alpha: 0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
                Text(total.toStringAsFixed(2), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
          ...data.map((item) => ListTile(
            dense: true,
            title: Text(item['name'] ?? ''),
            trailing: Text(_toDouble(item['amount']).toStringAsFixed(2)),
          )),
          if (data.isEmpty)
            const Padding(padding: EdgeInsets.all(12), child: Text('No data', style: TextStyle(color: Colors.grey))),
        ],
      ),
    );
  }
  // ============================================================================
  // PRINT PROFIT & LOSS
  // ============================================================================
  Future<void> _printProfitAndLoss() async {
    final doc = pw.Document();
    final title = 'Profit & Loss Statement (${_formatDate(_plFromDate)} to ${_formatDate(_plToDate)})';

    // Extract numbers safely
    final grossSales = _toDouble(_plData['grossSales']);
    final salesReturns = _toDouble(_plData['salesReturns']);
    final netSalesRevenue = _toDouble(_plData['netSalesRevenue']);
    final beginningInventory = _toDouble(_plData['beginningInventory']);
    final purchases = _toDouble(_plData['purchases']);
    final freightIn = _toDouble(_plData['freightIn']);
    final costOfGoodsAvailable = _toDouble(_plData['costOfGoodsAvailable']);
    final endingInventory = _toDouble(_plData['endingInventory']);
    final totalCogs = _toDouble(_plData['totalCogs']);
    final grossProfit = _toDouble(_plData['grossProfit']);
    final totalOpex = _toDouble(_plData['totalOpex']);
    final operatingProfit = _toDouble(_plData['operatingProfit']);
    final otherIncome = _toDouble(_plData['otherIncome']);
    final interestExpense = _toDouble(_plData['interestExpense']);
    final netProfitBeforeTax = _toDouble(_plData['netProfitBeforeTax']);
    final incomeTax = _toDouble(_plData['incomeTax']);
    final netProfitAfterTax = _toDouble(_plData['netProfitAfterTax']);
    final expenses = (_plData['expenses'] as List? ?? []);

    // Helper to build PDF rows
    pw.Widget pdfRow(String label, double amount, {bool isTotal = false, bool isNegative = false}) {
      final style = pw.TextStyle(
        fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
        fontSize: isTotal ? 11 : 10,
        color: isNegative ? PdfColors.red700 : PdfColors.black,
      );
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label, style: style),
            pw.Text(isNegative ? '(${amount.toStringAsFixed(2)})' : amount.toStringAsFixed(2), style: style),
          ],
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 16),
          pw.Divider(),
          pdfRow('Gross Sales Revenue', grossSales),
          pdfRow('Less: Sales Returns & Discounts', salesReturns, isNegative: true),
          pdfRow('NET SALES REVENUE', netSalesRevenue, isTotal: true),
          pw.Divider(),
          pdfRow('Beginning Inventory', beginningInventory),
          pdfRow('Add: Purchases', purchases),
          pdfRow('Add: Freight / Transport Costs', freightIn),
          pdfRow('Cost of Goods Available for Sale', costOfGoodsAvailable, isTotal: true),
          pdfRow('Less: Ending Inventory', endingInventory, isNegative: true),
          pdfRow('TOTAL COST OF GOODS SOLD (COGS)', totalCogs, isTotal: true, isNegative: true),
          pw.Divider(),
          pdfRow('GROSS PROFIT', grossProfit, isTotal: true),
          pw.Divider(),
          pdfRow('Operating Expenses (OPEX)', 0, isTotal: true),
          ...expenses.map((e) => pdfRow(e['name'] ?? '', _toDouble(e['amount']))),
          pdfRow('TOTAL OPERATING EXPENSES', totalOpex, isTotal: true, isNegative: true),
          pw.Divider(),
          pdfRow('OPERATING PROFIT / EBIT', operatingProfit, isTotal: true),
          pw.Divider(),
          pdfRow('Add: Other Income', otherIncome),
          pdfRow('Less: Bank Interest / Loan Charges', interestExpense, isNegative: true),
          pdfRow('NET PROFIT BEFORE TAX', netProfitBeforeTax, isTotal: true),
          pdfRow('Less: Income Tax Expense', incomeTax, isNegative: true),
          pw.Divider(thickness: 2),
          pw.Container(
            color: netProfitAfterTax >= 0 ? PdfColors.green100 : PdfColors.red100,
            padding: const pw.EdgeInsets.all(8),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('NET PROFIT AFTER TAX', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: netProfitAfterTax >= 0 ? PdfColors.green900 : PdfColors.red900)),
                pw.Text(netProfitAfterTax.toStringAsFixed(2), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: netProfitAfterTax >= 0 ? PdfColors.green900 : PdfColors.red900)),
              ],
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }

  // ============================================================================
  // PRINT BALANCE SHEET
  // ============================================================================
  Future<void> _printBalanceSheet() async {
    final doc = pw.Document();
    final title = 'Balance Sheet (As of ${_formatDate(_bsDate)})';

    final totalAssets = _toDouble(_bsData['totalAssets']);
    final totalLiabilities = _toDouble(_bsData['totalLiabilities']);
    final totalEquity = _toDouble(_bsData['totalEquity']);
    
    final assets = (_bsData['assets'] as List? ?? []);
    final liabilities = (_bsData['liabilities'] as List? ?? []);
    final equity = (_bsData['equity'] as List? ?? []);

    // Helper for section headers
    pw.Widget sectionHeader(String title) => pw.Container(
      padding: const pw.EdgeInsets.only(top: 3, bottom: 3, left: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey400))),
      child: pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
    );

    // Helper for standard items
    pw.Widget itemRow(String name, double amount) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 3, bottom: 3, left: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(name, style: const pw.TextStyle(fontSize: 10)),
          pw.Text(amount.toStringAsFixed(2), style: const pw.TextStyle(fontSize: 10)),
        ],
      ),
    );

    // Helper for totals
    pw.Widget totalRow(String name, double amount) => pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: PdfColors.grey600))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(name, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
          pw.Text(amount.toStringAsFixed(2), style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
        ],
      ),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 20),
          
          // TWO COLUMN LAYOUT
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // LEFT COLUMN: ASSETS
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    sectionHeader('ASSETS'),
                    pw.SizedBox(height: 8),
                    sectionHeader('Current Assets'),
                    ...assets.map((a) => itemRow(a['name'] ?? '', _toDouble(a['amount']))),
                    pw.SizedBox(height: 12),
                    totalRow('TOTAL ASSETS', totalAssets),
                  ],
                ),
              ),
              pw.SizedBox(width: 24),
              // RIGHT COLUMN: LIABILITIES & EQUITY
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    sectionHeader('LIABILITIES & OWNER\'S EQUITY'),
                    pw.SizedBox(height: 8),
                    sectionHeader('Current Liabilities'),
                    ...liabilities.map((l) => itemRow(l['name'] ?? '', _toDouble(l['amount']))),
                    pw.SizedBox(height: 8),
                    totalRow('TOTAL LIABILITIES', totalLiabilities),
                    pw.SizedBox(height: 16),
                    sectionHeader('Owner\'s Equity'),
                    ...equity.map((e) => itemRow(e['name'] ?? '', _toDouble(e['amount']))),
                    pw.SizedBox(height: 8),
                    totalRow('TOTAL LIABILITIES & EQUITY', totalLiabilities + totalEquity),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }
}

class _StockReportPrintPreviewPage extends StatelessWidget {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final String printedBy;
  final DateTime generatedAt;

  const _StockReportPrintPreviewPage({
    super.key,
    required this.title,
    required this.headers,
    required this.rows,
    required this.printedBy,
    required this.generatedAt,
  });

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

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Stock Report',
      fileName: 'stock_report.xlsx',
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
      bytes: bytes,
    );

    if (savedPath == null) {
      return;
    }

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