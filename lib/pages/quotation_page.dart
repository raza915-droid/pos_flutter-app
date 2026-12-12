import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pos_flutter_app/pages/account_management_page.dart' show Account;
import 'package:pos_flutter_app/pages/product_catalog_page.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

enum QuotationMode { newQuotation, history }

class QuotationItem {
  final String? storeId;
  final String? productId;
  final int? qty;
  final double? rate;
  final double? amount;

  const QuotationItem({
    this.storeId,
    this.productId,
    this.qty,
    this.rate,
    this.amount,
  });

  Map<String, dynamic> toJson() => {
        'storeId': storeId,
        'productId': productId,
        'qty': qty,
        'rate': rate,
        'amount': amount,
      };

  factory QuotationItem.fromJson(Map<String, dynamic> json) => QuotationItem(
        storeId: json['storeId']?.toString(),
        productId: json['productId']?.toString(),
        qty: (json['qty'] as num?)?.toInt(),
        rate: (json['rate'] as num?)?.toDouble(),
        amount: (json['amount'] as num?)?.toDouble(),
      );
}

class QuotationVoucher {
  final int? id;
  final String? voucherNo;
  final DateTime date;
  final String? customerName;
  final String? notes;
  final List<QuotationItem> items;

  const QuotationVoucher({
    this.id,
    this.voucherNo,
    required this.date,
    this.customerName,
    this.notes,
    required this.items,
  });

  double get totalAmount =>
      items.fold<double>(0, (sum, item) => sum + (item.amount ?? 0.0));

  Map<String, dynamic> toJson() => {
        'id': id,
        'voucherNo': voucherNo,
        'date': date.toIso8601String(),
        'customerName': customerName,
        'notes': notes,
        'items': items.map((item) => item.toJson()).toList(),
      };

  factory QuotationVoucher.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return QuotationVoucher(
      id: json['id'],
      voucherNo: json['voucherNo']?.toString(),
      date:
          DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      customerName: json['customerName']?.toString(),
      notes: json['notes']?.toString(),
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) =>
                  QuotationItem.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : const [],
    );
  }
}

class QuotationPage extends StatefulWidget {
  const QuotationPage({super.key});

  @override
  State<QuotationPage> createState() => _QuotationPageState();
}

class _QuotationPageState extends State<QuotationPage> {
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  final ApiClient _apiClient = ApiClient();
  static const String _vouchersStorageKey = 'quotations';

  QuotationMode _mode = QuotationMode.newQuotation;
  bool _isSaving = false;

  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _salesmanController =
      TextEditingController(text: 'Counter 01');
  final TextEditingController _notesController = TextEditingController();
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
  final List<QuotationItem> _lineItems = [];
  final List<QuotationVoucher> _vouchers = [];
  String? _selectedCustomer;
  String? _selectedStore;
  String? _selectedProduct;
  int _voucherSeed = 1;

  List<String> get _storeOptions {
    return _storesData
        .map((item) => (item['name'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  List<String> get _customerNames => _accounts
      .map((account) => (account['accountName'] ?? '').toString().trim())
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();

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
      _lineItems.fold<double>(0, (sum, item) => sum + (item.amount ?? 0.0));
      
  double get _discount => _lineItems.fold<double>(
      0, (sum, item) => sum + (((item.qty ?? 0) * (item.rate ?? 0.0)) - (item.amount ?? 0.0)));
      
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
    _amountController.text =
        (gross - discount).clamp(0, double.infinity).toStringAsFixed(2);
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
        if (_selectedStore != null && !_storeOptions.contains(_selectedStore)) {
          _selectedStore = null;
        }
      });
    } catch (_) {}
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

      if (!mounted) return;
      setState(() => _accounts = accounts);
    } on ApiException catch (_) {}
  }

  void _onCustomerChanged(String? accountName) {
    Map<String, dynamic>? account;
    for (final a in _accounts) {
      if ((a['accountName'] ?? '').toString().trim() == accountName) {
        account = a;
        break;
      }
    }

    final mobileNo = (account?['mobileNo'] ?? '').toString().trim();
    setState(() {
      _selectedCustomer = accountName;
      _addressController.text = (account?['address'] ?? '').toString();
      _phoneController.text = mobileNo.isNotEmpty
          ? mobileNo
          : (account?['phoneNo'] ?? '').toString();
    });
  }

  Future<void> _loadProducts() async {
    try {
      final data = await _apiClient.get('/products');
      final loadedProducts = (data as List)
          .map((json) =>
              Product.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) return;
      setState(() {
        _products = loadedProducts;
      });
    } on ApiException catch (_) {}
  }

  Future<void> _loadVouchers() async {
    final scopedKey =
        await _businessContextService.scopedKey(_vouchersStorageKey);
    final vouchers = await _persistenceService.loadList<QuotationVoucher>(
      scopedKey,
      (json) => QuotationVoucher.fromJson(json),
    );

    var maxNo = 0;
    for (final voucher in vouchers) {
      final voucherNoStr = voucher.voucherNo ?? '';
      final numberText = voucherNoStr.contains('-')
          ? voucherNoStr.split('-').last
          : voucherNoStr;
      final number = int.tryParse(numberText);
      if (number != null && number > maxNo) {
        maxNo = number;
      }
    }

    if (!mounted) return;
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
    await _persistenceService.saveList<QuotationVoucher>(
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

  String _storeNameForId(String? id) {
    if (id == null || id.isEmpty) return 'Warehouse';
    for (final s in _storesData) {
      if (s['id'].toString() == id) {
        final name = (s['name'] ?? '').toString().trim();
        return name.isEmpty ? 'Warehouse' : name;
      }
    }
    return 'Warehouse';
  }

  String _productNameForId(String? id) {
    if (id == null || id.isEmpty) return '';
    for (final p in _products) {
      if (p.id.toString() == id) {
        return p.productName;
      }
    }
    return id;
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

    if (_selectedStore == null || productName.isEmpty || qty <= 0 || rate <= 0) {
      _showSnack('Select a store and product, then enter a valid qty and rate.');
      return;
    }

    String? storeId;
    for (final s in _storesData) {
      if (s['name'] == _selectedStore) {
        storeId = s['id']?.toString();
        break;
      }
    }
    storeId ??= _selectedStore;

    final productObj = _findProduct(productName);
    final productId = productObj?.id.toString() ?? productName;

    setState(() {
      _lineItems.add(
        QuotationItem(
          storeId: storeId,
          productId: productId,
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
      _amountController.text = '0.00';
    });
  }

  void _editLine(int index) {
    final item = _lineItems[index];
    final productName = _productNameForId(item.productId);

    setState(() {
      _selectedProduct = productName.isNotEmpty ? productName : null;
      _selectedStore = _storeNameForId(item.storeId);
      _qtyController.text = (item.qty ?? 0).toString();
      _rateController.text = (item.rate ?? 0.0).toStringAsFixed(2);
      _discountPercentController.text = '0';
      _discountAmountController.text = '0';
      _amountController.text = (item.amount ?? 0.0).toStringAsFixed(2);
      
      _lineItems.removeAt(index);
    });
  }

  void _removeLine(int index) {
    setState(() {
      _lineItems.removeAt(index);
    });
  }

  void _startNewQuotation() {
    setState(() {
      _selectedCustomer = null;
      _addressController.clear();
      _phoneController.clear();
      _salesmanController.text = 'Counter 01';
      _notesController.clear();
      _lineItems.clear();
      _selectedStore = null;
      _selectedProduct = null;
      _qtyController.text = '0';
      _rateController.text = '0';
      _discountPercentController.text = '0';
      _discountAmountController.text = '0';
      _cashReceivedController.text = '0';
    });
  }

  Future<void> _saveQuotation() async {
    if (_isSaving) return;

    final customerName = _selectedCustomer?.trim() ?? '';
    if (customerName.isEmpty) {
      _showSnack('Select a customer before saving the quotation.');
      return;
    }
    if (_lineItems.isEmpty) {
      _showSnack('Add at least one item before saving.');
      return;
    }

    final voucherNo = 'QUO-${_voucherSeed.toString().padLeft(4, '0')}';

    Map<String, dynamic>? selectedAccount;
    for (final a in _accounts) {
      if ((a['accountName'] ?? '').toString() == customerName) {
        selectedAccount = a;
        break;
      }
    }
    final acctId = selectedAccount?['id'];

    final payload = {
      'quotationNo': voucherNo,
      'date': DateTime.now().toIso8601String(),
      'acctId': acctId,
      'customerName': customerName,
      'salesman': _salesmanController.text.trim(),
      'notes': _notesController.text.trim(),
      'totalAmount': _totalAmount,
      'netAmount': _netAmount,
      'items': _lineItems.map((item) => {
        'ProductID': item.productId,
        'StoreID': item.storeId, 
        'qty': item.qty,
        'rate': item.rate,
        'amount': item.amount,
      }).toList(),
    };

    setState(() {
      _isSaving = true;
    });

    try {
      final response = await _apiClient.post('/quotations', body: payload);

      if (!mounted) return;
      
      final newId = response is Map ? response['id'] as int? : null;

      final voucher = QuotationVoucher(
        id: newId,
        voucherNo: voucherNo,
        date: DateTime.now(),
        customerName: customerName,
        notes: _notesController.text.trim(),
        items: List<QuotationItem>.from(_lineItems),
      );
      
      setState(() {
        _vouchers.insert(0, voucher);
        _voucherSeed += 1;
        _isSaving = false;
      });
      await _saveVouchers();

      _showSnack('Quotation saved successfully.');
      _startNewQuotation();
      setState(() {
        _mode = QuotationMode.history;
      });

    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      _showSnack('Failed to save quotation: $e');
    }
  }
Future<void> _deleteVoucher(QuotationVoucher voucher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete quotation?'),
        content: Text('Quotation ${voucher.voucherNo ?? ''} will be removed.'),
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

    if (confirmed != true || !mounted) return;

    try {
      final deleteKey = voucher.id?.toString() ?? voucher.voucherNo;
      
      if (deleteKey != null) {
        // 1. Tell the backend to delete from MySQL
        await _apiClient.delete('/quotations/$deleteKey');
      }

      if (!mounted) return;

      // 2. Remove from local UI list
      setState(() {
        _vouchers.removeWhere((item) => 
          (item.id != null && item.id == voucher.id) || 
          (item.voucherNo == voucher.voucherNo)
        );
      });

      // 3. Save the updated list to local storage
      await _saveVouchers();

      if (!mounted) return;
      _showSnack('Quotation deleted successfully.');
      
    } catch (e) {
      if (!mounted) return;
      _showSnack('Failed to delete quotation from server: $e');
    }
  }


  Future<void> _printVoucher(QuotationVoucher voucher) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Quotation',
                  style: pw.TextStyle(
                      fontSize: 22, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('Quotation No: ${voucher.voucherNo ?? ''}'),
              pw.Text(
                  'Date: ${voucher.date.toIso8601String().split('T').first}'),
              pw.Text('Customer: ${voucher.customerName ?? ''}'),
              if ((voucher.notes ?? '').isNotEmpty)
                pw.Text('Notes: ${voucher.notes}'),
              pw.SizedBox(height: 16),
              pw.TableHelper.fromTextArray(
                headers: const ['Store', 'Product', 'Qty', 'Rate', 'Amount'],
                data: voucher.items
                    .map((item) => [
                          _storeNameForId(item.storeId),
                          _productNameForId(item.productId),
                          (item.qty ?? 0).toString(),
                          (item.rate ?? 0.0).toStringAsFixed(2),
                          (item.amount ?? 0.0).toStringAsFixed(2),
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

  List<QuotationVoucher> get _filteredVouchers {
    final query = _historySearchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return _vouchers;
    }
    return _vouchers
        .where((voucher) =>
            (voucher.voucherNo ?? '').toLowerCase().contains(query) ||
            (voucher.customerName ?? '').toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(builder: (context, constraints) {
            const titleColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('New Quotation',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xff2f3340))),
                SizedBox(height: 2),
                Text(
                    'Prepare a price quotation without affecting stock or accounts.',
                    style: TextStyle(fontSize: 11, color: Color(0xff5d6778))),
              ],
            );
            if (constraints.maxWidth < 640) {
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
                const Expanded(child: titleColumn),
                const SizedBox(width: 16),
                Flexible(child: _buildModeToggle()),
              ],
            );
          }),
          const SizedBox(height: 12),
          _mode == QuotationMode.newQuotation
              ? _buildNewQuotationForm()
              : _buildHistory(),
        ],
      ),
    );
  }

  Widget _buildModeToggle() {
    return Wrap(spacing: 6, runSpacing: 6, children: [
      _modeButton('New Quotation', Icons.description_outlined,
          QuotationMode.newQuotation),
      _modeButton('Quotation History', Icons.history, QuotationMode.history),
    ]);
  }

  Widget _modeButton(String label, IconData icon, QuotationMode mode) {
    final selected = _mode == mode;
    return InkWell(
      onTap: () => setState(() => _mode = mode),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
            color: selected ? const Color(0xffede9fe) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: selected
                    ? const Color(0xff8b5cf6)
                    : const Color(0xffd6dce6))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon,
              size: 18,
              color:
                  selected ? const Color(0xff6d28d9) : const Color(0xff64748b)),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? const Color(0xff5b21b6)
                      : const Color(0xff334155))),
        ]),
      ),
    );
  }

  Widget _buildNewQuotationForm() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xffd6dce6))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _ResponsiveRow(children: [
          SizedBox(
              width: 150,
              child: _staticField('QUOTATION NO',
                  'QUO-${_voucherSeed.toString().padLeft(4, '0')}')),
          const SizedBox(width: 8),
          SizedBox(
              width: 150,
              child: _staticField('DATE', _formatDate(DateTime.now()))),
          const SizedBox(width: 8),
          SizedBox(
              width: 110, child: _staticField('ITEMS', '${_lineItems.length}')),
          const SizedBox(width: 8),
          Expanded(
              child:
                  _textField('SALESMAN', _salesmanController, 'Salesman name')),
        ]),
        const SizedBox(height: 8),
        _ResponsiveRow(children: [
          Expanded(
              child: _dropdown(
                  'CUSTOMER',
                  _selectedCustomer,
                  _customerNames,
                  _onCustomerChanged,
                  _customerNames.isEmpty
                      ? 'No customers found'
                      : 'Select Customer')),
          const SizedBox(width: 8),
          Expanded(
              child: _textField(
                  'ADDRESS', _addressController, 'Customer address')),
          const SizedBox(width: 8),
          SizedBox(
              width: 180,
              child: _textField('PHONE', _phoneController, 'Phone number')),
          const SizedBox(width: 8),
          SizedBox(width: 140, child: _staticField('PREVIOUS RATE', '-')),
        ]),
        const SizedBox(height: 8),
        _ResponsiveRow(children: [
          Expanded(
              child: _dropdown(
                  'STORE',
                  _selectedStore,
                  _storeOptions,
                  (value) => setState(() => _selectedStore = value),
                  _storeOptions.isEmpty ? 'No stores found' : 'Select Store')),
          const SizedBox(width: 8),
          Expanded(
              flex: 2,
              child: _dropdown(
                  'SELECT PRODUCT',
                  _selectedProduct,
                  _products
                      .map((product) => product.productName ?? '')
                      .where((name) => name.isNotEmpty)
                      .toList(),
                  _onProductChanged,
                  'Select SELECT PRODUCT')),
          const SizedBox(width: 8),
          SizedBox(
              width: 110,
              child:
                  _textField('QTY', _qtyController, '0', TextInputType.number)),
          const SizedBox(width: 8),
          SizedBox(
              width: 110,
              child: _textField('RATE', _rateController, '0',
                  const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 8),
          SizedBox(
              width: 90,
              child: _textField('DISC %', _discountPercentController, '0',
                  const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 8),
          SizedBox(
              width: 100,
              child: _textField('DISC RS', _discountAmountController, '0',
                  const TextInputType.numberWithOptions(decimal: true))),
          const SizedBox(width: 8),
          SizedBox(
              width: 120,
              child:
                  _textField('AMOUNT', _amountController, '0.00', null, true)),
          const SizedBox(width: 8),
          SizedBox(
              height: 32,
              width: 110,
              child: ElevatedButton(
                  onPressed: _addLine,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffddd6fe),
                      foregroundColor: const Color(0xff5b21b6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6))),
                  child: const Text('Add Item'))),
        ]),
        const SizedBox(height: 10),
        
        // Fixed height container to prevent overflow
        SizedBox(
          height: 300, 
          child: _itemsPanel(),
        ),
        
        const SizedBox(height: 10),
        _ResponsiveFooter(children: [
          Expanded(
              flex: 2,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _textField('NOTES', _notesController,
                        'Add notes for this quotation'),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _actionButton(
                          Icons.note_add,
                          'New',
                          const Color(0xffddd6fe),
                          const Color(0xff5b21b6),
                          _startNewQuotation),
                      _actionButton(
                          Icons.refresh,
                          'Clear Line',
                          const Color(0xffdbeafe),
                          const Color(0xff1d4ed8),
                          _clearLineInputs),
                      _actionButton(
                          Icons.history,
                          'History',
                          const Color(0xffe2e8f0),
                          const Color(0xff334155),
                          () => setState(() => _mode = QuotationMode.history)),
                      _isSaving 
                        ? const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                            child: SizedBox(
                              width: 20, 
                              height: 20, 
                              child: CircularProgressIndicator(strokeWidth: 2)
                            ),
                          )
                        : _actionButton(Icons.save, 'Save', const Color(0xff7c3aed),
                            Colors.white, _saveQuotation),
                    ]),
                  ])),
          const SizedBox(width: 14),
          SizedBox(
              width: 320,
              child: Column(children: [
                _summaryField('TOTAL AMOUNT', _totalAmount),
                const SizedBox(height: 6),
                _summaryField('DISCOUNT', _discount),
                const SizedBox(height: 6),
                _summaryField('NET AMOUNT', _netAmount),
                const SizedBox(height: 6),
                _summaryField(
                    'CASH RECEIVED', _cashReceived, _cashReceivedController),
                const SizedBox(height: 6),
                _summaryField('BALANCE', _balance),
              ])),
        ]),
      ]),
    );
  }

  void _clearLineInputs() {
    setState(() {
      _selectedProduct = null;
      _qtyController.text = '0';
      _rateController.text = '0';
      _discountPercentController.text = '0';
      _discountAmountController.text = '0';
    });
  }

  Widget _itemsPanel() => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          border: Border.all(color: const Color(0xffdbe3ee)),
          borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Quotation Items',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xff334155))),
        const SizedBox(height: 6),
        Expanded(
            child: _lineItems.isEmpty
                ? Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                        color: const Color(0xfffaf5ff),
                        border: Border.all(color: const Color(0xffddd6fe)),
                        borderRadius: BorderRadius.circular(6)),
                    child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.description_outlined,
                              size: 26, color: Color(0xffa78bfa)),
                          SizedBox(height: 8),
                          Text('No products added yet',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xff6d28d9))),
                          SizedBox(height: 2),
                          Text(
                              'Select a store and product, then add the line item.',
                              style: TextStyle(color: Color(0xff64748b)))
                        ]))
                : Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xffdbe3ee)),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: LayoutBuilder(builder: (context, tableConstraints) {
                      final tableWidth = tableConstraints.maxWidth > 640
                          ? tableConstraints.maxWidth
                          : 640.0;
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        primary: false,
                        child: SizedBox(
                          width: tableWidth,
                          child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 12),
                          decoration: const BoxDecoration(
                            color: Color(0xffe8f0fe),
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(6)),
                          ),
                          child: Row(
                            children: const [
                              Expanded(
                                  flex: 2,
                                  child: Text('Store',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xff1e293b),
                                          fontSize: 13))),
                              Expanded(
                                  flex: 3,
                                  child: Text('Product',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xff1e293b),
                                          fontSize: 13))),
                              Expanded(
                                  flex: 1,
                                  child: Text('Qty',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xff1e293b),
                                          fontSize: 13))),
                              Expanded(
                                  flex: 2,
                                  child: Text('Rate',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xff1e293b),
                                          fontSize: 13))),
                              Expanded(
                                  flex: 1,
                                  child: Text('Disc',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xff1e293b),
                                          fontSize: 13))),
                              Expanded(
                                  flex: 2,
                                  child: Text('Amount',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xff1e293b),
                                          fontSize: 13))),
                              SizedBox(
                                  width: 90,
                                  child: Text('',
                                      textAlign: TextAlign.right)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: ListView.separated(
                            itemCount: _lineItems.length,
                            separatorBuilder: (context, index) => const Divider(
                                height: 1, color: Color(0xffe2e8f0)),
                            itemBuilder: (context, index) {
                              final item = _lineItems[index];
                              final discAmt = ((item.qty ?? 0) *
                                      (item.rate ?? 0.0)) -
                                  (item.amount ?? 0.0);

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8, horizontal: 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                        flex: 2,
                                        child: Text(
                                            _storeNameForId(item.storeId),
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xff475569)))),
                                    Expanded(
                                        flex: 3,
                                        child: Text(
                                            _productNameForId(item.productId),
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xff475569)))),
                                    Expanded(
                                        flex: 1,
                                        child: Text(
                                            (item.qty ?? 0).toString(),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xff475569)))),
                                    Expanded(
                                        flex: 2,
                                        child: Text(
                                            (item.rate ?? 0.0)
                                                .toStringAsFixed(2),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xff475569)))),
                                    Expanded(
                                        flex: 1,
                                        child: Text(
                                            discAmt > 0
                                                ? discAmt.toStringAsFixed(2)
                                                : '-',
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xff475569)))),
                                    Expanded(
                                        flex: 2,
                                        child: Text(
                                            (item.amount ?? 0.0)
                                                .toStringAsFixed(2),
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xff1e293b)))),
                                    SizedBox(
                                      width: 90,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          InkWell(
                                            onTap: () => _editLine(index),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                    color:
                                                        Colors.blue.shade300),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Row(
                                                children: const [
                                                  Icon(Icons.edit,
                                                      size: 14,
                                                      color: Colors.blue),
                                                  SizedBox(width: 4),
                                                  Text('Edit',
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.blue)),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          InkWell(
                                            onTap: () => _removeLine(index),
                                            child: const Icon(
                                                Icons.delete_outline,
                                                color: Colors.red,
                                                size: 20),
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
                      ],
                          ),
                        ),
                      );
                    }),
                  )),
      ]));

  Widget _staticField(String label, String value) => _fieldLabel(
      label,
      Container(
          height: 32,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
              color: const Color(0xfff8fafc),
              border: Border.all(color: const Color(0xffc4c8cf)),
              borderRadius: BorderRadius.circular(3)),
          child: Text(value,
              style: const TextStyle(fontWeight: FontWeight.w600))));
  Widget _textField(String label, TextEditingController controller, String hint,
          [TextInputType? type, bool readOnly = false]) =>
      _fieldLabel(
          label,
          TextFormField(
              controller: controller,
              keyboardType: type,
              readOnly: readOnly,
              decoration: _inputDecoration(hint)));
  Widget _dropdown(String label, String? value, List<String> items,
          ValueChanged<String?> onChanged, String hint) =>
      _fieldLabel(
          label,
          Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xffc4c8cf)),
                  borderRadius: BorderRadius.circular(3)),
              child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                      value: items.contains(value) ? value : null,
                      isExpanded: true,
                      hint: Text(hint),
                      items: items
                          .map((item) => DropdownMenuItem(
                              value: item,
                              child: Text(item,
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1)))
                          .toList(),
                      onChanged: onChanged))));
  Widget _fieldLabel(String label, Widget field) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xff3c4051),
                letterSpacing: 0.4)),
        const SizedBox(height: 4),
        field
      ]);
  Widget _summaryField(String label, double value,
          [TextEditingController? controller]) =>
      Row(children: [
        Expanded(
            flex: 2,
            child: Text(label,
                style: const TextStyle(fontWeight: FontWeight.w600))),
        const SizedBox(width: 8),
        Flexible(
            flex: 3,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 190),
                child: controller == null
                ? Container(
                    height: 32,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                        color: const Color(0xffede9fe),
                        border: Border.all(color: const Color(0xffddd6fe)),
                        borderRadius: BorderRadius.circular(3)),
                    child: Text(value.toStringAsFixed(2),
                        style: const TextStyle(fontWeight: FontWeight.w700)))
                : TextFormField(
                    controller: controller,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: _inputDecoration('0'))))
      ]);
  Widget _actionButton(IconData icon, String label, Color background,
          Color foreground, VoidCallback onPressed) =>
      ElevatedButton.icon(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
              backgroundColor: background,
              foregroundColor: foreground,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6))),
          icon: Icon(icon, size: 18),
          label: Text(label));
  InputDecoration _inputDecoration(String hint) => InputDecoration(
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: Color(0xffc4c8cf))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: Color(0xffc4c8cf))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(3),
          borderSide: const BorderSide(color: Color(0xff7c3aed))));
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
      'Dec'
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  Widget _buildHistory() {
    final rows = _filteredVouchers;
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
            'Quotation History',
            style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xff2d3d57)),
          ),
          const SizedBox(height: 16),
          _buildModeToggle(),
          const SizedBox(height: 18),
          TextField(
            controller: _historySearchController,
            decoration: const InputDecoration(
              labelText: 'Search by quotation no or customer',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 18),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('No quotations saved yet'),
            )
          else
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xffdfe3ea)),
                borderRadius: BorderRadius.circular(8),
                color: const Color(0xfff0f3f7),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Quotation No')),
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Customer')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: rows
                      .map(
                        (voucher) => DataRow(
                          cells: [
                            DataCell(Text(voucher.voucherNo ?? '')),
                            DataCell(Text(voucher.date
                                .toIso8601String()
                                .split('T')
                                .first)),
                            DataCell(Text(voucher.customerName ?? '')),
                            DataCell(Text(
                                voucher.totalAmount.toStringAsFixed(2))),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.print_outlined),
                                    onPressed: () => _printVoucher(voucher),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: Colors.red),
                                    onPressed: () => _deleteVoucher(voucher),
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
        ],
      ),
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
      if (available >= 960) {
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
          cells.add(SizedBox(
              width: full ? available : cellWidth, child: child.child));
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

/// Notes/actions beside the totals on wide screens, stacked on narrow ones.
class _ResponsiveFooter extends StatelessWidget {
  final List<Widget> children;

  const _ResponsiveFooter({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth >= 720) {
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
    });
  }
}