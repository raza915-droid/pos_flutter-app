import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

enum PurchaseFormMode {
  newPurchase,
  purchaseReturn,
  history,
  invoices,
  order,
}

class PurchaseLineItem {
  final String id;
  final String storeName;
  final String productName;
  final int qtyPacks;
  final String packing;
  final int pieces;
  final double rate;
  final double amount;

  PurchaseLineItem({
    required this.id,
    required this.storeName,
    required this.productName,
    required this.qtyPacks,
    required this.packing,
    required this.pieces,
    required this.rate,
    required this.amount,
  });

  PurchaseLineItem copyWith({
    String? id,
    String? storeName,
    String? productName,
    int? qtyPacks,
    String? packing,
    int? pieces,
    double? rate,
    double? amount,
  }) {
    return PurchaseLineItem(
      id: id ?? this.id,
      storeName: storeName ?? this.storeName,
      productName: productName ?? this.productName,
      qtyPacks: qtyPacks ?? this.qtyPacks,
      packing: packing ?? this.packing,
      pieces: pieces ?? this.pieces,
      rate: rate ?? this.rate,
      amount: amount ?? this.amount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'storeName': storeName,
        'productName': productName,
        'qtyPacks': qtyPacks,
        'packing': packing,
        'pieces': pieces,
        'rate': rate,
        'amount': amount,
      };

  factory PurchaseLineItem.fromJson(Map<String, dynamic> json) {
    return PurchaseLineItem(
      id: (json['id'] ?? '').toString(),
      storeName: (json['storeName'] ?? '').toString(),
      productName: (json['productName'] ?? '').toString(),
      qtyPacks: _toInt(json['qtyPacks']),
      packing: (json['packing'] ?? '').toString(),
      pieces: _toInt(json['pieces']),
      rate: _toDouble(json['rate']),
      amount: _toDouble(json['amount']),
    );
  }
}

class PurchaseVoucher {
  final String id;
  final String invoiceNo;
  final DateTime date;
  final String accountName;
  final String address;
  final double previousBalance;
  final String storeName;
  final List<PurchaseLineItem> items;
  final String notes;
  final double discount;
  final double cashPaid;

  PurchaseVoucher({
    required this.id,
    required this.invoiceNo,
    required this.date,
    required this.accountName,
    required this.address,
    required this.previousBalance,
    required this.storeName,
    required this.items,
    required this.notes,
    required this.discount,
    required this.cashPaid,
    this.isPosted = false,
    this.isReturn = false,
  });

  final bool isPosted;
  final bool isReturn;

  double get totalAmount =>
      items.fold<double>(0, (sum, item) => sum + item.amount);

  double get netAmount => (totalAmount - discount).clamp(0, double.infinity);

  double get balance => netAmount - cashPaid;

  PurchaseVoucher copyWith({
    String? id,
    String? invoiceNo,
    DateTime? date,
    String? accountName,
    String? address,
    double? previousBalance,
    String? storeName,
    List<PurchaseLineItem>? items,
    String? notes,
    double? discount,
    double? cashPaid,
    bool? isPosted,
    bool? isReturn,
  }) {
    return PurchaseVoucher(
      id: id ?? this.id,
      invoiceNo: invoiceNo ?? this.invoiceNo,
      date: date ?? this.date,
      accountName: accountName ?? this.accountName,
      address: address ?? this.address,
      previousBalance: previousBalance ?? this.previousBalance,
      storeName: storeName ?? this.storeName,
      items: items ?? this.items,
      notes: notes ?? this.notes,
      discount: discount ?? this.discount,
      cashPaid: cashPaid ?? this.cashPaid,
      isPosted: isPosted ?? this.isPosted,
      isReturn: isReturn ?? this.isReturn,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'invoiceNo': invoiceNo,
        'date': date.toIso8601String(),
        'accountName': accountName,
        'address': address,
        'previousBalance': previousBalance,
        'storeName': storeName,
        'items': items.map((e) => e.toJson()).toList(),
        'notes': notes,
        'discount': discount,
        'cashPaid': cashPaid,
        'isPosted': isPosted,
        'isReturn': isReturn,
      };

  factory PurchaseVoucher.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <PurchaseLineItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(
            PurchaseLineItem.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return PurchaseVoucher(
      id: (json['id'] ?? '').toString(),
      invoiceNo: (json['invoiceNo'] ?? '').toString(),
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      accountName: (json['accountName'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      previousBalance: _toDouble(json['previousBalance']),
      storeName: (json['storeName'] ?? '').toString(),
      items: items,
      notes: (json['notes'] ?? '').toString(),
      discount: _toDouble(json['discount']),
      cashPaid: _toDouble(json['cashPaid']),
      isPosted: json['isPosted'] == true,
        isReturn: json['isReturn'] == true ||
          (json['invoiceNo'] ?? '').toString().startsWith('PR-'),
    );
  }
}

class PurchaseInvoiceDetailsPage extends StatelessWidget {
  final PurchaseVoucher voucher;

  const PurchaseInvoiceDetailsPage({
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
    return Scaffold(
      appBar: AppBar(
        title: Text('Invoice ${voucher.invoiceNo}'),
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
                          'Account: ${voucher.accountName}',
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
                                      item.qtyPacks.toString(),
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
              value: voucher.cashPaid.toStringAsFixed(2),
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

class PurchaseFormPage extends StatefulWidget {
  final PurchaseFormMode mode;
  final String? initialVoucherId;
  final bool embedded;
  final void Function(String voucherId)? onRequestEditVoucher;

  const PurchaseFormPage({
    Key? key,
    this.mode = PurchaseFormMode.newPurchase,
    this.initialVoucherId,
    this.embedded = false,
    this.onRequestEditVoucher,
  }) : super(key: key);

  @override
  State<PurchaseFormPage> createState() => _PurchaseFormPageState();
}

class _PurchaseFormPageState extends State<PurchaseFormPage> {
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  static const String _purchaseStorageKey = 'purchase_vouchers';
  static const String _accountsStorageKey = 'accounts';
  static const String _productsStorageKey = 'products';
  static const String _storesStorageKey = 'stores';

  final TextEditingController _invoiceSearchController =
      TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _discountController =
      TextEditingController(text: '0');
  final TextEditingController _cashPaidController =
      TextEditingController(text: '0');

  final TextEditingController _qtyController = TextEditingController(text: '0');
  final TextEditingController _packingController =
      TextEditingController(text: '0');
  final TextEditingController _piecesController =
      TextEditingController(text: '0');
  final TextEditingController _rateController =
      TextEditingController(text: '0');
  final TextEditingController _amountController =
      TextEditingController(text: '0');

  List<PurchaseVoucher> _vouchers = [];
  List<Map<String, dynamic>> _accounts = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _storesData = [];

  DateTime _selectedDate = DateTime.now();
  String _invoiceNo = '';
  String? _selectedAccount;
  String? _selectedStore;
  String? _selectedProduct;

  String _address = '';
  double _previousBalance = 0;

  List<PurchaseLineItem> _lineItems = [];
  int? _editingLineIndex;

  int _currentVoucherIndex = -1;
  bool _isEditMode = false;

  DateTime? _listFromDate;
  DateTime? _listToDate;

  static const _historyActionView = 'view';
  static const _historyActionEdit = 'edit';
  static const _historyActionDelete = 'delete';
  static const _historyActionPrint = 'print';

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _discountController.addListener(_rebuildSummary);
    _cashPaidController.addListener(_rebuildSummary);
    _qtyController.addListener(_calculateLineAmount);
    _rateController.addListener(_calculateLineAmount);
  }

  Future<void> _loadInitialData() async {
    await _loadMasterData();
    await _loadVouchers();

    if (!mounted) {
      return;
    }

    final initialVoucherId = widget.initialVoucherId?.trim();
    if (initialVoucherId != null && initialVoucherId.isNotEmpty) {
      final index =
          _vouchers.indexWhere((voucher) => voucher.id == initialVoucherId);
      if (index != -1) {
        _loadVoucherAt(index);
        return;
      }
    }

    if (widget.mode == PurchaseFormMode.newPurchase ||
      widget.mode == PurchaseFormMode.purchaseReturn ||
        widget.mode == PurchaseFormMode.order) {
      _resetFormForNew();
    } else if (_vouchers.isNotEmpty) {
      _loadVoucherAt(_vouchers.length - 1);
    } else {
      _resetFormForNew();
    }
  }

  Future<void> _loadMasterData() async {
    final accountsKey =
        await _businessContextService.scopedKey(_accountsStorageKey);
    final productsKey =
        await _businessContextService.scopedKey(_productsStorageKey);
    final storesKey =
        await _businessContextService.scopedKey(_storesStorageKey);

    final loadedAccounts =
        await _persistenceService.loadList<Map<String, dynamic>>(
      accountsKey,
      (json) => json,
    );

    final loadedProducts =
        await _persistenceService.loadList<Map<String, dynamic>>(
      productsKey,
      (json) => json,
    );

    final loadedStores =
        await _persistenceService.loadList<Map<String, dynamic>>(
      storesKey,
      (json) => json,
    );

    // Fallback to base keys if scoped records are empty.
    final fallbackAccounts =
        loadedAccounts.isEmpty && accountsKey != _accountsStorageKey
            ? await _persistenceService.loadList<Map<String, dynamic>>(
                _accountsStorageKey,
                (json) => json,
              )
            : loadedAccounts;

    final fallbackProducts =
        loadedProducts.isEmpty && productsKey != _productsStorageKey
            ? await _persistenceService.loadList<Map<String, dynamic>>(
                _productsStorageKey,
                (json) => json,
              )
            : loadedProducts;

    final fallbackStores =
        loadedStores.isEmpty && storesKey != _storesStorageKey
            ? await _persistenceService.loadList<Map<String, dynamic>>(
                _storesStorageKey,
                (json) => json,
              )
            : loadedStores;

    if (!mounted) {
      return;
    }

    setState(() {
      _accounts = fallbackAccounts;
      _products = fallbackProducts;
      _storesData = fallbackStores;
    });
  }

  Future<void> _loadVouchers() async {
    final vouchersKey =
        await _businessContextService.scopedKey(_purchaseStorageKey);
    final loadedVouchers = await _persistenceService.loadList<PurchaseVoucher>(
      vouchersKey,
      (json) => PurchaseVoucher.fromJson(json),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _vouchers = loadedVouchers;
    });
  }

  Future<void> _saveVouchers() async {
    final vouchersKey =
        await _businessContextService.scopedKey(_purchaseStorageKey);
    await _persistenceService.saveList<PurchaseVoucher>(
      vouchersKey,
      _vouchers,
      (voucher) => voucher.toJson(),
    );
  }

  List<String> get _accountNames {
    return _accounts
        .map((item) => (item['accountName'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  List<String> get _productNames {
    return _products
        .map((item) => (item['productName'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  List<String> get _stores {
    final storesFromMaster = _storesData
        .map((item) => (item['name'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty);

    // Keep compatibility with previously saved product-company based store values.
    final storesFromProducts = _products
        .map((item) => (item['company'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty);

    return {
      ...storesFromMaster,
      ...storesFromProducts,
    }.toList();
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

  Map<String, dynamic>? _findProduct(String name) {
    for (final product in _products) {
      final productName = (product['productName'] ?? '').toString();
      if (productName == name) {
        return product;
      }
    }
    return null;
  }

  void _resetFormForNew() {
    // Assign controller texts outside setState to prevent listener-triggered
    // nested setState calls (e.g. _rebuildSummary via _discountController).
    _notesController.text = '';
    _discountController.text = '0';
    _cashPaidController.text = '0';
    _qtyController.text = '0';
    _packingController.text = '0';
    _piecesController.text = '0';
    _rateController.text = '0';
    _amountController.text = '0';
    setState(() {
      _selectedDate = DateTime.now();
      _invoiceNo = _generateNextInvoiceNo();
      _selectedAccount = null;
      _selectedStore = _stores.isNotEmpty ? _stores.first : null;
      _address = '';
      _previousBalance = 0;
      _lineItems = [];
      _currentVoucherIndex = -1;
      _isEditMode = false;
      _selectedProduct = null;
      _editingLineIndex = null;
    });
  }

  String _generateNextInvoiceNo() {
    final prefix = widget.mode == PurchaseFormMode.order
      ? 'POR'
      : widget.mode == PurchaseFormMode.purchaseReturn
        ? 'PR'
        : 'PUR';
    var max = 0;
    for (final voucher in _vouchers) {
      final text = voucher.invoiceNo.trim();
      if (!text.startsWith('$prefix-')) {
        continue;
      }
      final numberText = text.contains('-') ? text.split('-').last : text;
      final number = int.tryParse(numberText);
      if (number != null && number > max) {
        max = number;
      }
    }
    return '$prefix-${(max + 1).toString().padLeft(5, '0')}';
  }

  String _getPageTitle() {
    switch (widget.mode) {
      case PurchaseFormMode.newPurchase:
        return 'New Purchase';
      case PurchaseFormMode.purchaseReturn:
        return 'Purchase Return';
      case PurchaseFormMode.history:
        return 'Purchase History';
      case PurchaseFormMode.invoices:
        return 'Purchase Invoices';
      case PurchaseFormMode.order:
        return 'Purchase Order';
    }
  }

  String _getFormHeaderTitle() {
    if (widget.mode == PurchaseFormMode.order) {
      return 'Purchase Order';
    }
    if (widget.mode == PurchaseFormMode.purchaseReturn) {
      return 'Purchase Return';
    }
    return 'Purchase';
  }

  void _calculateLineAmount() {
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final rate = double.tryParse(_rateController.text.trim()) ?? 0;
    _amountController.text = (qty * rate).toStringAsFixed(2);
  }

  void _rebuildSummary() {
    if (mounted) {
      setState(() {});
    }
  }

  double get _totalAmount {
    return _lineItems.fold<double>(0, (sum, item) => sum + item.amount);
  }

  double get _discount {
    return double.tryParse(_discountController.text.trim()) ?? 0;
  }

  double get _netAmount {
    return (_totalAmount - _discount).clamp(0, double.infinity);
  }

  double get _cashPaid {
    return double.tryParse(_cashPaidController.text.trim()) ?? 0;
  }

  double get _balance {
    return _netAmount - _cashPaid;
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null || !mounted) {
      return;
    }

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  void _onAccountChanged(String? accountName) {
    setState(() {
      _selectedAccount = accountName;
      final selected = accountName == null ? null : _findAccount(accountName);
      _address = (selected?['address'] ?? '').toString();
      _previousBalance = _toDouble(selected?['openingBalance']);
    });
  }

  void _onProductChanged(String? productName) {
    final selected = productName == null ? null : _findProduct(productName);
    final packing = (selected?['packing'] ?? '').toString();
    final rate = _toDouble(selected?['purchasePrice']);
    // Set controller texts OUTSIDE setState — changing them inside setState
    // triggers TextField.setState listeners, causing a nested setState crash.
    _packingController.text = packing.isEmpty ? '0' : packing;
    _rateController.text = rate.toStringAsFixed(2);
    _calculateLineAmount();
    setState(() {
      _selectedProduct = productName;
    });
  }

  void _addOrUpdateLine() {
    if (_selectedStore == null || _selectedStore!.trim().isEmpty) {
      _showSnack('Please select a store');
      return;
    }

    if (_selectedProduct == null || _selectedProduct!.trim().isEmpty) {
      _showSnack('Please select a product');
      return;
    }

    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final pieces = int.tryParse(_piecesController.text.trim()) ?? 0;
    final rate = double.tryParse(_rateController.text.trim()) ?? 0;

    if (qty <= 0 || rate <= 0) {
      _showSnack('Qty and rate must be greater than zero');
      return;
    }

    final item = PurchaseLineItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      storeName: _selectedStore!,
      productName: _selectedProduct!,
      qtyPacks: qty,
      packing: _packingController.text.trim(),
      pieces: pieces,
      rate: rate,
      amount: qty * rate,
    );

    // Capture editing index before reset so it can be used inside setState.
    final editingIndex = _editingLineIndex;

    // Reset item editor OUTSIDE setState to avoid nested setState via controller listeners.
    _selectedProduct = null;
    _editingLineIndex = null;
    _qtyController.text = '0';
    _packingController.text = '0';
    _piecesController.text = '0';
    _rateController.text = '0';
    _amountController.text = '0';

    setState(() {
      if (editingIndex != null &&
          editingIndex >= 0 &&
          editingIndex < _lineItems.length) {
        _lineItems[editingIndex] = item;
      } else {
        _lineItems.add(item);
      }
    });
  }

  void _editLine(int index) {
    final item = _lineItems[index];
    // Set controller texts OUTSIDE setState to avoid nested setState via listeners.
    _qtyController.text = item.qtyPacks.toString();
    _packingController.text = item.packing;
    _piecesController.text = item.pieces.toString();
    _rateController.text = item.rate.toStringAsFixed(2);
    _amountController.text = item.amount.toStringAsFixed(2);
    setState(() {
      _selectedStore = item.storeName;
      _selectedProduct = item.productName;
      _editingLineIndex = index;
    });
  }

  void _deleteLine(int index) {
    // If we were editing this line, reset the item editor OUTSIDE setState.
    final wasEditing = _editingLineIndex == index;
    if (wasEditing) {
      _selectedProduct = null;
      _editingLineIndex = null;
      _qtyController.text = '0';
      _packingController.text = '0';
      _piecesController.text = '0';
      _rateController.text = '0';
      _amountController.text = '0';
    }
    setState(() {
      _lineItems.removeAt(index);
    });
  }

  Future<void> _savePurchase() async {
    if (_currentVoucherIndex >= 0 &&
        _currentVoucherIndex < _vouchers.length &&
        _vouchers[_currentVoucherIndex].isPosted) {
      _showSnack('This invoice is posted and locked for editing.');
      return;
    }

    if (_selectedAccount == null || _selectedAccount!.trim().isEmpty) {
      _showSnack('Please select account');
      return;
    }

    if (_lineItems.isEmpty) {
      _showSnack('Please add at least one item');
      return;
    }

    final voucher = PurchaseVoucher(
      id: _currentVoucherIndex >= 0
          ? _vouchers[_currentVoucherIndex].id
          : DateTime.now().millisecondsSinceEpoch.toString(),
      invoiceNo: _invoiceNo,
      date: _selectedDate,
      accountName: _selectedAccount!,
      address: _address,
      previousBalance: _previousBalance,
      storeName: _selectedStore ?? '',
      items: List<PurchaseLineItem>.from(_lineItems),
      notes: _notesController.text.trim(),
      discount: _discount,
      cashPaid: _cashPaid,
      isReturn: widget.mode == PurchaseFormMode.purchaseReturn,
    );

    setState(() {
      if (_currentVoucherIndex >= 0 &&
          _currentVoucherIndex < _vouchers.length) {
        _vouchers[_currentVoucherIndex] = voucher;
      } else {
        _vouchers.add(voucher);
        _currentVoucherIndex = _vouchers.length - 1;
      }
      _isEditMode = false;
    });

    await _saveVouchers();
    _showSnack('Purchase saved successfully');
  }

  void _cancelChanges() {
    if (_currentVoucherIndex >= 0 && _currentVoucherIndex < _vouchers.length) {
      _loadVoucherAt(_currentVoucherIndex);
      return;
    }
    _resetFormForNew();
  }

  Future<void> _startNewPurchase() async {
    await _loadMasterData();
    if (!mounted) {
      return;
    }
    _resetFormForNew();
  }

  Future<void> _pickListDate({required bool isFrom}) async {
    final current = isFrom ? _listFromDate : _listToDate;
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
      if (isFrom) {
        _listFromDate = normalized;
      } else {
        _listToDate = normalized;
      }
    });
  }

  void _clearListDateFilter() {
    setState(() {
      _listFromDate = null;
      _listToDate = null;
    });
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

  void _findInvoice() {
    final query = _invoiceSearchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      _showSnack('Enter invoice number to find');
      return;
    }

    final index = _vouchers.indexWhere(
      (voucher) => voucher.invoiceNo.toLowerCase() == query,
    );

    if (index == -1) {
      _showSnack('Invoice not found');
      return;
    }

    _loadVoucherAt(index);
  }

  void _loadVoucherAt(int index) {
    if (index < 0 || index >= _vouchers.length) {
      return;
    }

    final voucher = _vouchers[index];
    if (voucher.isPosted) {
      _showSnack('This invoice is posted and locked for editing.');
      return;
    }

    // Assign controller texts outside setState to prevent listener-triggered
    // nested setState calls (e.g. _rebuildSummary via _discountController).
    _notesController.text = voucher.notes;
    _discountController.text = voucher.discount.toStringAsFixed(2);
    _cashPaidController.text = voucher.cashPaid.toStringAsFixed(2);
    _qtyController.text = '0';
    _packingController.text = '0';
    _piecesController.text = '0';
    _rateController.text = '0';
    _amountController.text = '0';

    setState(() {
      _currentVoucherIndex = index;
      _invoiceNo = voucher.invoiceNo;
      _selectedDate = voucher.date;
      _selectedAccount = voucher.accountName;
      _address = voucher.address;
      _previousBalance = voucher.previousBalance;
      _selectedStore = voucher.storeName.isEmpty ? null : voucher.storeName;
      _lineItems = List<PurchaseLineItem>.from(voucher.items);
      _isEditMode = true;
      _selectedProduct = null;
      _editingLineIndex = null;

      if (_selectedAccount != null &&
          !_accountNames.contains(_selectedAccount)) {
        _selectedAccount = null;
      }
      if (_selectedStore != null && !_stores.contains(_selectedStore)) {
        _selectedStore = null;
      }
    });
  }

  void _goFirst() {
    if (_vouchers.isNotEmpty) {
      _loadVoucherAt(0);
    }
  }

  void _goPrevious() {
    if (_vouchers.isNotEmpty && _currentVoucherIndex > 0) {
      _loadVoucherAt(_currentVoucherIndex - 1);
    }
  }

  void _goNext() {
    if (_vouchers.isNotEmpty && _currentVoucherIndex < _vouchers.length - 1) {
      _loadVoucherAt(_currentVoucherIndex + 1);
    }
  }

  void _goLast() {
    if (_vouchers.isNotEmpty) {
      _loadVoucherAt(_vouchers.length - 1);
    }
  }

  void _printVoucher() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Print'),
        content: Text('Print preview for $_invoiceNo is not configured yet.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _printSpecificVoucher(PurchaseVoucher voucher) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Print'),
        content: Text(
          'Print preview for ${voucher.invoiceNo} is not configured yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _showVoucherDetails(PurchaseVoucher voucher) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PurchaseInvoiceDetailsPage(voucher: voucher),
      ),
    );
  }

  Future<void> _openVoucherForEdit(PurchaseVoucher voucher) async {
    if (voucher.isPosted) {
      _showSnack('This invoice is posted and locked for editing.');
      return;
    }

    if (widget.onRequestEditVoucher != null) {
      widget.onRequestEditVoucher!(voucher.id);
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PurchaseFormPage(
          mode: PurchaseFormMode.newPurchase,
          initialVoucherId: voucher.id,
        ),
      ),
    );

    await _loadVouchers();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _deleteVoucher(PurchaseVoucher voucher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Invoice'),
        content:
            Text('Delete ${voucher.invoiceNo}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _vouchers.removeWhere((item) => item.id == voucher.id);
    });
    await _saveVouchers();
    if (mounted) {
      _showSnack('Invoice deleted');
    }
  }

  Future<void> _handleHistoryAction(
      String action, PurchaseVoucher voucher) async {
    switch (action) {
      case _historyActionView:
        await _showVoucherDetails(voucher);
        break;
      case _historyActionEdit:
        await _openVoucherForEdit(voucher);
        break;
      case _historyActionDelete:
        await _deleteVoucher(voucher);
        break;
      case _historyActionPrint:
        _printSpecificVoucher(voucher);
        break;
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _invoiceSearchController.dispose();
    _notesController.dispose();
    _discountController.dispose();
    _cashPaidController.dispose();
    _qtyController.dispose();
    _packingController.dispose();
    _piecesController.dispose();
    _rateController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Widget _buildListView() {
    final pageTitle = _getPageTitle();

    // Orders stay separate; normal purchase reports include purchases and returns.
    final filtered = (widget.mode == PurchaseFormMode.order
        ? _vouchers.where((v) => v.invoiceNo.startsWith('POR-'))
        : widget.mode == PurchaseFormMode.purchaseReturn
          ? _vouchers.where((v) => v.isReturn)
          : _vouchers.where((v) =>
            !v.invoiceNo.startsWith('POR-')))
        .where((v) {
      final voucherDate = DateTime(v.date.year, v.date.month, v.date.day);
      if (_listFromDate != null && voucherDate.isBefore(_listFromDate!)) {
        return false;
      }
      if (_listToDate != null && voucherDate.isAfter(_listToDate!)) {
        return false;
      }
      return true;
    }).toList();

    double signedValue(PurchaseVoucher voucher, double value) =>
      voucher.isReturn ? -value : value;

    final grandTotalAmount = filtered.fold<double>(
      0, (sum, voucher) => sum + signedValue(voucher, voucher.totalAmount));
    final grandDiscount = filtered.fold<double>(
      0, (sum, voucher) => sum + signedValue(voucher, voucher.discount));
    final grandNetAmount = filtered.fold<double>(
      0, (sum, voucher) => sum + signedValue(voucher, voucher.netAmount));
    final grandCashPaid = filtered.fold<double>(
      0, (sum, voucher) => sum + signedValue(voucher, voucher.cashPaid));
    final grandBalance = filtered.fold<double>(
      0, (sum, voucher) => sum + signedValue(voucher, voucher.balance));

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

    final filterRow = Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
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
            label: _listFromDate == null
                ? 'Any date'
                : _listFromDate!.toIso8601String().split('T').first,
            onTap: () => _pickListDate(isFrom: true),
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
            label: _listToDate == null
                ? 'Any date'
                : _listToDate!.toIso8601String().split('T').first,
            onTap: () => _pickListDate(isFrom: false),
          ),
          if (_listFromDate != null || _listToDate != null) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: _clearListDateFilter,
              icon: const Icon(Icons.clear, size: 16),
              label: const Text('Clear'),
            ),
          ],
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xffe0f2fe),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xffbae6fd)),
            ),
            child: Text(
              'Total Invoices: ${filtered.length}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: Color(0xff0369a1),
              ),
            ),
          ),
        ],
      ),
    );

    final listBody = Column(
      children: [
        filterRow,
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No records found'))
              : Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 6),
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
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final voucher = filtered[index];
                            final dateStr =
                                voucher.date.toIso8601String().split('T').first;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 8, horizontal: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border:
                                    Border.all(color: const Color(0xffe2e6ee)),
                              ),
                              child: Row(
                                children: [
                                  textCell(
                                    voucher.invoiceNo,
                                    flex: 2,
                                    weight: FontWeight.w600,
                                  ),
                                  textCell(voucher.accountName, flex: 2),
                                  textCell(dateStr, flex: 2),
                                  amountCell(
                                    signedValue(voucher, voucher.totalAmount),
                                  ),
                                  amountCell(
                                    signedValue(voucher, voucher.discount),
                                  ),
                                  amountCell(
                                    signedValue(voucher, voucher.netAmount),
                                  ),
                                  amountCell(
                                    signedValue(voucher, voucher.cashPaid),
                                  ),
                                  amountCell(
                                    signedValue(voucher, voucher.balance),
                                  ),
                                  SizedBox(
                                    width: 40,
                                    child: PopupMenuButton<String>(
                                      icon: const Icon(Icons.more_vert),
                                      tooltip: 'Invoice actions',
                                      onSelected: (action) =>
                                          _handleHistoryAction(action, voucher),
                                      itemBuilder: (context) => const [
                                        PopupMenuItem<String>(
                                          value: _historyActionView,
                                          child: ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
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
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(Icons.edit_outlined,
                                                size: 18),
                                            title: Text('Edit'),
                                          ),
                                        ),
                                        PopupMenuItem<String>(
                                          value: _historyActionDelete,
                                          child: ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(Icons.delete_outline,
                                                size: 18),
                                            title: Text('Delete'),
                                          ),
                                        ),
                                        PopupMenuItem<String>(
                                          value: _historyActionPrint,
                                          child: ListTile(
                                            dense: true,
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(Icons.print_outlined,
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
                              grandCashPaid,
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
    );
    if (widget.embedded) {
      return listBody;
    }

    return Scaffold(
      appBar: AppBar(title: Text(pageTitle)),
      body: listBody,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mode != PurchaseFormMode.newPurchase &&
      widget.mode != PurchaseFormMode.purchaseReturn &&
      widget.mode != PurchaseFormMode.order) {
      return _buildListView();
    }

    final accountOptions = _accountNames;
    final productOptions = _productNames;
    final storeOptions = _stores;
    final dateText = _selectedDate.toIso8601String().split('T').first;
    final pageTitle = _getPageTitle();
    final formHeaderTitle = _getFormHeaderTitle();

    final formBody = SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          elevation: 1.5,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xffececcf),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      formHeaderTitle,
                      style: const TextStyle(
                        fontSize: 31,
                        fontWeight: FontWeight.w500,
                        color: Color(0xff2f3340),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 240,
                      height: 34,
                      child: TextField(
                        controller: _invoiceSearchController,
                        decoration:
                            _baseInputDecoration(hintText: 'Invoice No'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 34,
                      child: ElevatedButton.icon(
                        onPressed: _findInvoice,
                        icon: const Icon(Icons.search, size: 16),
                        label: const Text('Find'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff8f5af7),
                          foregroundColor: Colors.black,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Invoice: $_invoiceNo',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xff2f3340),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _isEditMode
                            ? const Color(0xffffe0b2)
                            : const Color(0xffc8e6c9),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        _isEditMode ? 'Edit Mode' : 'New Mode',
                        style: TextStyle(
                          color: _isEditMode
                              ? const Color(0xffad6800)
                              : const Color(0xff1b5e20),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: _labeledField(
                        label: 'DATE:',
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 34,
                                alignment: Alignment.centerLeft,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xfff7f7f7),
                                  border: Border.all(
                                      color: const Color(0xffc4c8cf)),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  dateText,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              height: 34,
                              width: 34,
                              child: ElevatedButton(
                                onPressed: _pickDate,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xfff7941d),
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                child:
                                    const Icon(Icons.calendar_today, size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: _labeledField(
                        label: 'ACCOUNT:',
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xffc4c8cf)),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: accountOptions.contains(_selectedAccount)
                                  ? _selectedAccount
                                  : null,
                              isExpanded: true,
                              hint: const Text('Select Account'),
                              items: accountOptions
                                  .map(
                                    (account) => DropdownMenuItem<String>(
                                      value: account,
                                      child: Text(account),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _onAccountChanged,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: _labeledField(
                        label: 'ADRESS',
                        child: SizedBox(
                          height: 34,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _address.isEmpty ? '-' : _address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 140,
                      child: _labeledField(
                        label: 'BALANCE',
                        child: SizedBox(
                          height: 34,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _previousBalance.toStringAsFixed(2),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: _labeledField(
                        label: 'STORE',
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xffc4c8cf)),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: storeOptions.contains(_selectedStore)
                                  ? _selectedStore
                                  : null,
                              isExpanded: true,
                              hint: const Text('Select Store'),
                              items: storeOptions
                                  .map(
                                    (store) => DropdownMenuItem<String>(
                                      value: store,
                                      child: Text(store),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedStore = value;
                                });
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: _labeledField(
                        label: 'SELECT PRODUCT:',
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xffc4c8cf)),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: productOptions.contains(_selectedProduct)
                                  ? _selectedProduct
                                  : null,
                              isExpanded: true,
                              hint: const Text('Select Product'),
                              items: productOptions
                                  .map(
                                    (product) => DropdownMenuItem<String>(
                                      value: product,
                                      child: Text(product),
                                    ),
                                  )
                                  .toList(),
                              onChanged: _onProductChanged,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 115,
                      child: _labeledField(
                        label: 'QTY (PACKS):',
                        child: _numberField(_qtyController),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 110,
                      child: _labeledField(
                        label: 'PACKING:',
                        child: TextField(
                          controller: _packingController,
                          decoration: _baseInputDecoration(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 110,
                      child: _labeledField(
                        label: 'PIECES:',
                        child: _numberField(_piecesController),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 110,
                      child: _labeledField(
                        label: 'RATE:',
                        child: _numberField(_rateController),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 120,
                      child: _labeledField(
                        label: 'AMOUNT:',
                        child: TextField(
                          controller: _amountController,
                          readOnly: true,
                          decoration: _baseInputDecoration(
                            fillColor: const Color(0xffe4e7ed),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 34,
                      width: 108,
                      child: ElevatedButton(
                        onPressed: _addOrUpdateLine,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xffb58af0),
                          foregroundColor: const Color(0xff4e2d7f),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        child:
                            Text(_editingLineIndex == null ? 'Add' : 'Update'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: const Color(0xffc8ccd3),
                  ),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xffc8ccd3)),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowHeight: 34,
                        dataRowMinHeight: 34,
                        dataRowMaxHeight: 38,
                        headingRowColor: WidgetStateProperty.all(
                          const Color(0xfff0f1df),
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'StoreName',
                              style: TextStyle(
                                color: Color(0xff1e67b3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Product',
                              style: TextStyle(
                                color: Color(0xff1e67b3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Qty',
                              style: TextStyle(
                                color: Color(0xff1e67b3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Packing',
                              style: TextStyle(
                                color: Color(0xff1e67b3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Pcs',
                              style: TextStyle(
                                color: Color(0xff1e67b3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Rate',
                              style: TextStyle(
                                color: Color(0xff1e67b3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Amount',
                              style: TextStyle(
                                color: Color(0xff1e67b3),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Actions',
                              style: TextStyle(
                                color: Color(0xff2f3340),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        rows: _lineItems.isEmpty
                            ? [
                                const DataRow(
                                  cells: [
                                    DataCell(Text('No data found')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                    DataCell(Text('')),
                                  ],
                                ),
                              ]
                            : List<DataRow>.generate(
                                _lineItems.length,
                                (index) {
                                  final item = _lineItems[index];
                                  return DataRow(
                                    cells: [
                                      DataCell(Text(item.storeName)),
                                      DataCell(Text(item.productName)),
                                      DataCell(Text(item.qtyPacks.toString())),
                                      DataCell(Text(item.packing)),
                                      DataCell(Text(item.pieces.toString())),
                                      DataCell(
                                          Text(item.rate.toStringAsFixed(2))),
                                      DataCell(
                                          Text(item.amount.toStringAsFixed(2))),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              onPressed: () => _editLine(index),
                                              icon: const Icon(Icons.edit,
                                                  size: 18),
                                              color: Colors.blue,
                                              splashRadius: 18,
                                            ),
                                            IconButton(
                                              onPressed: () =>
                                                  _deleteLine(index),
                                              icon: const Icon(Icons.delete,
                                                  size: 18),
                                              color: Colors.red,
                                              splashRadius: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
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
                          TextField(
                            controller: _notesController,
                            maxLines: 1,
                            decoration: _baseInputDecoration(),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _actionButton(
                                onPressed: _goFirst,
                                icon: Icons.first_page,
                                label: '',
                                backgroundColor: const Color(0xff6e7897),
                              ),
                              _actionButton(
                                onPressed: _goPrevious,
                                icon: Icons.chevron_left,
                                label: '',
                                backgroundColor: const Color(0xff6e7897),
                              ),
                              _actionButton(
                                onPressed: _goNext,
                                icon: Icons.chevron_right,
                                label: '',
                                backgroundColor: const Color(0xff6e7897),
                              ),
                              _actionButton(
                                onPressed: _goLast,
                                icon: Icons.last_page,
                                label: '',
                                backgroundColor: const Color(0xff6e7897),
                              ),
                              _actionButton(
                                onPressed: () => _startNewPurchase(),
                                icon: Icons.note_add,
                                label: 'New',
                                backgroundColor: const Color(0xffb08bf6),
                              ),
                              _actionButton(
                                onPressed: _currentVoucherIndex >= 0
                                    ? () => _loadVoucherAt(_currentVoucherIndex)
                                    : null,
                                icon: Icons.edit,
                                label: 'Edit',
                                backgroundColor: const Color(0xff8791a3),
                              ),
                              _actionButton(
                                onPressed: _printVoucher,
                                icon: Icons.print,
                                label: 'Print',
                                backgroundColor: const Color(0xfff2b366),
                              ),
                              _actionButton(
                                onPressed: _savePurchase,
                                icon: Icons.save,
                                label: 'Save',
                                backgroundColor: const Color(0xff2fb04f),
                              ),
                              _actionButton(
                                onPressed: _cancelChanges,
                                icon: Icons.refresh,
                                label: 'Cancel',
                                backgroundColor: const Color(0xfff08315),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        children: [
                          _summaryField(
                              'TOTAL AMOUNT', _totalAmount.toStringAsFixed(2),
                              readOnly: true),
                          const SizedBox(height: 8),
                          _summaryEditableField(
                              'DISCOUNT', _discountController),
                          const SizedBox(height: 8),
                          _summaryField(
                              'NET AMOUNT', _netAmount.toStringAsFixed(2),
                              readOnly: true),
                          const SizedBox(height: 8),
                          _summaryEditableField(
                              'CASH PAID', _cashPaidController),
                          const SizedBox(height: 8),
                          _summaryField('BALANCE', _balance.toStringAsFixed(2),
                              readOnly: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.embedded) {
      return formBody;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(pageTitle),
      ),
      body: formBody,
    );
  }

  InputDecoration _baseInputDecoration({String? hintText, Color? fillColor}) {
    return InputDecoration(
      hintText: hintText,
      isDense: true,
      filled: true,
      fillColor: fillColor ?? Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
        borderSide: const BorderSide(color: Color(0xff8f5af7)),
      ),
    );
  }

  Widget _numberField(TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: _baseInputDecoration(),
    );
  }

  Widget _labeledField({required String label, required Widget child}) {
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
        child,
      ],
    );
  }

  Widget _summaryField(String label, String value, {required bool readOnly}) {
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
          width: 170,
          child: Container(
            height: 34,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xffe4e7ed),
              border: Border.all(color: const Color(0xffc4c8cf)),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(value),
          ),
        ),
      ],
    );
  }

  Widget _summaryEditableField(String label, TextEditingController controller) {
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
          width: 170,
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _baseInputDecoration(),
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required Color backgroundColor,
  }) {
    return SizedBox(
      height: 34,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: label.isEmpty ? 8 : 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse((value ?? '0').toString()) ?? 0;
}

double _toDouble(dynamic value) {
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse((value ?? '0').toString()) ?? 0;
}
