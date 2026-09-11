import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pos_flutter_app/pages/product_catalog_page.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

enum SaleReturnMode { newReturn, history }

class SaleReturnItem {
  final String productName;
  final String storeName;
  final int qty;
  final double rate;
  final double amount;

  const SaleReturnItem({
    required this.productName,
    this.storeName = '',
    required this.qty,
    required this.rate,
    required this.amount,
  });

  Map<String, dynamic> toJson() => {
        'productName': productName,
        'storeName': storeName,
        'qty': qty,
        'rate': rate,
        'amount': amount,
      };

  factory SaleReturnItem.fromJson(Map<String, dynamic> json) => SaleReturnItem(
        productName: (json['productName'] ?? '').toString(),
        storeName: (json['storeName'] ?? '').toString(),
        qty: (json['qty'] is num)
            ? (json['qty'] as num).toInt()
            : int.tryParse((json['qty'] ?? '0').toString()) ?? 0,
        rate: (json['rate'] is num)
            ? (json['rate'] as num).toDouble()
            : double.tryParse((json['rate'] ?? '0').toString()) ?? 0,
        amount: (json['amount'] is num)
            ? (json['amount'] as num).toDouble()
            : double.tryParse((json['amount'] ?? '0').toString()) ?? 0,
      );
}

class SaleReturnVoucher {
  final String voucherNo;
  final DateTime date;
  final String customerName;
  final String reason;
  final List<SaleReturnItem> items;
  final bool isPosted;

  const SaleReturnVoucher({
    required this.voucherNo,
    required this.date,
    required this.customerName,
    required this.reason,
    required this.items,
    this.isPosted = false,
  });

  double get totalAmount =>
      items.fold<double>(0, (sum, item) => sum + item.amount);

  Map<String, dynamic> toJson() => {
        'voucherNo': voucherNo,
        'date': date.toIso8601String(),
        'customerName': customerName,
        'reason': reason,
        'items': items.map((item) => item.toJson()).toList(),
        'isPosted': isPosted,
      };

  factory SaleReturnVoucher.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return SaleReturnVoucher(
      voucherNo: (json['voucherNo'] ?? '').toString(),
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      customerName: (json['customerName'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      // Returns saved before posting existed already had their stock applied
      // at save time, so treat a missing flag as posted.
      isPosted: json.containsKey('isPosted') ? json['isPosted'] == true : true,
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) =>
                  SaleReturnItem.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }
}

class SaleReturnPage extends StatefulWidget {
  const SaleReturnPage({Key? key}) : super(key: key);

  @override
  State<SaleReturnPage> createState() => _SaleReturnPageState();
}

class _SaleReturnPageState extends State<SaleReturnPage> {
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  static const String _accountsStorageKey = 'accounts';
  static const String _productsStorageKey = 'products';
  static const String _vouchersStorageKey = 'sale_return_vouchers';

  SaleReturnMode _mode = SaleReturnMode.newReturn;

  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _salesmanController =
      TextEditingController(text: 'Counter 01');
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '0');
  final TextEditingController _rateController =
      TextEditingController(text: '0');
  final TextEditingController _discountPercentController =
      TextEditingController(text: '0');
  final TextEditingController _discountAmountController =
      TextEditingController(text: '0');
  final TextEditingController _amountController =
      TextEditingController(text: '0.00');
  final TextEditingController _cashReceivedController =
      TextEditingController(text: '0');
  final TextEditingController _historySearchController =
      TextEditingController();

  List<Product> _products = [];
  List<Map<String, dynamic>> _accounts = [];
  final List<SaleReturnItem> _lineItems = [];
  final List<SaleReturnVoucher> _vouchers = [];
  String? _selectedCustomer;
  String? _selectedProduct;
  String? _selectedStore;
  int _voucherSeed = 1;

  static const List<String> _storeOptions = [
    'Main Store',
    'Warehouse',
    'Front Counter',
  ];

  List<String> get _customerNames {
    return _accounts
        .map((account) => (account['accountName'] ?? '').toString().trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadAccounts();
    _loadProducts();
    _loadVouchers();
    _historySearchController.addListener(_refresh);
    _qtyController.addListener(_recalculateAmount);
    _rateController.addListener(_recalculateAmount);
    _discountPercentController.addListener(_recalculateAmount);
    _discountAmountController.addListener(_recalculateAmount);
    _cashReceivedController.addListener(_refresh);
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _salesmanController.dispose();
    _notesController.dispose();
    _reasonController.dispose();
    _qtyController.dispose();
    _rateController.dispose();
    _discountPercentController.dispose();
    _discountAmountController.dispose();
    _amountController.dispose();
    _cashReceivedController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) {
      setState(() {});
    }
  }

  double _parseDouble(String value) => double.tryParse(value.trim()) ?? 0;
  int _parseInt(String value) => int.tryParse(value.trim()) ?? 0;

  double get _totalAmount =>
      _lineItems.fold<double>(0, (sum, item) => sum + item.amount);
  double get _discount => _lineItems.fold<double>(
      0, (sum, item) => sum + (item.qty * item.rate - item.amount));
  double get _netAmount => _totalAmount;
  double get _cashReceived => _parseDouble(_cashReceivedController.text);
  double get _balance => _netAmount - _cashReceived;

  void _recalculateAmount() {
    final gross =
        _parseInt(_qtyController.text) * _parseDouble(_rateController.text);
    final percentageDiscount =
        gross * _parseDouble(_discountPercentController.text) / 100;
    final discount = _parseDouble(_discountAmountController.text) > 0
        ? _parseDouble(_discountAmountController.text)
        : percentageDiscount;
    final amount = (gross - discount).clamp(0, double.infinity);
    _amountController.text = amount.toStringAsFixed(2);
  }

  Future<void> _loadAccounts() async {
    final scopedKey =
        await _businessContextService.scopedKey(_accountsStorageKey);
    final loadedAccounts =
        await _persistenceService.loadList<Map<String, dynamic>>(
      scopedKey,
      (json) => json,
    );
    final accounts = loadedAccounts.isEmpty && scopedKey != _accountsStorageKey
        ? await _persistenceService.loadList<Map<String, dynamic>>(
            _accountsStorageKey,
            (json) => json,
          )
        : loadedAccounts;

    if (!mounted) {
      return;
    }
    setState(() {
      _accounts = accounts;
      if (_selectedCustomer != null &&
          !_customerNames.contains(_selectedCustomer)) {
        _selectedCustomer = null;
        _addressController.clear();
        _phoneController.clear();
      }
    });
  }

  Map<String, dynamic>? _findAccount(String name) {
    for (final account in _accounts) {
      if ((account['accountName'] ?? '').toString().trim() == name.trim()) {
        return account;
      }
    }
    return null;
  }

  void _onCustomerChanged(String? accountName) {
    final account = accountName == null ? null : _findAccount(accountName);
    final mobileNo = (account?['mobileNo'] ?? '').toString().trim();
    final phoneNo = (account?['phoneNo'] ?? '').toString().trim();
    setState(() {
      _selectedCustomer = accountName;
      _addressController.text = (account?['address'] ?? '').toString();
      _phoneController.text = mobileNo.isNotEmpty ? mobileNo : phoneNo;
    });
  }

  Future<void> _loadProducts() async {
    final scopedKey =
        await _businessContextService.scopedKey(_productsStorageKey);
    final products = await _persistenceService.loadList<Product>(
      scopedKey,
      (json) => Product.fromJson(json),
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _products = products;
    });
  }

  Future<void> _loadVouchers() async {
    final scopedKey =
        await _businessContextService.scopedKey(_vouchersStorageKey);
    final vouchers = await _persistenceService.loadList<SaleReturnVoucher>(
      scopedKey,
      (json) => SaleReturnVoucher.fromJson(json),
    );

    var maxNo = 0;
    for (final voucher in vouchers) {
      final numberText = voucher.voucherNo.contains('-')
          ? voucher.voucherNo.split('-').last
          : voucher.voucherNo;
      final number = int.tryParse(numberText);
      if (number != null && number > maxNo) {
        maxNo = number;
      }
    }

    if (!mounted) {
      return;
    }
    setState(() {
      _vouchers
        ..clear()
        ..addAll(vouchers);
      _voucherSeed = maxNo + 1;
    });
  }

  Future<void> _saveVouchers() async {
    final scopedKey =
        await _businessContextService.scopedKey(_vouchersStorageKey);
    await _persistenceService.saveList<SaleReturnVoucher>(
      scopedKey,
      _vouchers,
      (voucher) => voucher.toJson(),
    );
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

  void _addLine() {
    final productName = _selectedProduct?.trim() ?? '';
    final qty = _parseInt(_qtyController.text);
    final rate = _parseDouble(_rateController.text);

    if (_selectedStore == null ||
        productName.isEmpty ||
        qty <= 0 ||
        rate <= 0) {
      _showSnack(
          'Select a store and product, then enter a valid qty and rate.');
      return;
    }

    setState(() {
      _lineItems.add(
        SaleReturnItem(
          productName: productName,
          storeName: _selectedStore ?? '',
          qty: qty,
          rate: rate,
          amount: _parseDouble(_amountController.text),
        ),
      );
      _selectedProduct = null;
      _qtyController.text = '0';
      _rateController.text = '0';
      _discountPercentController.text = '0';
      _discountAmountController.text = '0';
    });
  }

  void _removeLine(int index) {
    setState(() {
      _lineItems.removeAt(index);
    });
  }

  void _startNewReturn() {
    setState(() {
      _selectedCustomer = null;
      _addressController.clear();
      _phoneController.clear();
      _salesmanController.text = 'Counter 01';
      _notesController.clear();
      _reasonController.text = '';
      _lineItems.clear();
      _selectedProduct = null;
      _selectedStore = null;
      _qtyController.text = '0';
      _rateController.text = '0';
      _discountPercentController.text = '0';
      _discountAmountController.text = '0';
      _cashReceivedController.text = '0';
    });
  }

  Future<void> _saveReturn() async {
    final customerName = _selectedCustomer?.trim() ?? '';
    if (customerName.isEmpty) {
      _showSnack('Select a customer before saving the return.');
      return;
    }
    if (_lineItems.isEmpty) {
      _showSnack('Add at least one returned item before saving.');
      return;
    }

    final voucher = SaleReturnVoucher(
      voucherNo: 'SR-${_voucherSeed.toString().padLeft(4, '0')}',
      date: DateTime.now(),
      customerName: customerName,
      reason: _reasonController.text.trim(),
      items: List<SaleReturnItem>.from(_lineItems),
    );

    // Stock is not adjusted here: returned items go back into stock when the
    // return is posted from the Day Book (see _postSaleReturnEntry in
    // reports_page.dart).
    setState(() {
      _vouchers.insert(0, voucher);
      _voucherSeed += 1;
    });
    await _saveVouchers();

    if (!mounted) {
      return;
    }
    _showSnack('Sale return saved. Post it from the Day Book to restore stock.');
    _startNewReturn();
    setState(() {
      _mode = SaleReturnMode.history;
    });
  }

  Future<void> _deleteVoucher(SaleReturnVoucher voucher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete sale return?'),
        content: Text(
          voucher.isPosted
              ? 'Return ${voucher.voucherNo} will be removed and its posted stock reversed.'
              : 'Return ${voucher.voucherNo} will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xffdc2626)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    // Undo the stock that was put back when this return was posted.
    if (voucher.isPosted) {
      for (final item in voucher.items) {
        await _businessContextService.updateProductStock(
          productName: item.productName,
          qtyDelta: -item.qty,
        );
      }
    }

    setState(() {
      _vouchers.removeWhere((item) => item.voucherNo == voucher.voucherNo);
    });
    await _saveVouchers();

    if (!mounted) {
      return;
    }
    _showSnack('Sale return deleted.');
  }

  Future<void> _printVoucher(SaleReturnVoucher voucher) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Sale Return',
                  style: pw.TextStyle(
                      fontSize: 22, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('Return No: ${voucher.voucherNo}'),
              pw.Text(
                  'Date: ${voucher.date.toIso8601String().split('T').first}'),
              pw.Text('Customer: ${voucher.customerName}'),
              if (voucher.reason.isNotEmpty)
                pw.Text('Reason: ${voucher.reason}'),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                headers: const ['Product', 'Qty', 'Rate', 'Amount'],
                data: voucher.items
                    .map((item) => [
                          item.productName,
                          item.qty.toString(),
                          item.rate.toStringAsFixed(2),
                          item.amount.toStringAsFixed(2),
                        ])
                    .toList(),
              ),
              pw.SizedBox(height: 12),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text(
                  'Total: ${voucher.totalAmount.toStringAsFixed(2)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  List<SaleReturnVoucher> get _filteredVouchers {
    final query = _historySearchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return _vouchers;
    }
    return _vouchers
        .where((voucher) =>
            voucher.voucherNo.toLowerCase().contains(query) ||
            voucher.customerName.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Sale Return',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xff2d3d57),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Record returned items and restock them.',
                      style: TextStyle(fontSize: 12, color: Color(0xff5d6778)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              _buildModeToggle(),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _mode == SaleReturnMode.newReturn
                ? _buildNewReturnForm()
                : _buildHistory(),
          ),
        ],
      ),
    );
  }

  Widget _buildModeToggle() {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _modeTab(
          label: 'New Return',
          icon: Icons.assignment_return,
          selected: _mode == SaleReturnMode.newReturn,
          onTap: () => setState(() => _mode = SaleReturnMode.newReturn),
        ),
        _modeTab(
          label: 'History',
          icon: Icons.history,
          selected: _mode == SaleReturnMode.history,
          onTap: () => setState(() => _mode = SaleReturnMode.history),
        ),
      ],
    );
  }

  Widget _modeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xfffee2e2) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xffef4444) : const Color(0xffd6dce6),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 18,
                color: selected
                    ? const Color(0xffb91c1c)
                    : const Color(0xff64748b)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected
                    ? const Color(0xff991b1b)
                    : const Color(0xff334155),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewReturnForm() {
    final totalQty = _lineItems.fold<int>(0, (sum, item) => sum + item.qty);
    final totalAmount =
        _lineItems.fold<double>(0, (sum, item) => sum + item.amount);

    return Container(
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
                SizedBox(
                  width: 150,
                  child: _labeledStaticField(
                    label: 'RETURN NO',
                    value: 'SR-${_voucherSeed.toString().padLeft(4, '0')}',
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
                    value: '-',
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
                    onChanged: (value) =>
                        setState(() => _selectedStore = value),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: _labeledDropdown(
                    label: 'SELECT PRODUCT',
                    value: _selectedProduct,
                    items: _products
                        .map((product) => product.productName)
                        .toList(),
                    onChanged: _onProductChanged,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 90,
                  child: _labeledTextField(
                    label: 'DISC %',
                    controller: _discountPercentController,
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
                    controller: _discountAmountController,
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
                  height: 32,
                  width: 110,
                  child: ElevatedButton(
                    onPressed: _addLine,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xfffecaca),
                      foregroundColor: const Color(0xff991b1b),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text('Add Item'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _sectionPanel(
                title: 'Returned Items',
                child: _lineItems.isEmpty
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        decoration: BoxDecoration(
                          color: const Color(0xfffff5f5),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xfffecaca)),
                        ),
                        child: const Column(
                          children: [
                            Icon(Icons.assignment_return_outlined,
                                size: 26, color: Color(0xfffca5a5)),
                            SizedBox(height: 8),
                            Text(
                              'No returned items yet',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xff991b1b)),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Select a product, then add the line item.',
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
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xfffee2e2), Color(0xffffe4e6)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border:
                                  Border.all(color: const Color(0xfffecaca)),
                            ),
                            child: const Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text('Product',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                ),
                                Expanded(
                                  child: Text('Qty',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                ),
                                Expanded(
                                  child: Text('Rate',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                ),
                                Expanded(
                                  child: Text('Amount',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700)),
                                ),
                                SizedBox(width: 48),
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
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 4),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: index.isEven
                                          ? const Color(0xfffff5f5)
                                          : const Color(0xfffef2f2),
                                      border: Border.all(
                                          color: const Color(0xfffed7d7)),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                            flex: 3,
                                            child: Text(item.productName)),
                                        Expanded(
                                            child: Text(item.qty.toString(),
                                                textAlign: TextAlign.right)),
                                        Expanded(
                                            child: Text(
                                                item.rate.toStringAsFixed(2),
                                                textAlign: TextAlign.right)),
                                        Expanded(
                                          child: Text(
                                            item.amount.toStringAsFixed(2),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                        SizedBox(
                                          width: 48,
                                          child: IconButton(
                                            onPressed: () => _removeLine(index),
                                            icon: const Icon(
                                                Icons.delete_outline,
                                                color: Color(0xffdc2626)),
                                            tooltip: 'Remove',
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
                      _labeledTextField(
                        label: 'NOTES',
                        controller: _notesController,
                        hintText: 'Add notes for this return',
                      ),
                      const SizedBox(height: 6),
                      _labeledTextField(
                        label: 'RETURN REASON',
                        controller: _reasonController,
                        hintText: 'Reason for return (optional)',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FooterActionButton(
                            icon: Icons.note_add,
                            label: 'New',
                            backgroundColor: const Color(0xfffecaca),
                            foregroundColor: const Color(0xff991b1b),
                            onPressed: _startNewReturn,
                          ),
                          _FooterActionButton(
                            icon: Icons.history,
                            label: 'History',
                            backgroundColor: const Color(0xffe2e8f0),
                            foregroundColor: const Color(0xff334155),
                            onPressed: () =>
                                setState(() => _mode = SaleReturnMode.history),
                          ),
                          _FooterActionButton(
                            icon: Icons.assignment_return,
                            label: 'Save Return',
                            backgroundColor: const Color(0xffdc2626),
                            foregroundColor: Colors.white,
                            onPressed: _saveReturn,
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
                      _summaryField('TOTAL QTY', totalQty.toDouble()),
                      const SizedBox(height: 6),
                      _summaryField('TOTAL AMOUNT', totalAmount),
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
    );
  }

  Widget _buildHistory() {
    final rows = _filteredVouchers;
    return Container(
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
            TextField(
              controller: _historySearchController,
              decoration: _baseInputDecoration(
                      hintText: 'Search by return no or customer')
                  .copyWith(
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: rows.isEmpty
                  ? const Center(child: Text('No sale returns saved yet'))
                  : _sectionPanel(
                      title: 'Return History',
                      child: Scrollbar(
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: WidgetStateColor.resolveWith(
                                (states) => const Color(0xfffee2e2),
                              ),
                              columns: const [
                                DataColumn(label: Text('Return No')),
                                DataColumn(label: Text('Date')),
                                DataColumn(label: Text('Customer')),
                                DataColumn(label: Text('Total')),
                                DataColumn(label: Text('Posted')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: rows
                                  .map(
                                    (voucher) => DataRow(
                                      cells: [
                                        DataCell(Text(voucher.voucherNo)),
                                        DataCell(
                                            Text(_formatDate(voucher.date))),
                                        DataCell(Text(voucher.customerName)),
                                        DataCell(Text(voucher.totalAmount
                                            .toStringAsFixed(2))),
                                        DataCell(Text(
                                            voucher.isPosted ? 'Yes' : 'No')),
                                        DataCell(
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.print_outlined,
                                                    color: Color(0xffb91c1c)),
                                                onPressed: () =>
                                                    _printVoucher(voucher),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.delete_outline,
                                                    color: Colors.red),
                                                onPressed: () =>
                                                    _deleteVoucher(voucher),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _labeledStaticField({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xff3c4051),
              letterSpacing: 0.4),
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
                fontWeight: FontWeight.w600, color: Color(0xff1e293b)),
          ),
        ),
      ],
    );
  }

  Widget _labeledTextField({
    required String label,
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xff3c4051),
              letterSpacing: 0.4),
        ),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          readOnly: readOnly,
          decoration: _baseInputDecoration(hintText: hintText),
        ),
      ],
    );
  }

  Widget _labeledDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xff3c4051),
              letterSpacing: 0.4),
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
                  .map((item) =>
                      DropdownMenuItem(value: item, child: Text(item)))
                  .toList(),
              onChanged: onChanged,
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
                color: Color(0xff334155)),
          ),
          const SizedBox(height: 6),
          Expanded(child: child),
        ],
      ),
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
          child:
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 140,
          child: editableController == null
              ? Container(
                  height: 32,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xfffee2e2),
                    border: Border.all(color: const Color(0xfffecaca)),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(value.toStringAsFixed(2),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                )
              : TextFormField(
                  controller: editableController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: _baseInputDecoration(hintText: '0'),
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

  InputDecoration _baseInputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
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
        borderSide: const BorderSide(color: Color(0xffdc2626)),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
