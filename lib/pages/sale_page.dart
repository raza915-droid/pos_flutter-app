import 'package:flutter/material.dart';
import 'package:pos_flutter_app/pages/product_catalog_page.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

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
    Key? key,
    this.initialMode = SaleWindowMode.newSale,
    this.onModeChanged,
    this.includeSaleReturns = false,
  }) : super(key: key);

  @override
  State<SalePage> createState() => _SalePageState();
}

class _SalePageState extends State<SalePage> {
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  static const String _accountsStorageKey = 'accounts';
  static const String _productsStorageKey = 'products';
  static const String _saleVouchersStorageKey = 'sale_vouchers';
  static const String _saleReturnVouchersStorageKey = 'sale_return_vouchers';

  late SaleWindowMode _selectedMode;

  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _salesmanController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '0');
  final TextEditingController _rateController =
      TextEditingController(text: '0');
  final TextEditingController _lineDiscountPercentController =
      TextEditingController(text: '0');
  final TextEditingController _lineDiscountAmountController =
      TextEditingController(text: '0');
  final TextEditingController _amountController =
      TextEditingController(text: '0.00');
  final TextEditingController _cashReceivedController =
      TextEditingController(text: '0');
  final TextEditingController _historySearchController =
      TextEditingController();
  final TextEditingController _invoiceSearchController =
      TextEditingController();

  DateTime? _historyFromDate;
  DateTime? _historyToDate;
  DateTime? _invoiceFromDate;
  DateTime? _invoiceToDate;

  final List<_SaleItem> _lineItems = [];
  final List<_SaleVoucher> _vouchers = [];
  final List<_SaleVoucher> _saleReturnReportVouchers = [];
  List<Map<String, dynamic>> _accounts = [];
  List<Product> _products = [];

  final List<String> _storeOptions = [
    'Main Store',
    'Warehouse',
    'Front Counter'
  ];

  List<String> get _productOptions {
    return _products
        .map((product) => product.productName.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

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
    _historySearchController.addListener(_refresh);
    _invoiceSearchController.addListener(_refresh);
  }

  @override
  void didUpdateWidget(covariant SalePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialMode != widget.initialMode &&
        widget.initialMode != _selectedMode) {
      setState(() {
        _selectedMode = widget.initialMode;
      });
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
    _historySearchController.dispose();
    _invoiceSearchController.dispose();
    super.dispose();
  }

  double get _totalAmount =>
      _lineItems.fold<double>(0, (sum, item) => sum + item.qty * item.rate);

  double get _discount =>
      _lineItems.fold<double>(0, (sum, item) => sum + item.discountAmount);

  double get _cashReceived => _parseDouble(_cashReceivedController.text);

  double get _netAmount => (_totalAmount - _discount).clamp(0, double.infinity);

  double get _balance => _netAmount - _cashReceived;

  String get _draftVoucherNo =>
      'SAL-${_voucherSeed.toString().padLeft(4, '0')}';

  List<String> get _customerNames {
    return _accounts
        .map((item) => (item['accountName'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  double? get _previousRate {
    final customer = _selectedCustomer?.trim() ?? '';
    final product = _selectedProduct?.trim() ?? '';
    if (customer.isEmpty || product.isEmpty) {
      return null;
    }
    for (final voucher in _vouchers) {
      if (voucher.customerName.trim() != customer) {
        continue;
      }
      for (final item in voucher.items) {
        if (item.productName.trim() == product) {
          return item.rate;
        }
      }
    }
    return null;
  }

  String _modeTitle(SaleWindowMode mode) {
    switch (mode) {
      case SaleWindowMode.newSale:
        return 'New Sale';
      case SaleWindowMode.saleReturn:
        return 'Sale Return';
      case SaleWindowMode.quotation:
        return 'New Quotation';
      case SaleWindowMode.history:
        return 'Sale History';
      case SaleWindowMode.invoices:
        return 'Sale Invoices';
    }
  }

  String _modeSubtitle(SaleWindowMode mode) {
    switch (mode) {
      case SaleWindowMode.newSale:
        return 'Create a sale voucher, add items, and keep totals updated live.';
      case SaleWindowMode.saleReturn:
        return 'Record returned items and restock them.';
      case SaleWindowMode.quotation:
        return 'Prepare a price quotation for a customer.';
      case SaleWindowMode.history:
        return 'Review saved sale vouchers and reopen one for editing.';
      case SaleWindowMode.invoices:
        return 'Track invoice status and outstanding customer balances.';
    }
  }

  Future<void> _loadAccounts() async {
    final scopedKey =
        await _businessContextService.scopedKey(_accountsStorageKey);
    final loadedAccounts =
        await _persistenceService.loadList<Map<String, dynamic>>(
      scopedKey,
      (json) => json,
    );
    final fallbackAccounts =
        loadedAccounts.isEmpty && scopedKey != _accountsStorageKey
            ? await _persistenceService.loadList<Map<String, dynamic>>(
                _accountsStorageKey,
                (json) => json,
              )
            : loadedAccounts;

    if (!mounted) {
      return;
    }

    setState(() {
      _accounts = fallbackAccounts;
      if (_selectedCustomer != null &&
          !_customerNames.contains(_selectedCustomer)) {
        _selectedCustomer = null;
        _addressController.clear();
        _phoneController.clear();
      }
    });
  }

  Future<void> _loadInitialData() async {
    await _loadAccounts();
    await _loadProducts();
    await _loadVouchers();
    if (widget.includeSaleReturns) {
      await _loadSaleReturnReportVouchers();
    }
  }

  Future<void> _loadProducts() async {
    final scopedKey =
        await _businessContextService.scopedKey(_productsStorageKey);
    final loadedProducts = await _persistenceService.loadList<Product>(
      scopedKey,
      (json) => Product.fromJson(json),
    );
    final fallbackProducts =
        loadedProducts.isEmpty && scopedKey != _productsStorageKey
            ? await _persistenceService.loadList<Product>(
                _productsStorageKey,
                (json) => Product.fromJson(json),
              )
            : loadedProducts;

    if (!mounted) {
      return;
    }

    setState(() {
      _products = fallbackProducts;
    });
  }

  Future<void> _loadVouchers() async {
    final scopedKey =
        await _businessContextService.scopedKey(_saleVouchersStorageKey);
    final loadedVouchers = await _persistenceService.loadList<_SaleVoucher>(
      scopedKey,
      (json) => _SaleVoucher.fromJson(json),
    );

    final fallbackVouchers =
        loadedVouchers.isEmpty && scopedKey != _saleVouchersStorageKey
            ? await _persistenceService.loadList<_SaleVoucher>(
                _saleVouchersStorageKey,
                (json) => _SaleVoucher.fromJson(json),
              )
            : loadedVouchers;

    if (!mounted) {
      return;
    }

    var maxVoucherNo = 0;
    for (final voucher in fallbackVouchers) {
      final text = voucher.voucherNo.trim();
      if (!text.startsWith('SAL-')) {
        continue;
      }
      final numberText = text.contains('-') ? text.split('-').last : text;
      final number = int.tryParse(numberText);
      if (number != null && number > maxVoucherNo) {
        maxVoucherNo = number;
      }
    }

    setState(() {
      _vouchers
        ..clear()
        ..addAll(fallbackVouchers);
      _voucherSeed = maxVoucherNo + 1;
    });
  }

  Future<void> _saveVouchers() async {
    final scopedKey =
        await _businessContextService.scopedKey(_saleVouchersStorageKey);
    await _persistenceService.saveList<_SaleVoucher>(
      scopedKey,
      _vouchers,
      (voucher) => voucher.toJson(),
    );
  }

  Future<void> _loadSaleReturnReportVouchers() async {
    final scopedKey =
        await _businessContextService.scopedKey(_saleReturnVouchersStorageKey);
    final returnVouchers =
        await _persistenceService.loadList<Map<String, dynamic>>(
      scopedKey,
      (json) => Map<String, dynamic>.from(json),
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _saleReturnReportVouchers
        ..clear()
        ..addAll(returnVouchers.map(_SaleVoucher.fromSaleReturnJson));
    });
  }

  Map<String, dynamic>? _findAccount(String name) {
    for (final account in _accounts) {
      final accountName = (account['accountName'] ?? '').toString();
      if (accountName == name) {
        return account;
      }
    }
    return null;
  }

  Product? _findProduct(String name) {
    for (final product in _products) {
      if (product.productName.trim() == name.trim()) {
        return product;
      }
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
    if (mounted) {
      setState(() {});
    }
  }

  void _selectMode(SaleWindowMode mode) {
    setState(() {
      _selectedMode = mode;
    });
    widget.onModeChanged?.call(mode);
  }

  double get _lineGrossAmount =>
      _parseDouble(_qtyController.text) * _parseDouble(_rateController.text);

  void _recalculateAmount() {
    final gross = _lineGrossAmount;
    if (!_isUpdatingLineDiscount) {
      final percent = _parseDouble(_lineDiscountPercentController.text);
      _isUpdatingLineDiscount = true;
      _lineDiscountAmountController.text =
          (gross * percent / 100).toStringAsFixed(2);
      _isUpdatingLineDiscount = false;
    }
    final discountAmount = _parseDouble(_lineDiscountAmountController.text);
    final net = (gross - discountAmount).clamp(0, double.infinity);
    _amountController.text = net.toStringAsFixed(2);
    _refresh();
  }

  void _onLineDiscountPercentChanged() {
    if (_isUpdatingLineDiscount) {
      return;
    }
    final gross = _lineGrossAmount;
    final percent = _parseDouble(_lineDiscountPercentController.text);
    _isUpdatingLineDiscount = true;
    _lineDiscountAmountController.text =
        (gross * percent / 100).toStringAsFixed(2);
    _isUpdatingLineDiscount = false;
    final discountAmount = _parseDouble(_lineDiscountAmountController.text);
    final net = (gross - discountAmount).clamp(0, double.infinity);
    _amountController.text = net.toStringAsFixed(2);
    _refresh();
  }

  void _onLineDiscountAmountChanged() {
    if (_isUpdatingLineDiscount) {
      return;
    }
    final gross = _lineGrossAmount;
    final discountAmount = _parseDouble(_lineDiscountAmountController.text);
    _isUpdatingLineDiscount = true;
    _lineDiscountPercentController.text =
        gross > 0 ? (discountAmount / gross * 100).toStringAsFixed(2) : '0';
    _isUpdatingLineDiscount = false;
    final net = (gross - discountAmount).clamp(0, double.infinity);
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
    final amount = (qty * rate - discountAmount).clamp(0, double.infinity);

    if (storeName.isEmpty || productName.isEmpty || qty <= 0 || rate <= 0) {
      _showSnack('Select store and product, then enter valid qty and rate.');
      return;
    }

    final line = _SaleItem(
      productName: productName,
      storeName: storeName,
      qty: qty,
      rate: rate,
      discountPercent: discountPercent,
      discountAmount: discountAmount,
      amount: amount.toDouble(),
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
      _lineDiscountPercentController.text =
          item.discountPercent.toStringAsFixed(2);
      _lineDiscountAmountController.text =
          item.discountAmount.toStringAsFixed(2);
      _amountController.text = item.amount.toStringAsFixed(2);
    });
  }

  void _removeLine(int index) {
    setState(() {
      _lineItems.removeAt(index);
      if (_editingLineIndex == index) {
        _clearLineInputs();
      } else if (_editingLineIndex != null && _editingLineIndex! > index) {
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
      _selectedStore = null;
      _addressController.clear();
      _phoneController.clear();
      _notesController.clear();
      _cashReceivedController.text = '0';
      _lineItems.clear();
      _clearLineInputs();
    });
  }

  void _saveSale() {
    if (_editingVoucherIndex != null &&
        _editingVoucherIndex! < _vouchers.length &&
        _vouchers[_editingVoucherIndex!].isPosted) {
      _showSnack('This invoice is posted and locked for editing.');
      return;
    }

    final customerName = _selectedCustomer?.trim() ?? '';
    if (customerName.isEmpty) {
      _showSnack('Select a customer before saving the sale.');
      return;
    }
    if (_lineItems.isEmpty) {
      _showSnack('Add at least one sale item before saving.');
      return;
    }

    final voucherNo = _editingVoucherIndex != null
        ? _vouchers[_editingVoucherIndex!].voucherNo
        : _draftVoucherNo;

    final voucher = _SaleVoucher(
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

    setState(() {
      if (_editingVoucherIndex != null) {
        _vouchers[_editingVoucherIndex!] = voucher;
      } else {
        _vouchers.insert(0, voucher);
        _voucherSeed += 1;
      }
      _editingVoucherIndex = null;
    });

    _saveVouchers();

    _showSnack('Sale saved successfully.');
    _selectMode(SaleWindowMode.history);
    _startNewSale();
  }

  void _loadVoucherForEdit(_SaleVoucher voucher) {
    if (voucher.isPosted) {
      _showSnack('This invoice is posted and locked for editing.');
      return;
    }

    final index = _vouchers.indexOf(voucher);
    if (index < 0) {
      return;
    }

    setState(() {
      _editingVoucherIndex = index;
      _selectedCustomer = voucher.customerName;
      _addressController.text = voucher.address;
      _phoneController.text = voucher.phone;
      _salesmanController.text = voucher.salesman;
      _notesController.text = voucher.notes;
      _cashReceivedController.text = voucher.cashReceived.toStringAsFixed(2);
      _lineItems
        ..clear()
        ..addAll(voucher.items);
      _clearLineInputs();
      _selectedMode = SaleWindowMode.newSale;
    });

    widget.onModeChanged?.call(SaleWindowMode.newSale);
  }

  Future<void> _showVoucherDetails(_SaleVoucher voucher) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SaleInvoiceDetailsPage(voucher: voucher),
      ),
    );
  }

  Future<void> _deleteVoucher(_SaleVoucher voucher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete sale invoice?'),
          content: Text('Invoice ${voucher.voucherNo} will be removed.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xffdc2626),
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _vouchers.removeWhere((item) => item.voucherNo == voucher.voucherNo);
      if (_editingVoucherIndex != null &&
          _editingVoucherIndex! >= _vouchers.length) {
        _editingVoucherIndex = null;
      }
    });

    await _saveVouchers();

    _showSnack('Sale invoice deleted.');
  }

  void _printSpecificVoucher(_SaleVoucher voucher) {
    _showSnack('Printing ${voucher.voucherNo}');
  }

  Future<void> _handleHistoryAction(String action, _SaleVoucher voucher) async {
    switch (action) {
      case _historyActionView:
        await _showVoucherDetails(voucher);
        break;
      case _historyActionEdit:
        _loadVoucherForEdit(voucher);
        break;
      case _historyActionDelete:
        await _deleteVoucher(voucher);
        break;
      case _historyActionPrint:
        _printSpecificVoucher(voucher);
        break;
    }
  }

  List<_SaleVoucher> _filteredVouchers(
    String query, {
    required bool invoiceOnly,
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    final normalized = query.trim().toLowerCase();
    final vouchers = widget.includeSaleReturns
        ? [..._vouchers, ..._saleReturnReportVouchers]
        : _vouchers;
    final source = invoiceOnly ? vouchers : vouchers;

    return source.where((voucher) {
      final matchesQuery = normalized.isEmpty ||
          voucher.voucherNo.toLowerCase().contains(normalized) ||
          voucher.customerName.toLowerCase().contains(normalized) ||
          voucher.address.toLowerCase().contains(normalized);
      if (!matchesQuery) {
        return false;
      }

      final voucherDate = DateTime(
        voucher.date.year,
        voucher.date.month,
        voucher.date.day,
      );
      if (fromDate != null && voucherDate.isBefore(fromDate)) {
        return false;
      }
      if (toDate != null && voucherDate.isAfter(toDate)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _pickDateFilter({
    required bool isFrom,
    required bool invoiceOnly,
  }) async {
    final current = invoiceOnly
        ? (isFrom ? _invoiceFromDate : _invoiceToDate)
        : (isFrom ? _historyFromDate : _historyToDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    final normalized = DateTime(picked.year, picked.month, picked.day);

    setState(() {
      if (invoiceOnly) {
        if (isFrom) {
          _invoiceFromDate = normalized;
        } else {
          _invoiceToDate = normalized;
        }
      } else {
        if (isFrom) {
          _historyFromDate = normalized;
        } else {
          _historyToDate = normalized;
        }
      }
    });
  }

  void _clearDateFilter({required bool invoiceOnly}) {
    setState(() {
      if (invoiceOnly) {
        _invoiceFromDate = null;
        _invoiceToDate = null;
      } else {
        _historyFromDate = null;
        _historyToDate = null;
      }
    });
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _modeTitle(_selectedMode),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xff2f3340),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _modeSubtitle(_selectedMode),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xff5d6778),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      // Sale Return/Quotation are separate pages (see dashboard_page.dart), not tabs here.
                      children: const [
                        SaleWindowMode.newSale,
                        SaleWindowMode.history,
                        SaleWindowMode.invoices,
                      ].map((mode) => _buildModeButton(mode)).toList(),
                    ),
                  ],
                ),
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
      case SaleWindowMode.newSale:
        icon = Icons.point_of_sale;
        break;
      case SaleWindowMode.saleReturn:
        icon = Icons.assignment_return;
        break;
      case SaleWindowMode.quotation:
        icon = Icons.description_outlined;
        break;
      case SaleWindowMode.history:
        icon = Icons.history;
        break;
      case SaleWindowMode.invoices:
        icon = Icons.receipt_long_outlined;
        break;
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
          border: Border.all(
            color:
                isSelected ? const Color(0xff22c55e) : const Color(0xffd6dce6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? const Color(0xff15803d)
                  : const Color(0xff64748b),
            ),
            const SizedBox(width: 8),
            Text(
              _modeTitle(mode),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isSelected
                    ? const Color(0xff166534)
                    : const Color(0xff334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeBody() {
    switch (_selectedMode) {
      case SaleWindowMode.newSale:
        return _buildSaleEntryWindow();
      // Handled by SaleReturnPage/QuotationPage instead (see dashboard_page.dart).
      case SaleWindowMode.saleReturn:
      case SaleWindowMode.quotation:
        return const SizedBox.shrink();
      case SaleWindowMode.history:
        return _buildSaleListWindow(
          title: 'Recent Sale Vouchers',
          description: 'Search saved vouchers and reopen a sale for editing.',
          queryController: _historySearchController,
          rows: _filteredVouchers(
            _historySearchController.text,
            invoiceOnly: false,
            fromDate: _historyFromDate,
            toDate: _historyToDate,
          ),
          emptyTitle: 'No sale history yet',
          emptySubtitle: 'Saved sale vouchers will appear here.',
          invoiceOnly: false,
          fromDate: _historyFromDate,
          toDate: _historyToDate,
        );
      case SaleWindowMode.invoices:
        return _buildSaleListWindow(
          title: 'Invoice Register',
          description:
              'Inspect billed sales and outstanding customer balances.',
          queryController: _invoiceSearchController,
          rows: _filteredVouchers(
            _invoiceSearchController.text,
            invoiceOnly: true,
            fromDate: _invoiceFromDate,
            toDate: _invoiceToDate,
          ),
          emptyTitle: 'No sale invoices available',
          emptySubtitle: 'Save a sale voucher to start your invoice register.',
          invoiceOnly: true,
          fromDate: _invoiceFromDate,
          toDate: _invoiceToDate,
        );
    }
  }

  Widget _buildSaleEntryWindow() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xffd6dce6)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 150,
                          child: _labeledStaticField(
                            label: 'VOUCHER NO',
                            value: _editingVoucherIndex != null
                                ? _vouchers[_editingVoucherIndex!].voucherNo
                                : _draftVoucherNo,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 150,
                          child: _labeledStaticField(
                            label: 'DATE',
                            value: _formatDate(DateTime.now()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 110,
                          child: _labeledStaticField(
                            label: 'ITEMS',
                            value: _lineItems.length.toString(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _labeledTextField(
                            label: 'SALESMAN',
                            controller: _salesmanController,
                            hintText: 'Salesman name',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _labeledDropdown(
                      label: 'CUSTOMER',
                      value: _customerNames.contains(_selectedCustomer)
                          ? _selectedCustomer
                          : null,
                      items: _customerNames,
                      hintText: _customerNames.isEmpty
                          ? 'No customers found'
                          : 'Select Customer',
                      onChanged: _onCustomerChanged,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _labeledTextField(
                      label: 'ADDRESS',
                      controller: _addressController,
                      hintText: 'Customer address',
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 180,
                    child: _labeledTextField(
                      label: 'PHONE',
                      controller: _phoneController,
                      hintText: 'Phone number',
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 140,
                    child: _labeledStaticField(
                      label: 'PREVIOUS RATE',
                      value: _previousRate != null
                          ? _previousRate!.toStringAsFixed(2)
                          : '-',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: _labeledDropdown(
                      label: 'STORE',
                      value: _selectedStore,
                      items: _storeOptions,
                      onChanged: (value) {
                        setState(() {
                          _selectedStore = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _labeledDropdown(
                      label: 'SELECT PRODUCT',
                      value: _selectedProduct,
                      items: _productOptions,
                      onChanged: _onProductChanged,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 110,
                    child: _labeledTextField(
                      label: 'QTY',
                      controller: _qtyController,
                      hintText: '0',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 110,
                    child: _labeledTextField(
                      label: 'RATE',
                      controller: _rateController,
                      hintText: '0.00',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 90,
                    child: _labeledTextField(
                      label: 'DISC %',
                      controller: _lineDiscountPercentController,
                      hintText: '0',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 100,
                    child: _labeledTextField(
                      label: 'DISC RS',
                      controller: _lineDiscountAmountController,
                      hintText: '0.00',
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 120,
                    child: _labeledTextField(
                      label: 'AMOUNT',
                      controller: _amountController,
                      hintText: '0.00',
                      readOnly: true,
                      fillColor: const Color(0xffe4e7ed),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 32,
                    width: 110,
                    child: ElevatedButton(
                      onPressed: _addOrUpdateLine,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffbbf7d0),
                        foregroundColor: const Color(0xff166534),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(
                          _editingLineIndex == null ? 'Add Item' : 'Update'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _sectionPanel(
                  title: 'Sale Items',
                  child: _lineItems.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          decoration: BoxDecoration(
                            color: const Color(0xfff8fafc),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xffe2e8f0)),
                          ),
                          child: const Column(
                            children: [
                              Icon(
                                Icons.shopping_basket_outlined,
                                size: 26,
                                color: Color(0xff94a3b8),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'No products added yet',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xff475569),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Select a store and product, then add the line item.',
                                style: TextStyle(color: Color(0xff64748b)),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xffdbeafe),
                                    Color(0xffe0f2fe)
                                  ],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: BorderRadius.circular(6),
                                border:
                                    Border.all(color: const Color(0xffbfdbfe)),
                              ),
                              child: const Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      'Store',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      'Product',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Qty',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Rate',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Disc',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      'Amount',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  SizedBox(width: 128),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Scrollbar(
                                thumbVisibility: true,
                                child: ListView.builder(
                                  padding: EdgeInsets.zero,
                                  itemCount: _lineItems.length,
                                  itemBuilder: (context, index) {
                                    final item = _lineItems[index];
                                    final tint = index.isEven
                                        ? const Color(0xfff8fbff)
                                        : const Color(0xfff4fff7);
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 4),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tint,
                                        border: Border.all(
                                          color: index.isEven
                                              ? const Color(0xffdbeafe)
                                              : const Color(0xffd1fae5),
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.03),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                              flex: 2,
                                              child: Text(item.storeName)),
                                          Expanded(
                                              flex: 3,
                                              child: Text(item.productName)),
                                          Expanded(
                                            child: Text(
                                              item.qty.toString(),
                                              textAlign: TextAlign.right,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              item.rate.toStringAsFixed(2),
                                              textAlign: TextAlign.right,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              item.discountAmount > 0
                                                  ? '${item.discountAmount.toStringAsFixed(2)}\n(${item.discountPercent.toStringAsFixed(1)}%)'
                                                  : '-',
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Color(0xff64748b)),
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              item.amount.toStringAsFixed(2),
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 128,
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _editLine(index),
                                                  icon: const Icon(
                                                      Icons.edit_outlined,
                                                      size: 16),
                                                  label: const Text('Edit'),
                                                  style:
                                                      OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        const Color(0xff0369a1),
                                                    side: const BorderSide(
                                                      color: Color(0xff7dd3fc),
                                                    ),
                                                    backgroundColor:
                                                        Colors.white,
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 10,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                IconButton(
                                                  onPressed: () =>
                                                      _removeLine(index),
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                    color: Color(0xffdc2626),
                                                  ),
                                                  tooltip: 'Remove',
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NOTES',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xff3c4051),
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 1,
                          decoration: _baseInputDecoration(
                            hintText: 'Add notes for this sale',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _FooterActionButton(
                              icon: Icons.note_add,
                              label: 'New',
                              backgroundColor: const Color(0xffbbf7d0),
                              foregroundColor: const Color(0xff166534),
                              onPressed: _startNewSale,
                            ),
                            _FooterActionButton(
                              icon: Icons.refresh,
                              label: 'Clear Line',
                              backgroundColor: const Color(0xffdbeafe),
                              foregroundColor: const Color(0xff1d4ed8),
                              onPressed: _clearLineInputs,
                            ),
                            _FooterActionButton(
                              icon: Icons.history,
                              label: 'History',
                              backgroundColor: const Color(0xffe2e8f0),
                              foregroundColor: const Color(0xff334155),
                              onPressed: () =>
                                  _selectMode(SaleWindowMode.history),
                            ),
                            _FooterActionButton(
                              icon: Icons.save,
                              label: 'Save',
                              backgroundColor: const Color(0xff22c55e),
                              foregroundColor: Colors.white,
                              onPressed: _saveSale,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(
                    width: 320,
                    child: Column(
                      children: [
                        _summaryField('TOTAL AMOUNT', _totalAmount),
                        const SizedBox(height: 6),
                        _summaryField('DISCOUNT', _discount),
                        const SizedBox(height: 6),
                        _summaryField('NET AMOUNT', _netAmount),
                        const SizedBox(height: 6),
                        _summaryField(
                          'CASH RECEIVED',
                          _cashReceived,
                          editableController: _cashReceivedController,
                        ),
                        const SizedBox(height: 6),
                        _summaryField('BALANCE', _balance),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaleListWindow({
    required String title,
    required String description,
    required TextEditingController queryController,
    required List<_SaleVoucher> rows,
    required String emptyTitle,
    required String emptySubtitle,
    required bool invoiceOnly,
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    final grandTotalAmount =
        rows.fold<double>(0, (sum, voucher) => sum + voucher.totalAmount);
    final grandDiscount =
        rows.fold<double>(0, (sum, voucher) => sum + voucher.discount);
    final grandNetAmount =
        rows.fold<double>(0, (sum, voucher) => sum + voucher.netAmount);
    final grandCashReceived =
        rows.fold<double>(0, (sum, voucher) => sum + voucher.cashReceived);
    final grandBalance =
        rows.fold<double>(0, (sum, voucher) => sum + voucher.balance);

    Widget textCell(
      String text, {
      int flex = 1,
      TextAlign align = TextAlign.left,
      FontWeight weight = FontWeight.w500,
      Color color = const Color(0xff2f3340),
    }) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            text,
            textAlign: align,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: weight,
              color: color,
            ),
          ),
        ),
      );
    }

    Widget amountCell(
      double value, {
      int flex = 1,
      FontWeight weight = FontWeight.w600,
      Color color = const Color(0xff2f3340),
    }) {
      return textCell(
        value.toStringAsFixed(2),
        flex: flex,
        align: TextAlign.right,
        weight: weight,
        color: color,
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xffd6dce6)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xff243041),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xff5d6778),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 280,
                    child: TextFormField(
                      controller: queryController,
                      decoration: _baseInputDecoration(
                        hintText: 'Search by invoice, customer, or address',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'FROM',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _dateFilterButton(
                    label:
                        fromDate == null ? 'Any date' : _formatDate(fromDate),
                    onTap: () => _pickDateFilter(
                      isFrom: true,
                      invoiceOnly: invoiceOnly,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'TO',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(width: 6),
                  _dateFilterButton(
                    label: toDate == null ? 'Any date' : _formatDate(toDate),
                    onTap: () => _pickDateFilter(
                      isFrom: false,
                      invoiceOnly: invoiceOnly,
                    ),
                  ),
                  if (fromDate != null || toDate != null) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () =>
                          _clearDateFilter(invoiceOnly: invoiceOnly),
                      icon: const Icon(Icons.clear, size: 16),
                      label: const Text('Clear'),
                    ),
                  ],
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xffe0f2fe),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xffbae6fd)),
                    ),
                    child: Text(
                      'Total Invoices: ${rows.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: Color(0xff0369a1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (rows.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        size: 40,
                        color: Color(0xff94a3b8),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        emptyTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xff334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        emptySubtitle,
                        style: const TextStyle(color: Color(0xff64748b)),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xffeef2f7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xffd6dce6)),
                        ),
                        child: Row(
                          children: [
                            textCell(
                              'Invoice',
                              flex: 2,
                              weight: FontWeight.w700,
                            ),
                            textCell(
                              'Account',
                              flex: 2,
                              weight: FontWeight.w700,
                            ),
                            textCell(
                              'Date',
                              flex: 2,
                              weight: FontWeight.w700,
                            ),
                            textCell(
                              'Total Amount',
                              align: TextAlign.right,
                              weight: FontWeight.w700,
                            ),
                            textCell(
                              'Discount',
                              align: TextAlign.right,
                              weight: FontWeight.w700,
                            ),
                            textCell(
                              'Net Amount',
                              align: TextAlign.right,
                              weight: FontWeight.w700,
                            ),
                            textCell(
                              'Cash Paid',
                              align: TextAlign.right,
                              weight: FontWeight.w700,
                            ),
                            textCell(
                              'Balance',
                              align: TextAlign.right,
                              weight: FontWeight.w700,
                            ),
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: rows.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final row = rows[index];
                            final dateStr =
                                row.date.toIso8601String().split('T').first;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 6),
                              decoration: BoxDecoration(
                                color: row.isSaleReturn
                                    ? const Color(0xfffff1f2)
                                    : Colors.white,
                                border: Border.all(
                                  color: row.isSaleReturn
                                      ? const Color(0xfffecdd3)
                                      : const Color(0xffe2e8f0),
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  textCell(
                                    row.voucherNo,
                                    flex: 2,
                                    weight: FontWeight.w600,
                                    color: row.isSaleReturn
                                        ? const Color(0xffbe123c)
                                        : const Color(0xff2f3340),
                                  ),
                                  textCell(row.customerName, flex: 2),
                                  textCell(dateStr, flex: 2),
                                  amountCell(row.totalAmount),
                                  amountCell(row.discount),
                                  amountCell(row.netAmount),
                                  amountCell(row.cashReceived),
                                  amountCell(row.balance),
                                  SizedBox(
                                    width: 40,
                                    child: row.isSaleReturn
                                        ? const Icon(Icons.assignment_return,
                                            color: Color(0xffe11d48))
                                        : PopupMenuButton<String>(
                                            icon: const Icon(Icons.more_vert),
                                            tooltip: 'Invoice actions',
                                            onSelected: (action) =>
                                                _handleHistoryAction(
                                                    action, row),
                                            itemBuilder: (context) => const [
                                              PopupMenuItem<String>(
                                                value: _historyActionView,
                                                child: ListTile(
                                                  dense: true,
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  leading: Icon(
                                                      Icons.visibility_outlined,
                                                      size: 18),
                                                  title: Text('View'),
                                                ),
                                              ),
                                              PopupMenuItem<String>(
                                                value: _historyActionEdit,
                                                child: ListTile(
                                                  dense: true,
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  leading: Icon(
                                                      Icons.edit_outlined,
                                                      size: 18),
                                                  title: Text('Edit'),
                                                ),
                                              ),
                                              PopupMenuItem<String>(
                                                value: _historyActionDelete,
                                                child: ListTile(
                                                  dense: true,
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  leading: Icon(
                                                      Icons.delete_outline,
                                                      size: 18),
                                                  title: Text('Delete'),
                                                ),
                                              ),
                                              PopupMenuItem<String>(
                                                value: _historyActionPrint,
                                                child: ListTile(
                                                  dense: true,
                                                  contentPadding:
                                                      EdgeInsets.zero,
                                                  leading: Icon(
                                                      Icons.print_outlined,
                                                      size: 18),
                                                  title: Text('Print'),
                                                ),
                                              ),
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
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xffdff2e5),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xff9fd5b0)),
                        ),
                        child: Row(
                          children: [
                            textCell(
                              'Grand Total',
                              flex: 6,
                              weight: FontWeight.w700,
                              color: const Color(0xff1b5e20),
                            ),
                            amountCell(
                              grandTotalAmount,
                              weight: FontWeight.w700,
                              color: const Color(0xff1b5e20),
                            ),
                            amountCell(
                              grandDiscount,
                              weight: FontWeight.w700,
                              color: const Color(0xff1b5e20),
                            ),
                            amountCell(
                              grandNetAmount,
                              weight: FontWeight.w700,
                              color: const Color(0xff1b5e20),
                            ),
                            amountCell(
                              grandCashReceived,
                              weight: FontWeight.w700,
                              color: const Color(0xff1b5e20),
                            ),
                            amountCell(
                              grandBalance,
                              weight: FontWeight.w700,
                              color: const Color(0xff1b5e20),
                            ),
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dateFilterButton(
      {required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xffc4c8cf)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today_outlined, size: 14),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _labeledStaticField({
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xff3c4051),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 32,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xfff8fafc),
            border: Border.all(color: const Color(0xffc4c8cf)),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xff1e293b),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionPanel({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xffdbe3ee)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xff334155),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _labeledDropdown({
    required String label,
    required String? value,
    required List<String> items,
    String? hintText,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xff3c4051),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xffc4c8cf)),
            borderRadius: BorderRadius.circular(3),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : null,
              isExpanded: true,
              hint: Text(hintText ?? 'Select $label'),
              items: items
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _labeledTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    bool readOnly = false,
    Color? fillColor,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xff3c4051),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: keyboardType,
          decoration: _baseInputDecoration(
            hintText: hintText,
            fillColor: fillColor,
          ),
        ),
      ],
    );
  }

  Widget _summaryField(
    String label,
    double value, {
    TextEditingController? editableController,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 180,
          child: editableController != null
              ? TextFormField(
                  controller: editableController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: _baseInputDecoration(),
                )
              : Container(
                  height: 32,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xffe4e7ed),
                    border: Border.all(color: const Color(0xffc4c8cf)),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(value.toStringAsFixed(2)),
                ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  double _parseDouble(String value) {
    return double.tryParse(value.trim()) ?? 0;
  }

  int _parseInt(String value) {
    return int.tryParse(value.trim()) ?? 0;
  }
}

class _SaleItem {
  final String storeName;
  final String productName;
  final int qty;
  final double rate;
  final double discountPercent;
  final double discountAmount;
  final double amount;

  const _SaleItem({
    required this.storeName,
    required this.productName,
    required this.qty,
    required this.rate,
    this.discountPercent = 0,
    this.discountAmount = 0,
    required this.amount,
  });

  Map<String, dynamic> toJson() => {
        'storeName': storeName,
        'productName': productName,
        'qty': qty,
        'rate': rate,
        'discountPercent': discountPercent,
        'discountAmount': discountAmount,
        'amount': amount,
      };

  factory _SaleItem.fromJson(Map<String, dynamic> json) {
    return _SaleItem(
      storeName: (json['storeName'] ?? '').toString(),
      productName: (json['productName'] ?? '').toString(),
      qty: _toInt(json['qty']),
      rate: _toDouble(json['rate']),
      discountPercent: _toDouble(json['discountPercent']),
      discountAmount: _toDouble(json['discountAmount']),
      amount: _toDouble(json['amount']),
    );
  }
}

class _SaleVoucher {
  final String voucherNo;
  final String customerName;
  final String address;
  final String phone;
  final String salesman;
  final DateTime date;
  final String notes;
  final double discount;
  final double cashReceived;
  final List<_SaleItem> items;

  const _SaleVoucher({
    required this.voucherNo,
    required this.customerName,
    required this.address,
    required this.phone,
    required this.salesman,
    required this.date,
    required this.notes,
    required this.discount,
    required this.cashReceived,
    required this.items,
    this.isPosted = false,
    this.isSaleReturn = false,
  });

  final bool isPosted;
  final bool isSaleReturn;

  Map<String, dynamic> toJson() => {
        'voucherNo': voucherNo,
        'customerName': customerName,
        'address': address,
        'phone': phone,
        'salesman': salesman,
        'date': date.toIso8601String(),
        'notes': notes,
        'discount': discount,
        'cashReceived': cashReceived,
        'items': items.map((item) => item.toJson()).toList(),
        'isPosted': isPosted,
      };

  factory _SaleVoucher.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return _SaleVoucher(
      voucherNo: (json['voucherNo'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      salesman: (json['salesman'] ?? '').toString(),
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      notes: (json['notes'] ?? '').toString(),
      discount: _toDouble(json['discount']),
      cashReceived: _toDouble(json['cashReceived']),
      items: rawItems
          .whereType<Map>()
          .map(
            (item) => _SaleItem.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
      isPosted: json['isPosted'] == true,
    );
  }

  factory _SaleVoucher.fromSaleReturnJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return _SaleVoucher(
      voucherNo: (json['voucherNo'] ?? '').toString(),
      customerName: (json['customerName'] ?? '').toString(),
      address: '',
      phone: '',
      salesman: '',
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      notes: (json['reason'] ?? '').toString(),
      discount: 0,
      cashReceived: 0,
      items: rawItems.whereType<Map>().map((item) {
        final values = Map<String, dynamic>.from(item);
        return _SaleItem(
          storeName: '',
          productName: (values['productName'] ?? '').toString(),
          qty: _toInt(values['qty']),
          rate: _toDouble(values['rate']),
          amount: -_toDouble(values['amount']),
        );
      }).toList(),
      isSaleReturn: true,
    );
  }

  double get totalAmount =>
      items.fold<double>(0, (sum, item) => sum + item.amount);

  double get netAmount => (totalAmount - discount).clamp(0, double.infinity);

  double get balance => netAmount - cashReceived;
}

class SaleInvoiceDetailsPage extends StatelessWidget {
  final _SaleVoucher voucher;

  const SaleInvoiceDetailsPage({
    Key? key,
    required this.voucher,
  }) : super(key: key);

  Widget _summaryTile({required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xffd5d9e2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xff5a6274),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xff222833),
              fontWeight: FontWeight.w700,
            ),
          ),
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
      appBar: AppBar(
        backgroundColor: const Color(0xff0f8f83),
        foregroundColor: Colors.white,
        title: Text('Invoice ${voucher.voucherNo}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text(
                          'Date: $dateStr',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Account: ${voucher.customerName}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (voucher.address.trim().isNotEmpty)
                          Text(
                            'Address: ${voucher.address.trim()}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xffd5d9e2)),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        children: [
                          Container(
                            color: const Color(0xfff4f6fb),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            child: const Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    'Product',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Qty',
                                    textAlign: TextAlign.right,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Rate',
                                    textAlign: TextAlign.right,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Amount',
                                    textAlign: TextAlign.right,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final item in voucher.items)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 4,
                                    child: Text(item.productName),
                                  ),
                                  Expanded(
                                    child: Text(
                                      item.qty.toString(),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      item.rate.toStringAsFixed(2),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      item.amount.toStringAsFixed(2),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (voucher.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Notes: ${voucher.notes.trim()}',
                        style: const TextStyle(color: Color(0xff374151)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _summaryTile(
              label: 'Total Items',
              value: totalItems.toString(),
            ),
            const SizedBox(height: 8),
            _summaryTile(
              label: 'Total Qty',
              value: totalQty.toString(),
            ),
            const SizedBox(height: 8),
            _summaryTile(
              label: 'Total Amount',
              value: voucher.totalAmount.toStringAsFixed(2),
            ),
            const SizedBox(height: 8),
            _summaryTile(
              label: 'Discount',
              value: voucher.discount.toStringAsFixed(2),
            ),
            const SizedBox(height: 8),
            _summaryTile(
              label: 'Net Amount',
              value: voucher.netAmount.toStringAsFixed(2),
            ),
            const SizedBox(height: 8),
            _summaryTile(
              label: 'Cash Paid',
              value: voucher.cashReceived.toStringAsFixed(2),
            ),
            const SizedBox(height: 8),
            _summaryTile(
              label: 'Balance',
              value: voucher.balance.toStringAsFixed(2),
            ),
          ],
        ),
      ),
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse((value ?? '0').toString()) ?? 0;
}

int _toInt(dynamic value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse((value ?? '0').toString()) ?? 0;
}

class _FooterActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  const _FooterActionButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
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
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(3),
      borderSide: const BorderSide(color: Color(0xffc4c8cf)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(3),
      borderSide: const BorderSide(color: Color(0xffc4c8cf)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(3),
      borderSide: const BorderSide(color: Color(0xff22c55e)),
    ),
  );
}
