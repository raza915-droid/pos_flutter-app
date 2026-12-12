import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:pos_flutter_app/pages/account_management_page.dart' show Account;
import 'package:pos_flutter_app/pages/product_catalog_page.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/services/auth_service.dart';
import '../utils/invoice_pdf.dart';
import '../utils/responsive.dart';

enum SaleWindowMode {
  newSale,
  saleReturn,
  quotation,
  history,
  invoices,
}

class SalePage extends StatefulWidget {
  final SaleWindowMode initialMode;
  final ValueChanged<SaleWindowMode>? onModeChanged;
  final bool includeSaleReturns;

  const SalePage({
    super.key,
    this.initialMode = SaleWindowMode.newSale,
    this.onModeChanged,
    this.includeSaleReturns = true,
  });

  @override
  State<SalePage> createState() => _SalePageState();
}

class _SalePageState extends State<SalePage> {
  final ApiClient _apiClient = ApiClient();

  late SaleWindowMode _selectedMode;

  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _salesmanController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '0');
  final TextEditingController _rateController = TextEditingController(text: '0');
  final TextEditingController _lineDiscountPercentController = TextEditingController(text: '0');
  final TextEditingController _lineDiscountAmountController = TextEditingController(text: '0');
  final TextEditingController _amountController = TextEditingController(text: '0.00');
  final TextEditingController _cashReceivedController = TextEditingController(text: '0');
  final TextEditingController _searchController = TextEditingController();

  String _selectedFilter = 'All time';
  DateTime? _customFromDate;
  DateTime? _customToDate;
  String _selectedStatusFilter = 'All';

  final List<_SaleItem> _lineItems = [];
  final List<_SaleVoucher> _vouchers = [];
  final List<_SaleVoucher> _saleReturnReportVouchers = [];
  List<Map<String, dynamic>> _accounts = [];
  List<Product> _products = [];
  List<Map<String, dynamic>> _storesData = [];

  List<String> get _storeOptions => _storesData
      .map((item) => (item['name'] as String?)?.trim() ?? '')
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();

  List<String> get _productOptions => _products
      .map((product) => product.productName.trim())
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();

  String? _selectedCustomer;
  String? _selectedStore;
  String? _selectedProduct;
  int? _editingLineIndex;
  int? _editingVoucherIndex;
  int _voucherSeed = 1;
  bool _isUpdatingLineDiscount = false;

  static const _historyActionView = 'view';
  static const _historyActionEdit = 'edit';
  static const _historyActionDelete = 'delete';
  static const _historyActionPrint = 'print';

  @override
  void initState() {
    super.initState();
    _selectedMode = widget.initialMode;
    _salesmanController.text = 'Counter 01';
    _loadInitialData();
    _qtyController.addListener(_recalculateAmount);
    _rateController.addListener(_recalculateAmount);
    _lineDiscountPercentController.addListener(_onLineDiscountPercentChanged);
    _lineDiscountAmountController.addListener(_onLineDiscountAmountChanged);
    _cashReceivedController.addListener(_refresh);
    _searchController.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant SalePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode &&
        widget.initialMode != _selectedMode) {
      setState(() => _selectedMode = widget.initialMode);
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _salesmanController.dispose();
    _notesController.dispose();
    _qtyController.dispose();
    _rateController.dispose();
    _lineDiscountPercentController.dispose();
    _lineDiscountAmountController.dispose();
    _amountController.dispose();
    _cashReceivedController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  double get _totalAmount {
    final val = _lineItems.fold<double>(0.0, (sum, item) => sum + item.qty * item.rate);
    return val.isNaN ? 0.0 : val;
  }

  double get _discount {
    final val = _lineItems.fold<double>(0.0, (sum, item) => sum + item.discountAmount);
    return val.isNaN ? 0.0 : val;
  }

  double get _cashReceived => _parseDouble(_cashReceivedController.text);
  double get _netAmount => (_totalAmount - _discount);
  double get _balance => _netAmount - _cashReceived;
  String get _draftVoucherNo => 'SAL-${_voucherSeed.toString().padLeft(4, '0')}';

  List<String> get _customerNames => _accounts
      .map((item) => (item['accountName'] as String?)?.trim() ?? '')
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();

  double? get _previousRate {
    final customer = _selectedCustomer?.trim() ?? '';
    final product = _selectedProduct?.trim() ?? '';
    if (customer.isEmpty || product.isEmpty) return null;
    for (final voucher in _vouchers) {
      if (voucher.customerName.trim() != customer) continue;
      for (final item in voucher.items) {
        if (item.productName.trim() == product) return item.rate;
      }
    }
    return null;
  }

  String _modeTitle(SaleWindowMode mode) {
    switch (mode) {
      case SaleWindowMode.newSale: return 'New Sale';
      case SaleWindowMode.saleReturn: return 'Sale Return';
      case SaleWindowMode.quotation: return 'New Quotation';
      case SaleWindowMode.history: return 'Sale History';
      case SaleWindowMode.invoices: return 'Sale Invoices';
    }
  }

  String _modeSubtitle(SaleWindowMode mode) {
    switch (mode) {
      case SaleWindowMode.newSale: return 'Create a sale voucher, add items, and keep totals updated live.';
      case SaleWindowMode.saleReturn: return 'Record returned items and restock them.';
      case SaleWindowMode.quotation: return 'Prepare a price quotation for a customer.';
      case SaleWindowMode.history: return 'Review saved sale vouchers and reopen one for editing.';
      case SaleWindowMode.invoices: return 'Track invoice status and outstanding customer balances.';
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final data = await _apiClient.get('/accounts');
      final accounts = (data as List)
          .map((json) => Account.fromApi(Map<String, dynamic>.from(json as Map)))
          .map((account) => <String, dynamic>{
                'id': account.id,
                'accountName': account.accountName,
                'address': account.address,
                'phoneNo': account.phoneNo,
                'mobileNo': account.mobileNo,
              })
          .toList();

      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        if (_selectedCustomer != null && !_customerNames.contains(_selectedCustomer)) {
          _selectedCustomer = null;
          _addressController.clear();
          _phoneController.clear();
        }
      });
    } catch (_) {}
  }

  Future<void> _loadInitialData() async {
    await _loadStores();
    await _loadAccounts();
    await _loadProducts();
    await _loadVouchers();
    if (widget.includeSaleReturns) {
      await _loadSaleReturnReportVouchers();
    }
  }

  Future<void> _loadStores() async {
    try {
      final data = await _apiClient.get('/stores');
      final loadedStores = (data as List)
          .map((json) => Map<String, dynamic>.from(json as Map))
          .map((json) => {
                'id': (json['StoreID'] ?? '').toString(),
                'name': (json['Name'] ?? '').toString(),
                'location': (json['Location'] ?? '').toString(),
              })
          .toList();

      if (!mounted) return;
      setState(() {
        _storesData = loadedStores;

        if (_selectedStore == null) {
          final defaultId = AuthService().defaultStoreId;
          if (defaultId != null) {
            Map<String, dynamic>? match;
            for (final s in loadedStores) {
              if (s['id'] == defaultId) {
                match = s;
                break;
              }
            }
            if (match != null) {
              _selectedStore = match['name'] as String?;
            }
          }
        }
      });
    } catch (_) {}
  }

  Future<void> _loadProducts() async {
    try {
      final data = await _apiClient.get('/products');
      final loadedProducts = (data as List)
          .map((json) => Product.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) return;
      setState(() => _products = loadedProducts);
    } catch (e) {
      if (mounted) _showSnack('Failed to load products: $e');
    }
  }

  Future<void> _loadVouchers() async {
    List<_SaleVoucher> loadedVouchers = [];
    try {
      final data = await _apiClient.get('/invoices', query: {'dtcr': 'CR'});
      loadedVouchers = (data as List)
          .map((json) => _SaleVoucher.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
    } catch (e) {
      if (mounted) _showSnack('Failed to load sale vouchers: $e');
    }

    if (!mounted) return;
    var maxVoucherNo = 0;
    for (final voucher in loadedVouchers) {
      final text = voucher.voucherNo.trim();
      if (!text.startsWith('SAL-')) continue;
      final numberText = text.contains('-') ? text.split('-').last : text;
      final number = int.tryParse(numberText);
      if (number != null && number > maxVoucherNo) maxVoucherNo = number;
    }

    setState(() {
      _vouchers..clear()..addAll(loadedVouchers);
      _voucherSeed = maxVoucherNo + 1;
    });
  }

  Future<void> _loadSaleReturnReportVouchers() async {
    try {
      final data = await _apiClient.get('/invoices', query: {'dtcr': 'DT'});
      final returnVouchers = (data as List)
          .map((json) => _SaleVoucher.fromApi(Map<String, dynamic>.from(json as Map)))
          .map((voucher) => voucher.asSaleReturnReportEntry())
          .toList();

      if (!mounted) return;
      setState(() {
        _saleReturnReportVouchers..clear()..addAll(returnVouchers);
      });
    } catch (_) {}
  }

  Map<String, dynamic>? _findAccount(String name) {
    for (final account in _accounts) {
      if ((account['accountName'] ?? '').toString() == name) return account;
    }
    return null;
  }

  Product? _findProduct(String name) {
    for (final product in _products) {
      if (product.productName.trim() == name.trim()) return product;
    }
    return null;
  }

  void _onProductChanged(String? productName) {
    final selected = productName == null ? null : _findProduct(productName);
    setState(() {
      _selectedProduct = productName;
      if (selected != null) {
        _rateController.text = selected.salePrice.toStringAsFixed(
          selected.salePrice.truncateToDouble() == selected.salePrice ? 0 : 2,
        );
      }
    });
  }

  void _onCustomerChanged(String? accountName) {
    final selected = accountName == null ? null : _findAccount(accountName);
    final phoneNo = (selected?['phoneNo'] ?? '').toString().trim();
    final mobileNo = (selected?['mobileNo'] ?? '').toString().trim();

    setState(() {
      _selectedCustomer = accountName;
      _addressController.text = (selected?['address'] ?? '').toString();
      _phoneController.text = mobileNo.isNotEmpty ? mobileNo : phoneNo;
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _selectMode(SaleWindowMode mode) {
    setState(() => _selectedMode = mode);
    widget.onModeChanged?.call(mode);
    if (mode == SaleWindowMode.history || mode == SaleWindowMode.invoices) {
      _loadVouchers();
      if (widget.includeSaleReturns) _loadSaleReturnReportVouchers();
    }
  }

  double get _lineGrossAmount =>
      _parseDouble(_qtyController.text) * _parseDouble(_rateController.text);

  void _recalculateAmount() {
    final gross = _lineGrossAmount;
    if (!_isUpdatingLineDiscount) {
      final percent = _parseDouble(_lineDiscountPercentController.text);
      _isUpdatingLineDiscount = true;
      if (percent > 0) {
        _lineDiscountAmountController.text = (gross * percent / 100).toStringAsFixed(2);
      } else {
        _lineDiscountAmountController.text = '0.00';
      }
      _isUpdatingLineDiscount = false;
    }
    final discountAmount = _parseDouble(_lineDiscountAmountController.text);
    final net = (gross - discountAmount).clamp(0.0, double.infinity);
    _amountController.text = net.toStringAsFixed(2);
    _refresh();
  }

  void _onLineDiscountPercentChanged() {
    if (_isUpdatingLineDiscount) return;
    final gross = _lineGrossAmount;
    final percent = _parseDouble(_lineDiscountPercentController.text);
    _isUpdatingLineDiscount = true;
    if (percent > 0) {
      _lineDiscountAmountController.text = (gross * percent / 100).toStringAsFixed(2);
    } else {
      _lineDiscountAmountController.text = '0.00';
    }
    _isUpdatingLineDiscount = false;
    final discountAmount = _parseDouble(_lineDiscountAmountController.text);
    final net = (gross - discountAmount).clamp(0.0, double.infinity);
    _amountController.text = net.toStringAsFixed(2);
    _refresh();
  }

  void _onLineDiscountAmountChanged() {
    if (_isUpdatingLineDiscount) return;
    final gross = _lineGrossAmount;
    final discountAmount = _parseDouble(_lineDiscountAmountController.text);
    _isUpdatingLineDiscount = true;
    if (gross > 0) {
      _lineDiscountPercentController.text = (discountAmount / gross * 100).toStringAsFixed(2);
    } else {
      _lineDiscountPercentController.text = '0';
    }
    _isUpdatingLineDiscount = false;
    final net = (gross - discountAmount).clamp(0.0, double.infinity);
    _amountController.text = net.toStringAsFixed(2);
    _refresh();
  }

  void _addOrUpdateLine() {
    final productName = _selectedProduct?.trim() ?? '';
    final storeName = _selectedStore?.trim() ?? '';
    final qty = _parseInt(_qtyController.text);
    final rate = _parseDouble(_rateController.text);
    final discountPercent = _parseDouble(_lineDiscountPercentController.text);
    final discountAmount = _parseDouble(_lineDiscountAmountController.text);
    final amount = (qty * rate - discountAmount).clamp(0.0, double.infinity);

    if (storeName.isEmpty || productName.isEmpty || qty <= 0 || rate <= 0) {
      _showSnack('Select store and product, then enter valid qty and rate.');
      return;
    }

    final product = _findProduct(productName);
    final purchasePrice = product?.purchasePrice ?? 0.0;
    final storeMap = _storesData.firstWhere(
      (s) => (s['name'] ?? '').toString() == storeName,
      orElse: () => <String, dynamic>{},
    );
    final storeId = (storeMap['id'] ?? '').toString();

    final line = _SaleItem(
      productId: product?.id ?? '',
      productName: productName,
      storeName: storeName,
      storeId: storeId,
      qty: qty,
      rate: rate,
      discountPercent: discountPercent,
      discountAmount: discountAmount,
      amount: amount.toDouble(),
      purchasePrice: purchasePrice,
    );

    setState(() {
      if (_editingLineIndex != null) {
        _lineItems[_editingLineIndex!] = line;
      } else {
        _lineItems.add(line);
      }
      _clearLineInputs();
    });
  }

  void _editLine(int index) {
    final item = _lineItems[index];
    setState(() {
      _editingLineIndex = index;
      _selectedStore = item.storeName;
      _selectedProduct = item.productName;
      _qtyController.text = item.qty.toString();
      _rateController.text = item.rate.toStringAsFixed(
        item.rate.truncateToDouble() == item.rate ? 0 : 2,
      );
      _lineDiscountPercentController.text = item.discountPercent.toStringAsFixed(2);
      _lineDiscountAmountController.text = item.discountAmount.toStringAsFixed(2);
      _amountController.text = item.amount.toStringAsFixed(2);
    });
  }

  void _removeLine(int index) {
    setState(() {
      _lineItems.removeAt(index);
      if (_editingLineIndex == index) _clearLineInputs();
      else if (_editingLineIndex != null && _editingLineIndex! > index) {
        _editingLineIndex = _editingLineIndex! - 1;
      }
    });
  }

  void _clearLineInputs() {
    _editingLineIndex = null;
    _selectedProduct = null;
    _qtyController.text = '0';
    _rateController.text = '0';
    _lineDiscountPercentController.text = '0';
    _lineDiscountAmountController.text = '0';
    _amountController.text = '0.00';
  }

  void _startNewSale() {
    setState(() {
      _editingVoucherIndex = null;
      _selectedCustomer = null;
      _addressController.clear();
      _phoneController.clear();
      _notesController.clear();
      _cashReceivedController.text = '0';
      _lineItems.clear();
      _clearLineInputs();

      final defaultId = AuthService().defaultStoreId;
      if (defaultId != null) {
        Map<String, dynamic>? match;
        for (final s in _storesData) {
          if (s['id'] == defaultId) {
            match = s;
            break;
          }
        }
        _selectedStore = match != null ? (match['name'] as String?) : null;
      } else {
        _selectedStore = null;
      }
    });
  }

  Future<void> _saveSale() async {
    if (_editingVoucherIndex != null &&
        _editingVoucherIndex! < _vouchers.length &&
        _vouchers[_editingVoucherIndex!].isPosted) {
      _showSnack('This invoice is posted and locked for editing.');
      return;
    }
    final customerName = _selectedCustomer?.trim() ?? '';
    if (customerName.isEmpty) return _showSnack('Select a customer before saving the sale.');
    if (_lineItems.isEmpty) return _showSnack('Add at least one sale item before saving.');

    final acctId = (_findAccount(customerName)?['id'] ?? '').toString();
    if (acctId.isEmpty) return _showSnack('Could not find an account ID for this customer.');

    final isEdit = _editingVoucherIndex != null;
    final voucherNo = isEdit ? _vouchers[_editingVoucherIndex!].voucherNo : _draftVoucherNo;
    final existingId = isEdit ? _vouchers[_editingVoucherIndex!].id : '';

    final voucher = _SaleVoucher(
      id: existingId,
      acctId: acctId,
      voucherNo: voucherNo,
      customerName: customerName,
      address: _addressController.text.trim(),
      phone: _phoneController.text.trim(),
      salesman: _salesmanController.text.trim(),
      date: DateTime.now(),
      notes: _notesController.text.trim(),
      discount: _discount,
      cashReceived: _cashReceived,
      items: List<_SaleItem>.from(_lineItems),
    );

    try {
      if (isEdit && existingId.isNotEmpty) {
        await _apiClient.put('/invoices/$existingId', body: voucher.toApiBody());
      } else {
        await _apiClient.post('/invoices', body: voucher.toApiBody());
        _voucherSeed += 1;
      }
    } catch (e) {
      _showSnack('Failed to save sale: $e');
      return;
    }

    setState(() => _editingVoucherIndex = null);
    await _loadVouchers();
    if (!mounted) return;
    _showSnack('Sale saved successfully.');
    _selectMode(SaleWindowMode.history);
    _startNewSale();
  }

  void _loadVoucherForEdit(_SaleVoucher voucher) {
    if (voucher.isPosted) return _showSnack('This invoice is posted and locked for editing.');
    final index = _vouchers.indexOf(voucher);
    if (index < 0) return;

    setState(() {
      _editingVoucherIndex = index;
      _selectedCustomer = voucher.customerName;
      _addressController.text = voucher.address;
      _phoneController.text = voucher.phone;
      _salesmanController.text = voucher.salesman;
      _notesController.text = voucher.notes;
      _cashReceivedController.text = voucher.cashReceived.toStringAsFixed(2);
      _lineItems..clear()..addAll(voucher.items);
      _clearLineInputs();
      _selectedMode = SaleWindowMode.newSale;
    });
    widget.onModeChanged?.call(SaleWindowMode.newSale);
  }

  Future<void> _showVoucherDetails(_SaleVoucher voucher) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SaleInvoiceDetailsPage(voucher: voucher)),
    );
  }

  Future<void> _deleteVoucher(_SaleVoucher voucher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete sale invoice?'),
        content: Text('Invoice ${voucher.voucherNo} will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xffdc2626)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (voucher.id.isEmpty) return _showSnack('Cannot delete: this invoice has no ID.');

    try {
      await _apiClient.delete('/invoices/${voucher.id}');
    } catch (e) {
      _showSnack('Failed to delete sale invoice: $e');
      return;
    }
    if (_editingVoucherIndex != null && _vouchers[_editingVoucherIndex!].id == voucher.id) {
      _editingVoucherIndex = null;
    }
    await _loadVouchers();
    if (!mounted) return;
    _showSnack('Sale invoice deleted.');
  }

  Future<void> _printSpecificVoucher(_SaleVoucher voucher) async {
    final pdfItems = voucher.items
        .map((item) => {
              'name': item.productName,
              'qty': item.qty,
              'rate': item.rate,
              'amount': item.amount,
            })
        .toList();

    final auth = AuthService();
    final biz = auth.businessData ?? {};

    double prevBalance = 0.0;
    try {
      final accounts = await _apiClient.get('/accounts') as List;
      final customer = accounts.firstWhere(
        (a) => (a['AcctName'] ?? '').toString() == voucher.customerName,
        orElse: () => null,
      );
      if (customer != null) {
        prevBalance = double.tryParse(customer['Balance'].toString()) ?? 0.0;
      }
    } catch (_) {}

    final currentBal = prevBalance + voucher.netAmount - voucher.cashReceived;
    if (!mounted) return;

    InvoicePdf.showPreviewDialog(
      context: context,
      invoiceNo: voucher.voucherNo,
      customerName: voucher.customerName,
      customerAddress: voucher.address,
      customerPhone: voucher.phone,
      businessName: biz['BusinessName'] ?? 'POS PLUS',
      businessAddress: biz['Address'] ?? '',
      businessCity: biz['City'] ?? '',
      businessPhone: biz['Phone'] ?? '',
      date: DateTime.now(),
      items: pdfItems,
      totalAmount: voucher.totalAmount,
      discount: voucher.discount,
      netAmount: voucher.netAmount,
      cashReceived: voucher.cashReceived,
      previousBalance: prevBalance,
      currentBalance: currentBal,
    );
  }

  Future<void> _handleHistoryAction(String action, _SaleVoucher voucher) async {
    switch (action) {
      case _historyActionView: await _showVoucherDetails(voucher); break;
      case _historyActionEdit: _loadVoucherForEdit(voucher); break;
      case _historyActionDelete: await _deleteVoucher(voucher); break;
      case _historyActionPrint: await _printSpecificVoucher(voucher); break;
    }
  }

  bool _matchesDateFilter(_SaleVoucher voucher) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final vDate = DateTime(voucher.date.year, voucher.date.month, voucher.date.day);
    if (_selectedFilter == 'Today') return vDate == today;
    if (_selectedFilter == 'Yesterday') return vDate == today.subtract(const Duration(days: 1));
    if (_selectedFilter == 'Last 7 days') return vDate.isAfter(today.subtract(const Duration(days: 7)));
    if (_selectedFilter == 'This month') return vDate.month == today.month && vDate.year == today.year;
    if (_selectedFilter == 'Custom range') {
      if (_customFromDate == null || _customToDate == null) return true;
      return vDate.isAfter(_customFromDate!.subtract(const Duration(days: 1))) &&
             vDate.isBefore(_customToDate!.add(const Duration(days: 1)));
    }
    return true;
  }

  bool _matchesStatusFilter(_SaleVoucher voucher) {
    if (_selectedStatusFilter == 'Posted') return voucher.isPosted;
    if (_selectedStatusFilter == 'Unposted') return !voucher.isPosted;
    return true;
  }

  List<_SaleVoucher> _filteredVouchers({required bool invoiceOnly}) {
    final query = _searchController.text.trim().toLowerCase();
    final vouchers = widget.includeSaleReturns
        ? [..._vouchers, ..._saleReturnReportVouchers]
        : _vouchers;

    return vouchers.where((voucher) {
      final matchesQuery = query.isEmpty ||
          voucher.voucherNo.toLowerCase().contains(query) ||
          voucher.customerName.toLowerCase().contains(query) ||
          voucher.address.toLowerCase().contains(query);
      if (!matchesQuery) return false;
      if (invoiceOnly && voucher.isSaleReturn) return false;
      if (!_matchesDateFilter(voucher)) return false;
      if (!_matchesStatusFilter(voucher)) return false;
      return true;
    }).toList();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: Column(
              children: [
                Builder(builder: (context) {
                  final titleColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_modeTitle(_selectedMode),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xff2f3340))),
                      const SizedBox(height: 2),
                      Text(_modeSubtitle(_selectedMode),
                          style: const TextStyle(fontSize: 11, color: Color(0xff5d6778))),
                    ],
                  );
                  final modeButtons = Wrap(
                    alignment: Responsive.isMobile(context) ? WrapAlignment.start : WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    children: const [SaleWindowMode.newSale, SaleWindowMode.history, SaleWindowMode.invoices]
                        .map((mode) => _buildModeButton(mode))
                        .toList(),
                  );
                  if (Responsive.isMobile(context)) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        titleColumn,
                        const SizedBox(height: 6),
                        modeButtons,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: titleColumn),
                      const SizedBox(width: 16),
                      Flexible(child: modeButtons),
                    ],
                  );
                }),
                const SizedBox(height: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      color: const Color(0xfff6f8fb),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: KeyedSubtree(
                          key: ValueKey<SaleWindowMode>(_selectedMode),
                          child: _buildModeBody(),
                        ),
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
  }

  Widget _buildModeButton(SaleWindowMode mode) {
    final isSelected = _selectedMode == mode;
    late final IconData icon;
    switch (mode) {
      case SaleWindowMode.newSale: icon = Icons.point_of_sale; break;
      case SaleWindowMode.saleReturn: icon = Icons.assignment_return; break;
      case SaleWindowMode.quotation: icon = Icons.description_outlined; break;
      case SaleWindowMode.history: icon = Icons.history; break;
      case SaleWindowMode.invoices: icon = Icons.receipt_long_outlined; break;
    }

    return InkWell(
      onTap: () => _selectMode(mode),
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xffdcfce7) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? const Color(0xff22c55e) : const Color(0xffd6dce6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: isSelected ? const Color(0xff15803d) : const Color(0xff64748b)),
            const SizedBox(width: 8),
            Text(_modeTitle(mode),
                style: TextStyle(fontWeight: FontWeight.w700, color: isSelected ? const Color(0xff166534) : const Color(0xff334155))),
          ],
        ),
      ),
    );
  }

  Widget _buildModeBody() {
    switch (_selectedMode) {
      case SaleWindowMode.newSale: return _buildSaleEntryWindow();
      case SaleWindowMode.saleReturn:
      case SaleWindowMode.quotation: return const SizedBox.shrink();
      case SaleWindowMode.history:
        return _buildSaleListWindow(
          title: 'Recent Sale Vouchers',
          description: 'Search saved vouchers and reopen a sale for editing.',
          rows: _filteredVouchers(invoiceOnly: false),
          emptyTitle: 'No sale history yet',
          emptySubtitle: 'Saved sale vouchers will appear here.',
          invoiceOnly: false,
        );
      case SaleWindowMode.invoices:
        return _buildSaleListWindow(
          title: 'Invoice Register',
          description: 'Inspect billed sales and outstanding customer balances.',
          rows: _filteredVouchers(invoiceOnly: true),
          emptyTitle: 'No sale invoices available',
          emptySubtitle: 'Save a sale voucher to start your invoice register.',
          invoiceOnly: true,
        );
    }
  }

  Widget _buildSaleListWindow({
    required String title,
    required String description,
    required List<_SaleVoucher> rows,
    required String emptyTitle,
    required String emptySubtitle,
    required bool invoiceOnly,
  }) {
    final sales = rows.where((v) => !v.isSaleReturn).toList();
    final returns = rows.where((v) => v.isSaleReturn).toList();

    final totalSalesAmt = sales.fold<double>(0.0, (s, v) => s + v.totalAmount);
    final totalReturnsAmt = returns.fold<double>(0.0, (s, v) => s + v.totalAmount);

    Widget textCell(String text, {int flex = 1, TextAlign align = TextAlign.left, FontWeight weight = FontWeight.w500}) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(text, textAlign: align, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, fontWeight: weight, color: const Color(0xff2f3340))),
        ),
      );
    }

    Widget amountCell(double value) => textCell(value.toStringAsFixed(2), align: TextAlign.right, weight: FontWeight.w600);

    final listHeaderTitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xff243041))),
        const SizedBox(height: 4),
        Text(description, style: const TextStyle(fontSize: 12, color: Color(0xff5d6778))),
      ],
    );
    final listSearchRefresh = Builder(builder: (context) {
      final narrow = Responsive.isMobile(context);
      final searchField = TextFormField(
        controller: _searchController,
        decoration: _baseInputDecoration(hintText: 'Search invoice, customer, or address'),
      );
      final refreshButton = IconButton(
        onPressed: () {
          _loadVouchers();
          if (widget.includeSaleReturns) _loadSaleReturnReportVouchers();
        },
        icon: const Icon(Icons.refresh, color: Color(0xff0f8f83)),
        tooltip: 'Refresh',
      );
      return Row(
        mainAxisSize: narrow ? MainAxisSize.max : MainAxisSize.min,
        children: [
          narrow ? Expanded(child: searchField) : SizedBox(width: 280, child: searchField),
          const SizedBox(width: 8),
          refreshButton,
        ],
      );
    });

    return Padding(
      padding: EdgeInsets.all(Responsive.value(context, mobile: 8.0, tablet: 12.0, desktop: 16.0)),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xffd6dce6))),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: LayoutBuilder(builder: (context, constraints) {
                if (constraints.maxWidth < 700) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      listHeaderTitle,
                      const SizedBox(height: 12),
                      listSearchRefresh,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: listHeaderTitle),
                    listSearchRefresh,
                  ],
                );
              }),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  _buildFilterChip('All time'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Today'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Yesterday'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Last 7 days'),
                  const SizedBox(width: 8),
                  _buildFilterChip('This month'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Custom range'),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  const Icon(Icons.filter_alt, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  _buildStatusChip('All'),
                  const SizedBox(width: 8),
                  _buildStatusChip('Posted'),
                  const SizedBox(width: 8),
                  _buildStatusChip('Unposted'),
                ],
              ),
            ),
            if (rows.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.receipt_long_outlined, size: 40, color: Color(0xff94a3b8)),
                      const SizedBox(height: 12),
                      Text(emptyTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xff334155))),
                      const SizedBox(height: 6),
                      Text(emptySubtitle, style: const TextStyle(color: Color(0xff64748b))),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final tableWidth = constraints.maxWidth > 820 ? constraints.maxWidth : 820.0;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      primary: false,
                      child: SizedBox(
                        width: tableWidth,
                        child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                        decoration: BoxDecoration(color: const Color(0xffeef2f7), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xffd6dce6))),
                        child: Row(
                          children: [
                            textCell('Invoice', flex: 2, weight: FontWeight.w700),
                            textCell('Account', flex: 2, weight: FontWeight.w700),
                            textCell('Date', flex: 2, weight: FontWeight.w700),
                            textCell('Total', align: TextAlign.right, weight: FontWeight.w700),
                            textCell('Discount', align: TextAlign.right, weight: FontWeight.w700),
                            textCell('Net', align: TextAlign.right, weight: FontWeight.w700),
                            textCell('Cash', align: TextAlign.right, weight: FontWeight.w700),
                            textCell('Balance', align: TextAlign.right, weight: FontWeight.w700),
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final dateStr = row.date.toIso8601String().split('T').first;
                            return Container(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                              decoration: BoxDecoration(
                                color: row.isSaleReturn ? const Color(0xfffff1f2) : Colors.white,
                                border: Border.all(color: row.isSaleReturn ? const Color(0xfffecdd3) : const Color(0xffe2e8f0)),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  textCell(row.voucherNo, flex: 2),
                                  textCell(row.customerName, flex: 2),
                                  textCell(dateStr, flex: 2),
                                  amountCell(row.totalAmount),
                                  amountCell(row.discount),
                                  amountCell(row.netAmount),
                                  amountCell(row.cashReceived),
                                  amountCell(row.balance),
                                  SizedBox(
                                    width: 40,
                                    child: PopupMenuButton<String>(
                                      icon: const Icon(Icons.more_vert),
                                      onSelected: (action) => _handleHistoryAction(action, row),
                                      itemBuilder: (context) => [
                                        const PopupMenuItem(value: _historyActionView, child: Text('View')),
                                        const PopupMenuItem(value: _historyActionEdit, child: Text('Edit')),
                                        const PopupMenuItem(value: _historyActionPrint, child: Text('Print')),
                                        const PopupMenuItem(value: _historyActionDelete, child: Text('Delete')),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: const Color(0xffdff2e5), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xff9fd5b0))),
                        child: Row(
                          children: [
                            textCell('Totals', flex: 6, weight: FontWeight.w700),
                            amountCell(totalSalesAmt + totalReturnsAmt),
                            amountCell(0),
                            amountCell(totalSalesAmt + totalReturnsAmt),
                            amountCell(0),
                            amountCell(0),
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),
                    ],
                  ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) async {
        if (label == 'Custom range') {
          final picked = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
          );
          if (picked != null) {
            setState(() {
              _selectedFilter = label;
              _customFromDate = picked.start;
              _customToDate = picked.end;
            });
          }
        } else {
          setState(() {
            _selectedFilter = label;
            _customFromDate = null;
            _customToDate = null;
          });
        }
      },
      selectedColor: const Color(0xffe0e7ff),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xff4338ca) : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: isSelected ? const Color(0xffa5b4fc) : Colors.grey.shade300),
      ),
    );
  }

  Widget _buildStatusChip(String label) {
    final isSelected = _selectedStatusFilter == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) => setState(() => _selectedStatusFilter = label),
      selectedColor: const Color(0xffdcfce7),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xff15803d) : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: isSelected ? const Color(0xff86efac) : Colors.grey.shade300),
      ),
    );
  }

  Widget _buildSaleEntryWindow() {
    final currentUser = AuthService().currentUser;
    final canEditRate = currentUser?.hasPermission('sale_edit_rate') ?? true;
    final canApplyDiscount = currentUser?.hasPermission('sale_apply_discount') ?? true;

    final voucherField = _labeledStaticField(label: 'VOUCHER NO', value: _editingVoucherIndex != null ? _vouchers[_editingVoucherIndex!].voucherNo : _draftVoucherNo);
    final dateField = _labeledStaticField(label: 'DATE', value: _formatDate(DateTime.now()));
    final itemsField = _labeledStaticField(label: 'ITEMS', value: _lineItems.length.toString());
    final salesmanField = _labeledTextField(label: 'SALESMAN', controller: _salesmanController, hintText: 'Salesman name');
    final customerField = _labeledDropdown(label: 'CUSTOMER', value: _customerNames.contains(_selectedCustomer) ? _selectedCustomer : null, items: _customerNames, hintText: _customerNames.isEmpty ? 'No customers' : 'Select Customer', onChanged: _onCustomerChanged);
    final addressField = _labeledTextField(label: 'ADDRESS', controller: _addressController, hintText: 'Customer address');
    final phoneField = _labeledTextField(label: 'PHONE', controller: _phoneController, hintText: 'Phone number');
    final previousRateField = _labeledStaticField(label: 'PREVIOUS RATE', value: _previousRate != null ? _previousRate!.toStringAsFixed(2) : '-');
    final storeField = _labeledDropdown(label: 'STORE', value: _selectedStore, items: _storeOptions, hintText: _storeOptions.isEmpty ? 'No stores' : 'Select Store', onChanged: (value) => setState(() => _selectedStore = value));
    final productField = _labeledDropdown(label: 'SELECT PRODUCT', value: _selectedProduct, items: _productOptions, onChanged: _onProductChanged);
    final qtyField = _labeledTextField(label: 'QTY', controller: _qtyController, hintText: '0', keyboardType: const TextInputType.numberWithOptions(decimal: false));
    final rateField = _labeledTextField(label: 'RATE', controller: _rateController, hintText: '0.00', keyboardType: const TextInputType.numberWithOptions(decimal: true), readOnly: !canEditRate);
    final discPercentField = _labeledTextField(label: 'DISC %', controller: _lineDiscountPercentController, hintText: '0', keyboardType: const TextInputType.numberWithOptions(decimal: true), readOnly: !canApplyDiscount);
    final discAmountField = _labeledTextField(label: 'DISC RS', controller: _lineDiscountAmountController, hintText: '0.00', keyboardType: const TextInputType.numberWithOptions(decimal: true), readOnly: !canApplyDiscount);
    final amountField = _labeledTextField(label: 'AMOUNT', controller: _amountController, hintText: '0.00', readOnly: true);
    final addButton = ElevatedButton(onPressed: _addOrUpdateLine, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xffbbf7d0), foregroundColor: const Color(0xff166534), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))), child: Text(_editingLineIndex == null ? 'Add Item' : 'Update'));

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xffd6dce6))),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: LayoutBuilder(builder: (context, constraints) {
            final compact = constraints.maxWidth < 960;
            const gap = 8.0;
            final columns = constraints.maxWidth >= 600 ? 3 : 2;
            final cellWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
            Widget cell(Widget child, {bool full = false}) =>
                SizedBox(width: full ? constraints.maxWidth : cellWidth, child: child);

            final fieldRows = compact
                ? <Widget>[
                    Wrap(spacing: gap, runSpacing: gap, crossAxisAlignment: WrapCrossAlignment.end, children: [
                      cell(voucherField),
                      cell(dateField),
                      cell(itemsField),
                      cell(salesmanField),
                    ]),
                    const SizedBox(height: 8),
                    Wrap(spacing: gap, runSpacing: gap, crossAxisAlignment: WrapCrossAlignment.end, children: [
                      cell(customerField, full: columns == 2),
                      cell(addressField, full: columns == 2),
                      cell(phoneField),
                      cell(previousRateField),
                    ]),
                    const SizedBox(height: 8),
                    Wrap(spacing: gap, runSpacing: gap, crossAxisAlignment: WrapCrossAlignment.end, children: [
                      cell(storeField),
                      cell(productField, full: columns == 2),
                      cell(qtyField),
                      cell(rateField),
                      cell(discPercentField),
                      cell(discAmountField),
                      cell(amountField),
                      cell(SizedBox(height: 32, child: addButton)),
                    ]),
                  ]
                : <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              SizedBox(width: 150, child: voucherField),
                              const SizedBox(width: 8),
                              SizedBox(width: 150, child: dateField),
                              const SizedBox(width: 8),
                              SizedBox(width: 110, child: itemsField),
                              const SizedBox(width: 8),
                              Expanded(child: salesmanField),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: customerField),
                        const SizedBox(width: 8),
                        Expanded(child: addressField),
                        const SizedBox(width: 8),
                        SizedBox(width: 180, child: phoneField),
                        const SizedBox(width: 8),
                        SizedBox(width: 140, child: previousRateField),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(child: storeField),
                        const SizedBox(width: 8),
                        Expanded(flex: 2, child: productField),
                        const SizedBox(width: 8),
                        SizedBox(width: 110, child: qtyField),
                        const SizedBox(width: 8),
                        SizedBox(width: 110, child: rateField),
                        const SizedBox(width: 8),
                        SizedBox(width: 90, child: discPercentField),
                        const SizedBox(width: 8),
                        SizedBox(width: 100, child: discAmountField),
                        const SizedBox(width: 8),
                        SizedBox(width: 120, child: amountField),
                        const SizedBox(width: 8),
                        SizedBox(height: 32, width: 110, child: addButton),
                      ],
                    ),
                  ];

            final itemsPanel = _sectionPanel(
                  title: 'Sale Items',
                  child: _lineItems.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          decoration: BoxDecoration(color: const Color(0xfff8fafc), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xffe2e8f0))),
                          child: const Column(
                            children: [
                              Icon(Icons.shopping_basket_outlined, size: 26, color: Color(0xff94a3b8)),
                              SizedBox(height: 8),
                              Text('No products added yet', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xff475569))),
                              SizedBox(height: 2),
                              Text('Select a store and product, then add the line item.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xff64748b))),
                            ],
                          ),
                        )
                      : LayoutBuilder(builder: (context, tableConstraints) {
                          final tableWidth = tableConstraints.maxWidth > 760 ? tableConstraints.maxWidth : 760.0;
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            primary: false,
                            child: SizedBox(
                              width: tableWidth,
                              child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xffdbeafe), Color(0xffe0f2fe)], begin: Alignment.centerLeft, end: Alignment.centerRight),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xffbfdbfe)),
                              ),
                              child: const Row(
                                children: [
                                  Expanded(flex: 2, child: Text('Store', style: TextStyle(fontWeight: FontWeight.w700))),
                                  Expanded(flex: 3, child: Text('Product', style: TextStyle(fontWeight: FontWeight.w700))),
                                  Expanded(child: Text('Qty', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                                  Expanded(child: Text('Rate', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                                  Expanded(child: Text('Disc', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                                  Expanded(child: Text('Amount', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                                  SizedBox(width: 128),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                itemCount: _lineItems.length,
                                itemBuilder: (context, index) {
                                  final item = _lineItems[index];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 4),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(color: index.isEven ? const Color(0xfff8fbff) : const Color(0xfff4fff7), border: Border.all(color: index.isEven ? const Color(0xffdbeafe) : const Color(0xffd1fae5)), borderRadius: BorderRadius.circular(6)),
                                    child: Row(
                                      children: [
                                        Expanded(flex: 2, child: Text(item.storeName)),
                                        Expanded(flex: 3, child: Text(item.productName)),
                                        Expanded(child: Text(item.qty.toString(), textAlign: TextAlign.right)),
                                        Expanded(child: Text(item.rate.toStringAsFixed(2), textAlign: TextAlign.right)),
                                        Expanded(child: Text(item.discountAmount > 0 ? item.discountAmount.toStringAsFixed(2) : '-', textAlign: TextAlign.right)),
                                        Expanded(child: Text(item.amount.toStringAsFixed(2), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
                                        SizedBox(
                                          width: 128,
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              OutlinedButton.icon(onPressed: () => _editLine(index), icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('Edit'), style: OutlinedButton.styleFrom(foregroundColor: const Color(0xff0369a1), side: const BorderSide(color: Color(0xff7dd3fc)), backgroundColor: Colors.white)),
                                              const SizedBox(width: 6),
                                              IconButton(onPressed: () => _removeLine(index), icon: const Icon(Icons.delete_outline, color: Color(0xffdc2626))),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                            ),
                          );
                        }),
                );

            final notesAndActions = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('NOTES', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xff3c4051), letterSpacing: 0.4)),
                const SizedBox(height: 4),
                TextFormField(controller: _notesController, maxLines: 1, decoration: _baseInputDecoration(hintText: 'Add notes for this sale')),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FooterActionButton(icon: Icons.note_add, label: 'New', backgroundColor: const Color(0xffbbf7d0), foregroundColor: const Color(0xff166534), onPressed: _startNewSale),
                    _FooterActionButton(icon: Icons.refresh, label: 'Clear Line', backgroundColor: const Color(0xffdbeafe), foregroundColor: const Color(0xff1d4ed8), onPressed: _clearLineInputs),
                    _FooterActionButton(icon: Icons.history, label: 'History', backgroundColor: const Color(0xffe2e8f0), foregroundColor: const Color(0xff334155), onPressed: () => _selectMode(SaleWindowMode.history)),
                    _FooterActionButton(icon: Icons.save, label: 'Save', backgroundColor: const Color(0xff22c55e), foregroundColor: Colors.white, onPressed: _saveSale),
                  ],
                ),
              ],
            );
            final summaryColumn = Column(
              children: [
                _summaryField('TOTAL AMOUNT', _totalAmount),
                const SizedBox(height: 6),
                _summaryField('DISCOUNT', _discount),
                const SizedBox(height: 6),
                _summaryField('NET AMOUNT', _netAmount),
                const SizedBox(height: 6),
                _summaryField('CASH RECEIVED', _cashReceived, editableController: _cashReceivedController),
                const SizedBox(height: 6),
                _summaryField('BALANCE', _balance),
              ],
            );

            final content = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...fieldRows,
                const SizedBox(height: 10),
                if (compact) SizedBox(height: 320, child: itemsPanel) else Expanded(child: itemsPanel),
                const SizedBox(height: 10),
                if (compact) ...[
                  notesAndActions,
                  const SizedBox(height: 12),
                  summaryColumn,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: notesAndActions),
                      const SizedBox(width: 14),
                      SizedBox(width: 320, child: summaryColumn),
                    ],
                  ),
              ],
            );
            return compact ? SingleChildScrollView(child: content) : content;
          }),
        ),
      ),
    );
  }

  Widget _labeledStaticField({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xff3c4051), letterSpacing: 0.4)),
        const SizedBox(height: 4),
        Container(
          height: 32,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: const Color(0xfff8fafc), border: Border.all(color: const Color(0xffc4c8cf)), borderRadius: BorderRadius.circular(3)),
          child: Text(value, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xff1e293b))),
        ),
      ],
    );
  }

  Widget _sectionPanel({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xffdbe3ee))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xff334155))),
          const SizedBox(height: 6),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _labeledDropdown({required String label, required String? value, required List<String> items, String? hintText, required ValueChanged<String?> onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xff3c4051), letterSpacing: 0.4)),
        const SizedBox(height: 4),
        Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xffc4c8cf)), borderRadius: BorderRadius.circular(3)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : null,
              isExpanded: true,
              hint: Text(hintText ?? 'Select $label'),
              items: items.map((item) => DropdownMenuItem(value: item, child: Text(item, overflow: TextOverflow.ellipsis, maxLines: 1))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _labeledTextField({required String label, required TextEditingController controller, required String hintText, bool readOnly = false, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xff3c4051), letterSpacing: 0.4)),
        const SizedBox(height: 4),
        TextFormField(controller: controller, readOnly: readOnly, keyboardType: keyboardType, decoration: _baseInputDecoration(hintText: hintText)),
      ],
    );
  }

  Widget _summaryField(String label, double value, {TextEditingController? editableController}) {
    return Row(
      children: [
        Expanded(flex: 2, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        const SizedBox(width: 8),
        Flexible(
          flex: 3,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: editableController != null
                ? TextFormField(controller: editableController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: _baseInputDecoration())
                : Container(
                    height: 32,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(color: const Color(0xffe4e7ed), border: Border.all(color: const Color(0xffc4c8cf)), borderRadius: BorderRadius.circular(3)),
                    child: Text(value.toStringAsFixed(2)),
                  ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  double _parseDouble(String value) {
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return 0.0;
    return parsed;
  }

  int _parseInt(String value) => int.tryParse(value.trim()) ?? 0;
}

class _SaleItem {
  final String storeName;
  final String storeId;
  final String productId;
  final String productName;
  final int qty;
  final double rate;
  final double discountPercent;
  final double discountAmount;
  final double amount;
  final double purchasePrice;

  const _SaleItem({
    required this.storeName,
    this.storeId = '',
    this.productId = '',
    required this.productName,
    required this.qty,
    required this.rate,
    this.discountPercent = 0.0,
    this.discountAmount = 0.0,
    required this.amount,
    this.purchasePrice = 0.0,
  });

  Map<String, dynamic> toApiJson() => {
        'storeName': storeName,
        'storeId': storeId,
        'productId': productId,
        'qty': qty,
        'rate': rate,
        'discountPercent': discountPercent,
        'discountAmount': discountAmount,
        'amount': amount,
        'PPrice': purchasePrice,
      };

  factory _SaleItem.fromApi(Map<String, dynamic> json) {
    return _SaleItem(
      storeName: (json['StoreName'] ?? json['storeName'] ?? '').toString(),
      storeId: (json['storeid'] ?? json['storeId'] ?? '').toString(),
      productId: (json['ProductID'] ?? json['productId'] ?? '').toString(),
      productName: (json['ProductName'] ?? json['productName'] ?? '').toString(),
      qty: _toInt(json['Qty'] ?? json['qty']),
      rate: _toDouble(json['PricePerUnit'] ?? json['rate']),
      discountPercent: _toDouble(json['DiscountPercent'] ?? json['discountPercent']),
      discountAmount: _toDouble(json['Discount'] ?? json['discountAmount']),
      amount: _toDouble(json['Amount'] ?? json['amount']),
      purchasePrice: _toDouble(json['PPrice'] ?? json['purchasePrice']),
    );
  }
}

class _SaleVoucher {
  final String id;
  final String acctId;
  final String voucherNo;
  final String customerName;
  final String address;
  final String phone;
  final String salesman;
  final DateTime date;
  final String notes;
  final double discount;
  final double cashReceived;
  final double amount;
  final List<_SaleItem> items;

  const _SaleVoucher({
    this.id = '',
    this.acctId = '',
    required this.voucherNo,
    required this.customerName,
    required this.address,
    required this.phone,
    required this.salesman,
    required this.date,
    required this.notes,
    required this.discount,
    required this.cashReceived,
    this.amount = 0.0,
    required this.items,
    this.isPosted = false,
    this.isSaleReturn = false,
  });

  final bool isPosted;
  final bool isSaleReturn;

  Map<String, dynamic> toApiBody({String dtcr = 'CR'}) => {
        'voucherNo': voucherNo,
        'acctId': acctId,
        'address': address,
        'phone': phone,
        'salesman': salesman,
        'date': date.toIso8601String(),
        'notes': notes,
        'totalAmount': totalAmount.abs(),
        'discount': discount.abs(),
        'netAmount': netAmount.abs(),
        'cashReceived': cashReceived.abs(),
        'balance': balance.abs(),
        'dtcr': dtcr,
        'items': items.map((item) => item.toApiJson()).toList(),
      };

  factory _SaleVoucher.fromApi(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return _SaleVoucher(
      id: (json['InvoiceID'] ?? json['id'] ?? '').toString(),
      acctId: (json['AcctID'] ?? json['acctId'] ?? '').toString(),
      voucherNo: (json['voucherNo'] ?? json['InvoiceNo'] ?? '').toString(),
      customerName: (json['customerName'] ?? json['CustomerName'] ?? json['AcctName'] ?? '').toString(),
      address: (json['Address'] ?? json['address'] ?? '').toString(),
      phone: (json['Phone'] ?? json['phone'] ?? '').toString(),
      salesman: (json['Salesman'] ?? json['salesman'] ?? '').toString(),
      date: DateTime.tryParse((json['Date'] ?? json['date'] ?? '').toString()) ?? DateTime.now(),
      notes: (json['Remarks'] ?? json['notes'] ?? '').toString(),
      discount: _toDouble(json['Discount'] ?? json['discount']),
      cashReceived: _toDouble(json['cashReceived'] ?? json['AmntRecvd']),
      amount: _toDouble(json['totalAmount'] ?? json['Amount']),
      items: rawItems.whereType<Map>().map((item) => _SaleItem.fromApi(Map<String, dynamic>.from(item))).toList(),
      isPosted: json['IsPosted'] == 1 || json['IsPosted'] == true,
    );
  }

  _SaleVoucher asSaleReturnReportEntry() {
    return _SaleVoucher(
      id: id,
      acctId: acctId,
      voucherNo: voucherNo,
      customerName: customerName,
      address: address,
      phone: phone,
      salesman: salesman,
      date: date,
      notes: notes,
      discount: -discount.abs(),
      cashReceived: -cashReceived.abs(),
      amount: -amount.abs(),
      items: items.map((item) => _SaleItem(
                storeName: item.storeName,
                storeId: item.storeId,
                productId: item.productId,
                productName: item.productName,
                qty: item.qty,
                rate: item.rate,
                amount: -item.amount.abs(),
                purchasePrice: item.purchasePrice,
              )).toList(),
      isPosted: isPosted,
      isSaleReturn: true,
    );
  }

  double get totalAmount => amount != 0 ? amount : items.fold<double>(0.0, (sum, item) => sum + item.amount);
  double get netAmount => totalAmount - discount;
  double get balance => netAmount - cashReceived;
}

class SaleInvoiceDetailsPage extends StatelessWidget {
  final _SaleVoucher voucher;

  const SaleInvoiceDetailsPage({super.key, required this.voucher});

  Widget _summaryTile({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: const Color(0xffd5d9e2))),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: Color(0xff5a6274), fontWeight: FontWeight.w600, fontSize: 12))),
          Text(value, style: const TextStyle(color: Color(0xff222833), fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = voucher.date.toIso8601String().split('T').first;
    final totalItems = voucher.items.length;
    final totalQty = voucher.items.fold<int>(0, (sum, item) => sum + item.qty);
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xff0f8f83), foregroundColor: Colors.white, title: Text('Invoice ${voucher.voucherNo}')),
      body: SingleChildScrollView(
        padding: Responsive.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6), side: BorderSide(color: Colors.grey.shade300)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text('Date: $dateStr', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('Account: ${voucher.customerName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (voucher.address.trim().isNotEmpty) Text('Address: ${voucher.address.trim()}', style: const TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(border: Border.all(color: const Color(0xffd5d9e2)), borderRadius: BorderRadius.circular(4)),
                      child: Column(
                        children: [
                          Container(
                            color: const Color(0xfff4f6fb),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: const Row(
                              children: [
                                Expanded(flex: 4, child: Text('Product', style: TextStyle(fontWeight: FontWeight.w700))),
                                Expanded(child: Text('Qty', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                                Expanded(child: Text('Rate', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                                Expanded(child: Text('Amount', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700))),
                              ],
                            ),
                          ),
                          for (final item in voucher.items)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(flex: 4, child: Text(item.productName)),
                                  Expanded(child: Text(item.qty.toString(), textAlign: TextAlign.right)),
                                  Expanded(child: Text(item.rate.toStringAsFixed(2), textAlign: TextAlign.right)),
                                  Expanded(child: Text(item.amount.toStringAsFixed(2), textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600))),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _summaryTile(label: 'Total Items', value: totalItems.toString()),
            const SizedBox(height: 8),
            _summaryTile(label: 'Total Qty', value: totalQty.toString()),
            const SizedBox(height: 8),
            _summaryTile(label: 'Total Amount', value: voucher.totalAmount.toStringAsFixed(2)),
            const SizedBox(height: 8),
            _summaryTile(label: 'Discount', value: voucher.discount.toStringAsFixed(2)),
            const SizedBox(height: 8),
            _summaryTile(label: 'Net Amount', value: voucher.netAmount.toStringAsFixed(2)),
            const SizedBox(height: 8),
            _summaryTile(label: 'Cash Paid', value: voucher.cashReceived.toStringAsFixed(2)),
            const SizedBox(height: 8),
            _summaryTile(label: 'Balance', value: voucher.balance.toStringAsFixed(2)),
          ],
        ),
      ),
    );
  }
}

class _FooterActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  const _FooterActionButton({required this.icon, required this.label, required this.backgroundColor, required this.foregroundColor, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(backgroundColor: backgroundColor, foregroundColor: foregroundColor, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

InputDecoration _baseInputDecoration({String? hintText, Color? fillColor}) {
  return InputDecoration(
    hintText: hintText,
    isDense: true,
    filled: true,
    fillColor: fillColor ?? Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(3), borderSide: const BorderSide(color: Color(0xffc4c8cf))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(3), borderSide: const BorderSide(color: Color(0xffc4c8cf))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(3), borderSide: const BorderSide(color: Color(0xff22c55e))),
  );
}

double _toDouble(dynamic value) {
  if (value is num) {
    if (value.isNaN || value.isInfinite) return 0.0;
    return value.toDouble();
  }
  final parsed = double.tryParse((value ?? '0').toString());
  if (parsed == null || parsed.isNaN || parsed.isInfinite) return 0.0;
  return parsed;
}

int _toInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse((value ?? '0').toString()) ?? 0;
}