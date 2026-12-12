import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pos_flutter_app/pages/account_management_page.dart' show Account;
import 'package:pos_flutter_app/pages/product_catalog_page.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import '../services/auth_service.dart';

enum SaleReturnMode { newReturn, history }

class SaleReturnItem {
  final String storeName;
  final String productId;
  final String productName;
  final int qty;
  final double rate;
  final double discountPercent;
  final double discountAmount;
  final double amount;
  final double purchasePrice; // Added field

  const SaleReturnItem({
    required this.storeName,
    this.productId = '',
    required this.productName,
    required this.qty,
    required this.rate,
    this.discountPercent = 0.0,
    this.discountAmount = 0.0,
    required this.amount,
    this.purchasePrice = 0.0, // Added field
  });

  Map<String, dynamic> toApiJson() => {
        'storeName': storeName,
        'productId': productId,
        'qty': qty,
        'rate': rate,
        'discountPercent': discountPercent,
        'discountAmount': discountAmount,
        'amount': amount,
        'PPrice': purchasePrice, // Send to backend
      };

  factory SaleReturnItem.fromApi(Map<String, dynamic> json) {
    return SaleReturnItem(
      storeName: (json['StoreName'] ?? json['storeName'] ?? '').toString(),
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

class SaleReturnVoucher {
  final String id;
  final String acctId;
  final String voucherNo;
  final DateTime date;
  final String customerName;
  final String reason;
  final List<SaleReturnItem> items;
  final bool isPosted;

  const SaleReturnVoucher({
    this.id = '',
    this.acctId = '',
    required this.voucherNo,
    required this.date,
    required this.customerName,
    required this.reason,
    required this.items,
    this.isPosted = false,
  });

  double get totalAmount =>
      items.fold<double>(0, (sum, item) => sum + item.amount);

  /// Sale Return is posted to the same /api/invoices endpoint as Sale, with
  /// dtcr='DT' telling the backend to restock items and credit the customer
  /// instead of the other way around.
  Map<String, dynamic> toApiBody() => {
        'voucherNo': voucherNo,
        'acctId': acctId,
        'date': date.toIso8601String(),
        'notes': reason,
        'discount': 0,
        'cashReceived': 0,
        'dtcr': 'DT',
        'items': items.map((item) => item.toApiJson()).toList(),
      };

  factory SaleReturnVoucher.fromApi(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return SaleReturnVoucher(
      id: (json['id'] ?? '').toString(),
      acctId: (json['acctId'] ?? '').toString(),
      voucherNo: (json['voucherNo'] ?? '').toString(),
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      customerName: (json['customerName'] ?? '').toString(),
      reason: (json['notes'] ?? '').toString(),
      isPosted: json['isPosted'] == true,
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) =>
                  SaleReturnItem.fromApi(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }
}

class SaleReturnPage extends StatefulWidget {
  const SaleReturnPage({super.key});

  @override
  State<SaleReturnPage> createState() => _SaleReturnPageState();
}

class _SaleReturnPageState extends State<SaleReturnPage> {
  final ApiClient _apiClient = ApiClient();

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
  List<Map<String, dynamic>> _storesData = [];
  final List<SaleReturnItem> _lineItems = [];
  final List<SaleReturnVoucher> _vouchers = [];
  String? _selectedCustomer;
  String? _selectedProduct;
  String? _selectedStore;
  int _voucherSeed = 1;

  // Stores come from Store Management (business-scoped persistence), not a
  // hardcoded list, so the dropdown reflects whatever stores the user set up.
  List<String> get _storeOptions {
    return _storesData
        .map((item) => (item['name'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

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
    _loadStores();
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

      if (!mounted) {
        return;
      }

      setState(() {
        _storesData = loadedStores;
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
    } catch (_) {
      // Stores are a best-effort dropdown; keep going even if this fails.
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final data = await _apiClient.get('/accounts');
      final accounts = (data as List)
          .map((json) =>
              Account.fromApi(Map<String, dynamic>.from(json as Map)))
          .map((account) => <String, dynamic>{
                'id': account.id,
                'accountName': account.accountName,
                'address': account.address,
                'phoneNo': account.phoneNo,
                'mobileNo': account.mobileNo,
              })
          .toList();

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
    } on ApiException catch (_) {
      // Keep whatever accounts are already loaded if the API call fails.
    }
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
    try {
      final data = await _apiClient.get('/products');
      final loadedProducts = (data as List)
          .map((json) =>
              Product.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) {
        return;
      }
      setState(() {
        _products = loadedProducts;
      });
    } on ApiException catch (_) {
      // Keep whatever products are already loaded if the API call fails.
    }
  }

  Future<void> _loadVouchers() async {
    List<SaleReturnVoucher> vouchers = [];
    try {
      final data = await _apiClient.get('/invoices', query: {'dtcr': 'DT'});
      vouchers = (data as List)
          .map((json) => SaleReturnVoucher.fromApi(
              Map<String, dynamic>.from(json as Map)))
          .toList();
    } on ApiException catch (e) {
      if (mounted) {
        _showSnack('Failed to load sale returns: ${e.message}');
      }
    }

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
void _removeLine(int index) {
    setState(() {
      _lineItems.removeAt(index);
    });
  }

 void _addLine() {
    final productName = _selectedProduct?.trim() ?? '';
    final qty = _parseInt(_qtyController.text);
    final rate = _parseDouble(_rateController.text);
    
    // 👇 Get the product to extract the purchase price
    final product = _findProduct(productName);
    final purchasePrice = product?.purchasePrice ?? 0.0; 

    final discountPercent = _parseDouble(_discountPercentController.text);
    final discountAmount = _parseDouble(_discountAmountController.text);
    final amount = (qty * rate) - discountAmount;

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
          productId: product?.id ?? '',
          productName: productName,
          storeName: _selectedStore ?? '',
          qty: qty,
          rate: rate, // 👈 Make sure this is here
          discountPercent: discountPercent,
          discountAmount: discountAmount,
          amount: amount.toDouble(),
          purchasePrice: purchasePrice, // 👈 Pass it here
        ),
      );

      _selectedProduct = null;
      _qtyController.text = '0';
      _rateController.text = '0';
      _discountPercentController.text = '0';
      _discountAmountController.text = '0';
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

    final acctId = (_findAccount(customerName)?['id'] ?? '').toString();
    if (acctId.isEmpty) {
      _showSnack('Could not find an account ID for this customer.');
      return;
    }

    final voucher = SaleReturnVoucher(
      acctId: acctId,
      voucherNo: 'SR-${_voucherSeed.toString().padLeft(4, '0')}',
      date: DateTime.now(),
      customerName: customerName,
      reason: _reasonController.text.trim(),
      items: List<SaleReturnItem>.from(_lineItems),
    );

    try {
      await _apiClient.post('/invoices', body: voucher.toApiBody());
    } on ApiException catch (e) {
      _showSnack('Failed to save sale return: ${e.message}');
      return;
    }

    _voucherSeed += 1;
    await _loadVouchers();

    if (!mounted) {
      return;
    }
    _showSnack('Sale return saved and stock restored.');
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
          'Return ${voucher.voucherNo} will be removed and its stock/balance effect reversed.',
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

    if (voucher.id.isEmpty) {
      _showSnack('Cannot delete: this return has no ID.');
      return;
    }

    try {
      await _apiClient.delete('/invoices/${voucher.id}');
    } on ApiException catch (e) {
      _showSnack('Failed to delete sale return: ${e.message}');
      return;
    }

    await _loadVouchers();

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
          LayoutBuilder(builder: (context, constraints) {
            final titleColumn = Column(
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
            );
            if (constraints.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleColumn,
                  const SizedBox(height: 8),
                  _buildModeToggle(),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: titleColumn),
                const SizedBox(width: 16),
                Flexible(child: _buildModeToggle()),
              ],
            );
          }),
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
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < _wideFormMinWidth;
          final content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ResponsiveRow(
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
            _ResponsiveRow(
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
            _ResponsiveRow(
              children: [
                Expanded(
                  child: _labeledDropdown(
                    label: 'STORE',
                    value: _selectedStore,
                    items: _storeOptions,
                    hintText:
                        _storeOptions.isEmpty ? 'No stores found' : 'Select Store',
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
            _slot(
              compact,
              _sectionPanel(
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
                    : LayoutBuilder(builder: (context, tableConstraints) {
                        final tableWidth = tableConstraints.maxWidth > 560
                            ? tableConstraints.maxWidth
                            : 560.0;
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          primary: false,
                          child: SizedBox(
                            width: tableWidth,
                            child: Column(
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
                        );
                      }),
              ),
            ),
            const SizedBox(height: 10),
            _footerRow(
              compact,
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
          );
          return compact ? SingleChildScrollView(child: content) : content;
        }),
      ),
    );
  }

  static const double _wideFormMinWidth = 960;

  Widget _slot(bool compact, Widget child) =>
      compact ? SizedBox(height: 320, child: child) : Expanded(child: child);

  Widget _footerRow(bool compact, {required List<Widget> children}) {
    if (!compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
    }
    final parts = <Widget>[];
    for (final child in children) {
      if (child is Expanded) {
        parts.add(child.child);
      } else if (child is SizedBox && child.child != null) {
        parts.add(child.child!);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          parts[i],
        ],
      ],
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
                      DropdownMenuItem(
                          value: item,
                          child: Text(item,
                              overflow: TextOverflow.ellipsis, maxLines: 1)))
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
          flex: 2,
          child:
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 3,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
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

/// Lays out form fields in one row when there is room, otherwise wraps them
/// into a grid. Children use the same SizedBox/Expanded shapes as a Row.
class _ResponsiveRow extends StatelessWidget {
  final List<Widget> children;

  const _ResponsiveRow({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final available = constraints.maxWidth;
      if (available >= _SaleReturnPageState._wideFormMinWidth) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: children,
        );
      }
      const gap = 8.0;
      final columns = available >= 600 ? 3 : 2;
      final cellWidth = (available - gap * (columns - 1)) / columns;
      final cells = <Widget>[];
      for (final child in children) {
        if (child is Expanded) {
          final full = child.flex > 1 && columns == 2;
          cells.add(SizedBox(width: full ? available : cellWidth, child: child.child));
        } else if (child is SizedBox && child.child != null) {
          cells.add(SizedBox(
            width: cellWidth,
            height: child.height,
            child: child.child,
          ));
        }
      }
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: cells,
      );
    });
  }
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
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse((value ?? '0').toString()) ?? 0;
}
