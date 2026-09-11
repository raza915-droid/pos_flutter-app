import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pos_flutter_app/pages/business_management_page.dart';
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';
import 'package:pos_flutter_app/widgets/menu_header.dart';
import 'package:printing/printing.dart';

enum VoucherSubmenu {
  cashReceipt,
  cashPaid,
  journalVoucher,
  voucherList,
}

class CashReceiptVoucher {
  final String id;
  final String voucherNo;
  final DateTime date;
  final String customerName;
  final String address;
  final String city;
  final double openingBalance;
  final String description;
  final double amountReceived;
  final bool isPosted;

  CashReceiptVoucher({
    required this.id,
    required this.voucherNo,
    required this.date,
    required this.customerName,
    required this.address,
    required this.city,
    required this.openingBalance,
    required this.description,
    required this.amountReceived,
    this.isPosted = false,
  });

  double get balance => openingBalance - amountReceived;

  Map<String, dynamic> toJson() => {
        'id': id,
        'voucherNo': voucherNo,
        'date': date.toIso8601String(),
        'customerName': customerName,
        'address': address,
        'city': city,
        'openingBalance': openingBalance,
        'description': description,
        'amountReceived': amountReceived,
        'isPosted': isPosted,
      };

  factory CashReceiptVoucher.fromJson(Map<String, dynamic> json) {
    return CashReceiptVoucher(
      id: (json['id'] ?? '').toString(),
      voucherNo: (json['voucherNo'] ?? '').toString(),
      date: DateTime.tryParse((json['date'] ?? '').toString()) ?? DateTime.now(),
      customerName: (json['customerName'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      openingBalance: _toDouble(json['openingBalance']),
      description: (json['description'] ?? '').toString(),
      amountReceived: _toDouble(json['amountReceived']),
      isPosted: json['isPosted'] == true,
    );
  }
}

class VouchersPage extends StatefulWidget {
  final VoucherSubmenu initialSubmenu;
  final ValueChanged<VoucherSubmenu>? onSubmenuChanged;

  const VouchersPage({
    Key? key,
    this.initialSubmenu = VoucherSubmenu.cashReceipt,
    this.onSubmenuChanged,
  }) : super(key: key);

  @override
  State<VouchersPage> createState() => _VouchersPageState();
}

class _VouchersPageState extends State<VouchersPage> {
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService = BusinessContextService();
  static const String _voucherStorageKey = 'vouchers';
  static const String _accountsStorageKey = 'accounts';

  final TextEditingController _voucherSearchController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountReceivedController = TextEditingController(text: '0');
    final TextEditingController _journalDebitDescriptionController =
      TextEditingController();
    final TextEditingController _journalCreditDescriptionController =
      TextEditingController();
    final TextEditingController _journalDebitAmountController =
      TextEditingController(text: '0');
    final TextEditingController _journalCreditAmountController =
      TextEditingController(text: '0');

  late VoucherSubmenu _selectedSubmenu;
  VoucherSubmenu _historyFilter = VoucherSubmenu.cashReceipt;
  List<CashReceiptVoucher> _vouchers = [];
  List<Map<String, dynamic>> _accounts = [];

  DateTime _selectedDate = DateTime.now();
  String _voucherNo = '';
  String? _selectedCustomer;
  String _address = '';
  String _city = '';
  double _openingBalance = 0;
  DateTime _journalDebitDate = DateTime.now();
  DateTime _journalCreditDate = DateTime.now();
  String? _journalDebitAccount;
  String? _journalCreditAccount;
  String _journalDebitAddress = '';
  String _journalCreditAddress = '';
  String _journalDebitCity = '';
  String _journalCreditCity = '';
  double _journalDebitOpeningBalance = 0;
  double _journalCreditOpeningBalance = 0;
  int _currentVoucherIndex = -1;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _selectedSubmenu = widget.initialSubmenu;
    _loadInitialData();
    _amountReceivedController.addListener(_rebuildUi);
    _journalDebitAmountController.addListener(_rebuildUi);
    _journalCreditAmountController.addListener(_rebuildUi);
  }

  @override
  void didUpdateWidget(covariant VouchersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubmenu != widget.initialSubmenu &&
        widget.initialSubmenu != _selectedSubmenu) {
      _selectedSubmenu = widget.initialSubmenu;
      if (_selectedSubmenu != VoucherSubmenu.voucherList) {
        _resetFormForNew();
      }
    }
  }

  @override
  void dispose() {
    _voucherSearchController.dispose();
    _descriptionController.dispose();
    _amountReceivedController.dispose();
    _journalDebitDescriptionController.dispose();
    _journalCreditDescriptionController.dispose();
    _journalDebitAmountController.dispose();
    _journalCreditAmountController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await _loadAccounts();
    await _loadVouchers();
    if (!mounted) {
      return;
    }
    if (_selectedSubmenu == VoucherSubmenu.voucherList) {
      return;
    }

    _resetFormForNew();
  }

  Future<void> _loadAccounts() async {
    final scopedKey = await _businessContextService.scopedKey(_accountsStorageKey);
    final loadedAccounts = await _persistenceService.loadList<Map<String, dynamic>>(
      scopedKey,
      (json) => json,
    );
    final fallbackAccounts = loadedAccounts.isEmpty && scopedKey != _accountsStorageKey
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
    });
  }

  Future<void> _loadVouchers() async {
    final scopedKey = await _businessContextService.scopedKey(_voucherStorageKey);
    final loadedVouchers = await _persistenceService.loadList<CashReceiptVoucher>(
      scopedKey,
      (json) => CashReceiptVoucher.fromJson(json),
    );
    final fallbackVouchers = loadedVouchers.isEmpty && scopedKey != _voucherStorageKey
        ? await _persistenceService.loadList<CashReceiptVoucher>(
            _voucherStorageKey,
            (json) => CashReceiptVoucher.fromJson(json),
          )
        : loadedVouchers;

    if (!mounted) {
      return;
    }

    setState(() {
      _vouchers = fallbackVouchers;
    });
  }

  Future<void> _saveVouchers() async {
    final scopedKey = await _businessContextService.scopedKey(_voucherStorageKey);
    await _persistenceService.saveList<CashReceiptVoucher>(
      scopedKey,
      _vouchers,
      (voucher) => voucher.toJson(),
    );
  }

  List<String> get _customerNames {
    return _accounts
        .map((item) => (item['accountName'] as String?)?.trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  Map<String, dynamic>? _findCustomer(String name) {
    for (final account in _accounts) {
      final accountName = (account['accountName'] ?? '').toString();
      if (accountName == name) {
        return account;
      }
    }
    return null;
  }

  double get _amountReceived {
    return double.tryParse(_amountReceivedController.text.trim()) ?? 0;
  }

  double get _balance => _openingBalance - _amountReceived;

  double get _journalDebitAmount {
    final value = double.tryParse(_journalDebitAmountController.text.trim()) ?? 0;
    return value.isFinite ? value : 0;
  }

  double get _journalCreditAmount {
    final value = double.tryParse(_journalCreditAmountController.text.trim()) ?? 0;
    return value.isFinite ? value : 0;
  }

  double get _journalDebitBalance =>
      _journalDebitOpeningBalance - _journalDebitAmount;

  double get _journalCreditBalance =>
      _journalCreditOpeningBalance - _journalCreditAmount;

  VoucherSubmenu _submenuFromVoucherNo(String voucherNo) {
    final normalized = voucherNo.trim().toUpperCase();
    if (normalized.startsWith('CP-')) {
      return VoucherSubmenu.cashPaid;
    }
    if (normalized.startsWith('JV-')) {
      return VoucherSubmenu.journalVoucher;
    }
    return VoucherSubmenu.cashReceipt;
  }

  String _voucherPrefix(VoucherSubmenu submenu) {
    switch (submenu) {
      case VoucherSubmenu.cashReceipt:
        return 'CR';
      case VoucherSubmenu.cashPaid:
        return 'CP';
      case VoucherSubmenu.journalVoucher:
        return 'JV';
      case VoucherSubmenu.voucherList:
        return 'CR';
    }
  }

  String _voucherTitle(VoucherSubmenu submenu) {
    switch (submenu) {
      case VoucherSubmenu.cashReceipt:
        return 'Cash Receipt';
      case VoucherSubmenu.cashPaid:
        return 'Cash Paid';
      case VoucherSubmenu.journalVoucher:
        return 'Journal Voucher';
      case VoucherSubmenu.voucherList:
        return 'Voucher List';
    }
  }

  String _amountLabel(VoucherSubmenu submenu) {
    switch (submenu) {
      case VoucherSubmenu.cashReceipt:
        return 'Amount Received';
      case VoucherSubmenu.cashPaid:
        return 'Amount Paid';
      case VoucherSubmenu.journalVoucher:
        return 'Amount';
      case VoucherSubmenu.voucherList:
        return 'Amount';
    }
  }

  List<CashReceiptVoucher> _filteredVouchersForList() {
    return _vouchers.where((voucher) {
      return _submenuFromVoucherNo(voucher.voucherNo) == _historyFilter;
    }).toList();
  }

  void _rebuildUi() {
    if (mounted) {
      setState(() {});
    }
  }

  void _resetFormForNew() {
    _descriptionController.text = '';
    _amountReceivedController.text = '0';
    _voucherSearchController.clear();
    final defaultCustomer = _customerNames.isNotEmpty ? _customerNames.first : null;
    setState(() {
      _selectedDate = DateTime.now();
      _voucherNo = _generateNextVoucherNo(_selectedSubmenu);
      _selectedCustomer = defaultCustomer;
      _address = '';
      _city = '';
      _openingBalance = 0;
      _currentVoucherIndex = -1;
      _isEditing = false;
    });
    _syncCustomerDetails(_selectedCustomer);
  }

  String _generateNextVoucherNo(VoucherSubmenu submenu) {
    final prefix = _voucherPrefix(submenu);
    var max = 0;
    for (final voucher in _vouchers) {
      final text = voucher.voucherNo.trim();
      if (!text.startsWith('$prefix-')) {
        continue;
      }
      final numberText = text.split('-').last;
      final number = int.tryParse(numberText);
      if (number != null && number > max) {
        max = number;
      }
    }
    return '$prefix-${(max + 1).toString().padLeft(5, '0')}';
  }

  void _syncCustomerDetails(String? customerName) {
    final selected = customerName == null ? null : _findCustomer(customerName);
    _address = (selected?['address'] ?? '').toString();
    _city = (selected?['cityName'] ?? '').toString();
    _openingBalance = _toDouble(selected?['openingBalance']);
  }

  void _syncJournalDebitDetails(String? accountName) {
    final selected = accountName == null ? null : _findCustomer(accountName);
    _journalDebitAddress = (selected?['address'] ?? '').toString();
    _journalDebitCity = (selected?['cityName'] ?? '').toString();
    _journalDebitOpeningBalance = _toDouble(selected?['openingBalance']);
  }

  void _syncJournalCreditDetails(String? accountName) {
    final selected = accountName == null ? null : _findCustomer(accountName);
    _journalCreditAddress = (selected?['address'] ?? '').toString();
    _journalCreditCity = (selected?['cityName'] ?? '').toString();
    _journalCreditOpeningBalance = _toDouble(selected?['openingBalance']);
  }

  void _onCustomerChanged(String? customerName) {
    setState(() {
      _selectedCustomer = customerName;
      _syncCustomerDetails(customerName);
    });
  }

  void _pickDate() async {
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

  void _pickJournalDate({required bool isDebit}) async {
    final currentDate = isDebit ? _journalDebitDate : _journalCreditDate;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) {
      return;
    }
    setState(() {
      if (isDebit) {
        _journalDebitDate = pickedDate;
      } else {
        _journalCreditDate = pickedDate;
      }
    });
  }

  void _findVoucher() {
    final query = _voucherSearchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      _showSnack('Enter voucher number to find');
      return;
    }

    final index = _vouchers.indexWhere(
      (voucher) => voucher.voucherNo.toLowerCase() == query,
    );

    if (index == -1) {
      _showSnack('Voucher not found');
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
      _showSnack('This voucher is posted and locked for editing.');
      return;
    }
    _descriptionController.text = voucher.description;
    _amountReceivedController.text = voucher.amountReceived.toStringAsFixed(2);
    final voucherSubmenu = _submenuFromVoucherNo(voucher.voucherNo);

    if (voucherSubmenu == VoucherSubmenu.journalVoucher) {
      String? debitAccount;
      String? creditAccount;
      final parties = voucher.customerName.split('->');
      if (parties.length == 2) {
        debitAccount = parties[0].trim();
        creditAccount = parties[1].trim();
      }

      var debitDescription = voucher.description;
      var creditDescription = '';
      if (voucher.description.contains('| CR:')) {
        final parts = voucher.description.split('| CR:');
        if (parts.isNotEmpty) {
          debitDescription = parts.first.trim();
          if (debitDescription.startsWith('DR:')) {
            debitDescription = debitDescription.substring(3).trim();
          }
        }
        if (parts.length > 1) {
          creditDescription = parts[1].trim();
        }
      }

      _journalDebitDescriptionController.text = debitDescription;
      _journalCreditDescriptionController.text = creditDescription;
      _journalDebitAmountController.text = voucher.amountReceived.toStringAsFixed(2);
      _journalCreditAmountController.text = voucher.amountReceived.toStringAsFixed(2);

      setState(() {
        _currentVoucherIndex = index;
        _selectedDate = voucher.date;
        _voucherNo = voucher.voucherNo;
        _selectedSubmenu = voucherSubmenu;
        _journalDebitDate = voucher.date;
        _journalCreditDate = voucher.date;
        _journalDebitAccount = _customerNames.contains(debitAccount)
            ? debitAccount
            : null;
        _journalCreditAccount = _customerNames.contains(creditAccount)
            ? creditAccount
            : null;
        _syncJournalDebitDetails(_journalDebitAccount);
        _syncJournalCreditDetails(_journalCreditAccount);
        _isEditing = true;
      });
      return;
    }

    setState(() {
      _currentVoucherIndex = index;
      _selectedDate = voucher.date;
      _voucherNo = voucher.voucherNo;
      _selectedSubmenu = voucherSubmenu;
      _selectedCustomer = _customerNames.contains(voucher.customerName)
          ? voucher.customerName
          : null;
      _address = voucher.address;
      _city = voucher.city;
      _openingBalance = voucher.openingBalance;
      _isEditing = true;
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

  Future<void> _saveCashReceipt() async {
    if (_selectedSubmenu == VoucherSubmenu.journalVoucher) {
      await _saveJournalVoucher();
      return;
    }

    if (_currentVoucherIndex >= 0 &&
        _currentVoucherIndex < _vouchers.length &&
        _vouchers[_currentVoucherIndex].isPosted) {
      _showSnack('This voucher is posted and locked for editing.');
      return;
    }

    if (_selectedCustomer == null || _selectedCustomer!.trim().isEmpty) {
      _showSnack('Please select customer');
      return;
    }

    if (_amountReceived <= 0) {
      _showSnack('Amount received must be greater than zero');
      return;
    }

    final voucher = CashReceiptVoucher(
      id: _currentVoucherIndex >= 0
          ? _vouchers[_currentVoucherIndex].id
          : DateTime.now().millisecondsSinceEpoch.toString(),
      voucherNo: _voucherNo,
      date: _selectedDate,
      customerName: _selectedCustomer!,
      address: _address,
      city: _city,
      openingBalance: _openingBalance,
      description: _descriptionController.text.trim(),
      amountReceived: _amountReceived,
    );

    setState(() {
      if (_currentVoucherIndex >= 0 && _currentVoucherIndex < _vouchers.length) {
        _vouchers[_currentVoucherIndex] = voucher;
      } else {
        _vouchers.add(voucher);
        _currentVoucherIndex = _vouchers.length - 1;
      }
      _isEditing = false;
    });

    await _saveVouchers();
    _showSnack('${_voucherTitle(_selectedSubmenu)} saved successfully');
  }

  Future<void> _saveJournalVoucher() async {
    if (_currentVoucherIndex >= 0 &&
        _currentVoucherIndex < _vouchers.length &&
        _vouchers[_currentVoucherIndex].isPosted) {
      _showSnack('This voucher is posted and locked for editing.');
      return;
    }

    if (_journalDebitAccount == null || _journalDebitAccount!.trim().isEmpty) {
      _showSnack('Please select debit account');
      return;
    }

    if (_journalCreditAccount == null || _journalCreditAccount!.trim().isEmpty) {
      _showSnack('Please select credit account');
      return;
    }

    if (_journalDebitAmount <= 0 || _journalCreditAmount <= 0) {
      _showSnack('Debit and credit amounts must be greater than zero');
      return;
    }

    if ((_journalDebitAmount - _journalCreditAmount).abs() > 0.0001) {
      _showSnack('Debit and credit amounts must be equal');
      return;
    }

    final voucher = CashReceiptVoucher(
      id: _currentVoucherIndex >= 0
          ? _vouchers[_currentVoucherIndex].id
          : DateTime.now().millisecondsSinceEpoch.toString(),
      voucherNo: _voucherNo,
      date: _journalDebitDate,
      customerName: '${_journalDebitAccount!} -> ${_journalCreditAccount!}',
      address: _journalDebitAddress,
      city: _journalCreditCity,
      openingBalance: _journalDebitOpeningBalance,
      description:
          'DR:${_journalDebitDescriptionController.text.trim()} | CR:${_journalCreditDescriptionController.text.trim()}',
      amountReceived: _journalDebitAmount,
    );

    setState(() {
      if (_currentVoucherIndex >= 0 && _currentVoucherIndex < _vouchers.length) {
        _vouchers[_currentVoucherIndex] = voucher;
      } else {
        _vouchers.add(voucher);
        _currentVoucherIndex = _vouchers.length - 1;
      }
      _isEditing = false;
    });

    await _saveVouchers();
    _showSnack('Journal Voucher saved successfully');
  }

  void _cancelChanges() {
    if (_currentVoucherIndex >= 0 && _currentVoucherIndex < _vouchers.length) {
      _loadVoucherAt(_currentVoucherIndex);
      return;
    }
    _resetFormForNew();
  }

  String _formatAmount(double value) {
    if (!value.isFinite || value.isNaN) {
      return '0.00';
    }
    return value.toStringAsFixed(2);
  }

  Future<void> _printVoucher() async {
    CashReceiptVoucher? voucher;
    if (_currentVoucherIndex >= 0 && _currentVoucherIndex < _vouchers.length) {
      voucher = _vouchers[_currentVoucherIndex];
    }
    if (voucher == null &&
        (_voucherNo.trim().isEmpty || _selectedCustomer == null)) {
      _showSnack('Save the voucher before printing');
      return;
    }

    try {
      final businesses = await _persistenceService.loadList<Business>(
        BusinessContextService.businessesStorageKey,
        (json) => Business.fromJson(json),
      );
      final business = businesses.isNotEmpty ? businesses.first : null;
      final voucherNo = voucher?.voucherNo ?? _voucherNo;
      final voucherDate = voucher?.date ?? _selectedDate;
      final customerName = voucher?.customerName ?? _selectedCustomer ?? '';
      final address = voucher?.address ?? _address;
      final city = voucher?.city ?? _city;
      final openingBalance = voucher?.openingBalance ?? _openingBalance;
      final amountReceived = voucher?.amountReceived ?? _amountReceived;
      final isCashPaid =
          _submenuFromVoucherNo(voucherNo) == VoucherSubmenu.cashPaid;
      final document = pw.Document();
      final title = isCashPaid ? 'CASH PAID' : 'CASH RECEIPT';
      final amountLabel = isCashPaid ? 'Cash paid' : 'Cash received';
      final newBalance = isCashPaid
          ? openingBalance + amountReceived
          : openingBalance - amountReceived;

      document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          80 * PdfPageFormat.mm,
          200 * PdfPageFormat.mm,
          marginTop: 8 * PdfPageFormat.mm,
          marginBottom: 8 * PdfPageFormat.mm,
          marginLeft: 5 * PdfPageFormat.mm,
          marginRight: 5 * PdfPageFormat.mm,
        ),
        build: (_) {
          pw.Widget line() => pw.Divider(height: 10, thickness: 0.6);
          pw.Widget labelValue(String label, String value,
              {bool bold = false}) {
            return pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Text(label,
                      style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight:
                              bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
                ),
                pw.SizedBox(width: 5),
                pw.Expanded(
                  child: pw.Text(value,
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight:
                              bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
                ),
              ],
            );
          }

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text(
                business?.name.trim().isNotEmpty == true
                    ? business!.name
                    : 'SGR DELISH',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              if (business?.address.trim().isNotEmpty == true)
                pw.Text(business!.address,
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 8)),
              if (business?.phoneNo.trim().isNotEmpty == true)
                pw.Text('Phone No: ${business!.phoneNo}',
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 8)),
              pw.SizedBox(height: 7),
              pw.Text(title,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
                labelValue('Voucher No:', voucherNo, bold: true),
              line(),
                labelValue('Date:', _formatReceiptDate(voucherDate)),
                labelValue('Customer Name:', customerName),
                labelValue('Address:', address),
                if (city.trim().isNotEmpty) labelValue('City:', city),
              line(),
              labelValue('Previous Balance',
                  'Rs. ${_formatReceiptAmount(openingBalance)}',
                  bold: true),
              line(),
              labelValue(amountLabel,
                  'Rs. ${_formatReceiptAmount(amountReceived)}',
                  bold: true),
              labelValue('New Balance',
                  'Rs. ${_formatReceiptAmount(newBalance)}',
                  bold: true),
              pw.SizedBox(height: 12),
              line(),
              pw.SizedBox(height: 26),
              line(),
              pw.Text('Received By:',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            ],
          );
        },
      ),
      );

      final bytes = await document.save();
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (error) {
      if (mounted) {
        _showSnack('Unable to open print preview: $error');
      }
    }
  }

  String _formatReceiptDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.year.toString().padLeft(4, '0')}';
  }

  String _formatReceiptAmount(double amount) => amount.toStringAsFixed(2);

  Future<void> _deleteVoucher(CashReceiptVoucher voucher) async {
    setState(() {
      _vouchers.removeWhere((item) => item.id == voucher.id);
    });
    await _saveVouchers();
    if (_vouchers.isEmpty) {
      _resetFormForNew();
    } else {
      _loadVoucherAt((_currentVoucherIndex).clamp(0, _vouchers.length - 1));
    }
    _showSnack('Voucher deleted successfully');
  }

  Widget _buildFormField({
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xff334155),
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _buildExpandedFormField({
    required String label,
    required Widget child,
    int flex = 1,
  }) {
    return Expanded(
      flex: flex,
      child: _buildFormField(
        label: label,
        child: child,
      ),
    );
  }

  String? get _selectedCustomerForDropdown {
    final selected = _selectedCustomer;
    if (selected == null) {
      return null;
    }
    return _customerNames.contains(selected) ? selected : null;
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 42,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  Widget _buildJournalSidePanel({
    required String title,
    required String accountLabel,
    required DateTime selectedDate,
    required VoidCallback onPickDate,
    required String? selectedAccount,
    required ValueChanged<String?> onAccountChanged,
    required TextEditingController descriptionController,
    required String address,
    required String city,
    required String balanceText,
    required TextEditingController amountController,
  }) {
    final validSelectedAccount =
        selectedAccount != null && _customerNames.contains(selectedAccount)
            ? selectedAccount
            : null;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: Color(0xff262643),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const SizedBox(
                width: 95,
                child: Text(
                  'DATE:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff3f3f5a),
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 38,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xffd6d7e1)),
                  ),
                  child: Text(
                    selectedDate.toIso8601String().split('T').first,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                height: 34,
                width: 34,
                child: ElevatedButton(
                  onPressed: onPickDate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xfff59e0b),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  child: const Icon(Icons.calendar_today, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              SizedBox(
                width: 95,
                child: Text(
                  '$accountLabel:',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff3f3f5a),
                  ),
                ),
              ),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: validSelectedAccount,
                  items: _customerNames
                      .map(
                        (name) => DropdownMenuItem<String>(
                          value: name,
                          child: Text(name),
                        ),
                      )
                      .toList(),
                  onChanged: onAccountChanged,
                  decoration: InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                width: 95,
                child: Text(
                  'DESCRIPTION',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff3f3f5a),
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: descriptionController,
                  maxLines: 1,
                  decoration: InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'ACCOUNT DETAILS',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w500,
              color: Color(0xff4b4a65),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'ADDRESS: $address',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xff3f3f5a),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'CITY: $city',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xff3f3f5a),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'BALANCE: $balanceText',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xff3f3f5a),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const SizedBox(
                width: 95,
                child: Text(
                  'AMOUNT',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff3f3f5a),
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildJournalVoucherForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildJournalSidePanel(
                    title: 'Amount Received From',
                    accountLabel: 'ACCOUNT',
                    selectedDate: _journalDebitDate,
                    onPickDate: () => _pickJournalDate(isDebit: true),
                    selectedAccount: _journalDebitAccount,
                    onAccountChanged: (value) {
                      setState(() {
                        _journalDebitAccount = value;
                        _syncJournalDebitDetails(value);
                      });
                    },
                    descriptionController: _journalDebitDescriptionController,
                    address: _journalDebitAddress,
                    city: _journalDebitCity,
                    balanceText: _formatAmount(_journalDebitBalance),
                    amountController: _journalDebitAmountController,
                  ),
                  const SizedBox(width: 24),
                  _buildJournalSidePanel(
                    title: 'Amount Paid/Deposited',
                    accountLabel: 'CUSTOMERS',
                    selectedDate: _journalCreditDate,
                    onPickDate: () => _pickJournalDate(isDebit: false),
                    selectedAccount: _journalCreditAccount,
                    onAccountChanged: (value) {
                      setState(() {
                        _journalCreditAccount = value;
                        _syncJournalCreditDetails(value);
                      });
                    },
                    descriptionController: _journalCreditDescriptionController,
                    address: _journalCreditAddress,
                    city: _journalCreditCity,
                    balanceText: _formatAmount(_journalCreditBalance),
                    amountController: _journalCreditAmountController,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 38,
              child: ElevatedButton.icon(
                onPressed: _saveCashReceipt,
                icon: const Icon(Icons.save, size: 16),
                label: const Text(''),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff9f7aea),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashReceiptForm() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;
        final title = _voucherTitle(_selectedSubmenu);
        final amountLabel = _amountLabel(_selectedSubmenu);
        final form = Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xff1e293b),
                      ),
                    ),
                    Chip(
                      label: Text(_isEditing ? 'Editing' : 'New'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _voucherSearchController,
                        decoration: InputDecoration(
                          hintText: 'Voucher No',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                        onSubmitted: (_) => _findVoucher(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 170,
                      child: ElevatedButton.icon(
                        onPressed: _findVoucher,
                        icon: const Icon(Icons.search),
                        label: const Text('Find'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff8b5cf6),
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                _buildExpandedFormField(
                                  label: 'Date',
                                  flex: 2,
                                  child: InkWell(
                                    onTap: _pickDate,
                                    child: InputDecorator(
                                      decoration: InputDecoration(
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 14,
                                        ),
                                      ),
                                      child: Text(
                                        _selectedDate.toIso8601String().split('T').first,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                _buildExpandedFormField(
                                  label: 'Customer',
                                  flex: 3,
                                  child: DropdownButtonFormField<String>(
                                    initialValue: _selectedCustomerForDropdown,
                                    items: _customerNames
                                        .map(
                                          (name) => DropdownMenuItem<String>(
                                            value: name,
                                            child: Text(name),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: _onCustomerChanged,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildFormField(
                              label: 'Description',
                              child: TextField(
                                controller: _descriptionController,
                                maxLines: 4,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildFormField(
                              label: amountLabel,
                              child: TextField(
                                controller: _amountReceivedController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                _buildExpandedFormField(
                                  label: 'Address',
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: const Color(0xffcbd5e1)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(_address.isEmpty ? '-' : _address),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _buildExpandedFormField(
                                  label: 'City',
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: const Color(0xffcbd5e1)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(_city.isEmpty ? '-' : _city),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                _buildExpandedFormField(
                                  label: 'Balance',
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: const Color(0xffcbd5e1)),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _balance.toStringAsFixed(2),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  _buildFormField(
                    label: 'Date',
                    child: InkWell(
                      onTap: _pickDate,
                      child: InputDecorator(
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        child: Text(_selectedDate.toIso8601String().split('T').first),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormField(
                    label: 'Customer',
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCustomerForDropdown,
                      items: _customerNames
                          .map(
                            (name) => DropdownMenuItem<String>(
                              value: name,
                              child: Text(name),
                            ),
                          )
                          .toList(),
                      onChanged: _onCustomerChanged,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormField(
                    label: 'Address',
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xffcbd5e1)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(_address.isEmpty ? '-' : _address),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormField(
                    label: 'City',
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xffcbd5e1)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(_city.isEmpty ? '-' : _city),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormField(
                    label: 'Balance',
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xffcbd5e1)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _balance.toStringAsFixed(2),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormField(
                    label: 'Description',
                    child: TextField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildFormField(
                    label: amountLabel,
                    child: TextField(
                      controller: _amountReceivedController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildActionButton(
                          label: 'First',
                          icon: Icons.first_page,
                          color: const Color(0xff64748b),
                          onPressed: _goFirst,
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          label: 'Prev',
                          icon: Icons.navigate_before,
                          color: const Color(0xff64748b),
                          onPressed: _goPrevious,
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          label: 'Next',
                          icon: Icons.navigate_next,
                          color: const Color(0xff64748b),
                          onPressed: _goNext,
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          label: 'Last',
                          icon: Icons.last_page,
                          color: const Color(0xff64748b),
                          onPressed: _goLast,
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildActionButton(
                          label: 'New',
                          icon: Icons.add,
                          color: const Color(0xff8b5cf6),
                          onPressed: _resetFormForNew,
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          label: 'Save',
                          icon: Icons.save,
                          color: const Color(0xff22c55e),
                          onPressed: _saveCashReceipt,
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          label: 'Cancel',
                          icon: Icons.cancel,
                          color: const Color(0xffef4444),
                          onPressed: _cancelChanges,
                        ),
                        const SizedBox(width: 8),
                        _buildActionButton(
                          label: 'Print',
                          icon: Icons.print,
                          color: const Color(0xff8b5cf6),
                          onPressed: _printVoucher,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        return form;
      },
    );
  }

  Widget _buildVoucherList() {
    final listVouchers = _filteredVouchersForList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Voucher List',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xff1e293b),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Cash Receipt'),
                  selected: _historyFilter == VoucherSubmenu.cashReceipt,
                  onSelected: (_) => setState(() {
                    _historyFilter = VoucherSubmenu.cashReceipt;
                  }),
                ),
                ChoiceChip(
                  label: const Text('Cash Paid'),
                  selected: _historyFilter == VoucherSubmenu.cashPaid,
                  onSelected: (_) => setState(() {
                    _historyFilter = VoucherSubmenu.cashPaid;
                  }),
                ),
                ChoiceChip(
                  label: const Text('Journal Voucher'),
                  selected: _historyFilter == VoucherSubmenu.journalVoucher,
                  onSelected: (_) => setState(() {
                    _historyFilter = VoucherSubmenu.journalVoucher;
                  }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (listVouchers.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    'No ${_voucherTitle(_historyFilter).toLowerCase()} saved yet',
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  itemCount: listVouchers.length,
                  separatorBuilder: (_, __) => Divider(color: Colors.grey.shade300),
                  itemBuilder: (context, index) {
                    final voucher = listVouchers[index];
                    final dateStr = voucher.date.toIso8601String().split('T').first;
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Voucher: ${voucher.voucherNo}',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  dateStr,
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  voucher.customerName,
                                  style: const TextStyle(fontSize: 12),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  _voucherTitle(_submenuFromVoucherNo(voucher.voucherNo)),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.blue[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  voucher.amountReceived.toStringAsFixed(2),
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  'Bal: ${voucher.balance.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 90,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, size: 18),
                                  onPressed: () {
                                    final originalIndex = _vouchers.indexWhere((item) => item.id == voucher.id);
                                    if (originalIndex != -1) {
                                      _loadVoucherAt(originalIndex);
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.print, size: 18),
                                  tooltip: 'Print receipt',
                                  onPressed: () async {
                                    final originalIndex = _vouchers.indexWhere(
                                      (item) => item.id == voucher.id,
                                    );
                                    if (originalIndex == -1) {
                                      return;
                                    }
                                    setState(() {
                                      _currentVoucherIndex = originalIndex;
                                      _voucherNo = voucher.voucherNo;
                                      _selectedDate = voucher.date;
                                      _selectedCustomer = voucher.customerName;
                                      _address = voucher.address;
                                      _city = voucher.city;
                                      _openingBalance = voucher.openingBalance;
                                    });
                                    await _printVoucher();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, size: 18),
                                  onPressed: () => _deleteVoucher(voucher),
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
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MenuHeader(section: MenuSection.vouchers),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _selectedSubmenu == VoucherSubmenu.voucherList
                  ? _buildVoucherList()
                  : _selectedSubmenu == VoucherSubmenu.journalVoucher
                      ? _buildJournalVoucherForm()
                      : _buildCashReceiptForm(),
            ),
          ),
        ),
      ],
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) {
    final numeric = value.toDouble();
    return numeric.isFinite ? numeric : 0;
  }
  final parsed = double.tryParse((value ?? '0').toString()) ?? 0;
  return parsed.isFinite ? parsed : 0;
}
