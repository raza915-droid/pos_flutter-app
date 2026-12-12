import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border, BorderStyle;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/pages/account_management_page.dart';
import 'package:pos_flutter_app/pages/account_type_page.dart';
import 'package:pos_flutter_app/pages/city_page.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';
import 'package:pos_flutter_app/widgets/menu_header.dart';
import 'package:printing/printing.dart';

enum AccountsSubmenu {
  addAccount,
  accountList,
  accountBalance,
  accountType,
  cities,
}

class AccountsPage extends StatefulWidget {
  final AccountsSubmenu initialSubmenu;
  final ValueChanged<AccountsSubmenu>? onSubmenuChanged;

  const AccountsPage({
    super.key,
    this.initialSubmenu = AccountsSubmenu.addAccount,
    this.onSubmenuChanged,
  });

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  late AccountsSubmenu _selectedSubmenu;

  @override
  void initState() {
    super.initState();
    _selectedSubmenu = widget.initialSubmenu;
  }

  @override
  void didUpdateWidget(covariant AccountsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubmenu != widget.initialSubmenu &&
        widget.initialSubmenu != _selectedSubmenu) {
      _selectedSubmenu = widget.initialSubmenu;
    }
  }

  Widget _buildContent() {
    switch (_selectedSubmenu) {
      case AccountsSubmenu.addAccount:
      case AccountsSubmenu.accountList:
        return const AccountManagementPage();
      case AccountsSubmenu.accountBalance:
        return const AccountLedgerPage();
      case AccountsSubmenu.accountType:
        return const AccountTypePage();
      case AccountsSubmenu.cities:
        return const CityPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MenuHeader(section: MenuSection.accounts),
        Expanded(
          child: Padding(
            padding: Responsive.pagePadding(context),
            child: _buildContent(),
          ),
        ),
      ],
    );
  }
}

class _AccountLedgerLineItem {
  final String productName;
  final double qty;
  final double rate;
  final double amount;

  const _AccountLedgerLineItem({
    required this.productName,
    required this.qty,
    required this.rate,
    required this.amount,
  });
}

class _AccountLedgerRow {
  final DateTime date;
  final String invoiceNo;
  final String description;
  final double debit;
  final double credit;
  final double balance;
  final List<_AccountLedgerLineItem> items;

  const _AccountLedgerRow({
    required this.date,
    required this.invoiceNo,
    required this.description,
    required this.debit,
    required this.credit,
    required this.balance,
    this.items = const [],
  });
}

class AccountLedgerPage extends StatefulWidget {
  const AccountLedgerPage({super.key});

  @override
  State<AccountLedgerPage> createState() => _AccountLedgerPageState();
}

class _AccountLedgerPageState extends State<AccountLedgerPage> {
  final ApiClient _apiClient = ApiClient();

  List<Account> _accounts = [];
  List<AccountType> _accountTypes = [];

  DateTime _fromDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _toDate = DateTime.now();
  String _selectedAccountType = 'All Types';
  String? _selectedCustomer;
  List<_AccountLedgerRow> _ledgerRows = [];

  bool _isLoading = false; // Added for UI feedback

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final accounts = await _loadAccountsFromApi();
    final accountTypes = await _loadAccountTypesFromApi();

    if (!mounted) return;

    setState(() {
      _accounts = accounts;
      _accountTypes = accountTypes;
      if (_selectedCustomer != null &&
          !_accounts.any((a) => a.accountName == _selectedCustomer)) {
        _selectedCustomer = null;
      }
    });

    // Apply the filter immediately after loading accounts
    await _applyFilter();
  }

  Future<List<Account>> _loadAccountsFromApi() async {
    try {
      final data = await _apiClient.get('/accounts');
      return (data as List)
          .map((json) => Account.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
    } on ApiException catch (_) {
      return [];
    }
  }

  Future<List<AccountType>> _loadAccountTypesFromApi() async {
    try {
      final data = await _apiClient.get('/acct-types');
      return (data as List)
          .map((json) =>
              AccountType.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
    } on ApiException catch (_) {
      return [];
    }
  }

  List<String> get _customerOptions {
    final filtered = _selectedAccountType == 'All Types'
        ? _accounts
        : _accounts
            .where((account) => account.accountType == _selectedAccountType)
            .toList();
    final names = filtered.map((account) => account.accountName).toSet().toList()
      ..sort();
    return names;
  }

  Account? get _selectedAccountRecord {
    if (_selectedCustomer == null) {
      return null;
    }
    for (final account in _accounts) {
      if (account.accountName == _selectedCustomer) {
        return account;
      }
    }
    return null;
  }

  double get _totalDebit =>
      _ledgerRows.fold<double>(0, (sum, row) => sum + row.debit);

  double get _totalCredit =>
      _ledgerRows.fold<double>(0, (sum, row) => sum + row.credit);

  double get _closingBalance => _ledgerRows.isNotEmpty
      ? _ledgerRows.last.balance
      : (_selectedAccountRecord?.openingBalance ?? 0);

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse((value ?? '0').toString()) ?? 0;
  }

  // --- REWRITTEN: Now fetches from the /ledger endpoint based on acctdetails ---
  Future<void> _applyFilter() async {
    final account = _selectedAccountRecord;
    if (account == null) {
      setState(() {
        _ledgerRows = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final fromStr = _formatDate(_fromDate);
    final toStr = _formatDate(_toDate);
    final acctId = account.acctId;

    try {
      final response = await _apiClient
          .get('/ledger?acctId=$acctId&fromDate=$fromStr&toDate=$toStr');

      final List<_AccountLedgerRow> fetchedRows = (response as List).map((json) {
        // 👈 FIX: Check for InvoiceNo, VoucherNo, or DocumentNo
        String docNo = '';
        if (json['InvoiceNo'] != null && json['InvoiceNo'].toString().isNotEmpty) {
           docNo = json['InvoiceNo'].toString();
        } else if (json['VoucherNo'] != null && json['VoucherNo'].toString().isNotEmpty) {
           docNo = json['VoucherNo'].toString();
        } else if (json['DocumentNo'] != null) {
           docNo = json['DocumentNo'].toString();
        }

        // 👈 FIX: Check for lowercase keys just in case
        if (docNo.isEmpty && json['invoiceNo'] != null) {
           docNo = json['invoiceNo'].toString();
        }
        
        return _AccountLedgerRow(
          date: DateTime.tryParse(json['date'] ?? json['Date'] ?? '') ?? DateTime.now(),
          invoiceNo: docNo, 
          // 👈 FIX: If description is empty, show "Voucher Entry"
          description: (json['description']?.toString().isEmpty ?? true) 
              ? 'Voucher Entry' 
              : json['description'].toString(),
          debit: _toDouble(json['debit'] ?? json['Debit']),
          credit: _toDouble(json['credit'] ?? json['Credit']),
          balance: _toDouble(json['balance'] ?? json['Balance']),
          items: [], 
        );
;
      }).toList();

      if (!mounted) return;
      setState(() {
        _ledgerRows = fetchedRows;
      });
    } on ApiException catch (e) {
      debugPrint('Error fetching ledger: $e');
      if (!mounted) return;
      setState(() {
        _ledgerRows = [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load ledger: ${e.message}')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }


  Future<void> _pickDate({required bool isFromDate}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFromDate ? _fromDate : _toDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      if (isFromDate) {
        _fromDate = picked;
      } else {
        _toDate = picked;
      }
    });
  }

  void _openPrintPreview() {
    final account = _selectedAccountRecord;
    if (account == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a customer to preview the ledger.')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AccountLedgerPrintPreviewPage(
          account: account,
          fromDate: _fromDate,
          toDate: _toDate,
          rows: _ledgerRows,
          totalDebit: _totalDebit,
          totalCredit: _totalCredit,
          closingBalance: _closingBalance,
        ),
      ),
    );
  }

  Future<void> _exportExcel() async {
    final account = _selectedAccountRecord;
    if (account == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a customer to export the ledger.')),
      );
      return;
    }

    final bytes = _buildAccountLedgerExcelBytes(
      account: account,
      fromDate: _fromDate,
      toDate: _toDate,
      rows: _ledgerRows,
      totalDebit: _totalDebit,
      totalCredit: _totalCredit,
      closingBalance: _closingBalance,
    );

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Account Ledger',
      fileName: 'account_ledger_${account.accountName}.xlsx',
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
        SnackBar(content: Text('Ledger exported to $savedPath')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to export ledger: $e')),
      );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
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
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xfff39b36),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.calendar_today,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabeledDropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) itemLabel,
    required ValueChanged<T?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
        const SizedBox(height: 6),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xffd9dde5)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: items.contains(value) ? value : null,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              hint: Text(itemLabel(value)),
              items: items
                  .map(
                    (item) => DropdownMenuItem<T>(
                      value: item,
                      child: Text(
                        itemLabel(item),
                        style: const TextStyle(
                          color: Color(0xff2a334c),
                          fontSize: 15,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
              dropdownColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _responsiveFields(List<Widget> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 14.0;
        final w = constraints.maxWidth;
        final columns = w >= 900 ? 4 : (w >= 520 ? 2 : 1);
        final fieldWidth = (w - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            for (final field in fields) SizedBox(width: fieldWidth, child: field),
          ],
        );
      },
    );
  }

  Widget _sectionHeading(String title) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 4,
          height: 22,
          color: const Color(0xfff2c94c),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: Color(0xff2d3d57),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xff55627f),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Color(0xff2b3344),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = _selectedAccountRecord;
    final totalDebit =
        _ledgerRows.fold<double>(0, (sum, row) => sum + row.debit);
    final totalCredit =
        _ledgerRows.fold<double>(0, (sum, row) => sum + row.credit);
    final closingBalance = _ledgerRows.isNotEmpty
        ? _ledgerRows.last.balance
        : (account?.openingBalance ?? 0);

    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.value(context, mobile: 12.0, desktop: 18.0),
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: const Color(0xfff5f5f6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xffdfe3ea)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Account Ledger',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Color(0xff2d3d57),
              ),
            ),
            const SizedBox(height: 18),
            _responsiveFields([
                _buildDateField(
                    label: 'FROM DATE',
                    value: _formatDate(_fromDate),
                    onTap: () => _pickDate(isFromDate: true),
                ),
                _buildDateField(
                    label: 'TO DATE',
                    value: _formatDate(_toDate),
                    onTap: () => _pickDate(isFromDate: false),
                ),
                _buildLabeledDropdown<String>(
                    label: 'ACCOUNT TYPE',
                    value: _selectedAccountType,
                    items: [
                      'All Types',
                      ..._accountTypes.map((type) => type.name),
                    ],
                    itemLabel: (value) => value,
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }
                      setState(() {
                        _selectedAccountType = value;
                        if (_selectedCustomer != null &&
                            !_customerOptions.contains(_selectedCustomer)) {
                          _selectedCustomer = null;
                        }
                      });
                    },
                ),
                _buildLabeledDropdown<String?>(
                    label: 'CUSTOMER',
                    value: _selectedCustomer,
                    items: _customerOptions,
                    itemLabel: (value) => value ?? 'Select Customer',
                    onChanged: (value) {
                      setState(() {
                        _selectedCustomer = value;
                      });
                    },
                ),
            ]),
            const SizedBox(height: 18),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _applyFilter(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff7c6fee),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.search, size: 18),
                    label: const Text('Filter'),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _openPrintPreview,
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
                    onPressed: _exportExcel,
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
            const SizedBox(height: 24),
            Center(child: _sectionHeading('Account Details')),
            const SizedBox(height: 10),
            const Divider(),
            LayoutBuilder(
              builder: (context, constraints) {
                final left = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoLine('Customer Name:', account?.accountName ?? ''),
                    _infoLine('Address:', account?.address ?? ''),
                    _infoLine('City:', account?.cityName ?? ''),
                  ],
                );
                final right = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoLine('From', _formatDate(_fromDate)),
                    _infoLine('To', _formatDate(_toDate)),
                  ],
                );
                if (constraints.maxWidth < 560) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [left, right],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: left),
                    Expanded(child: right),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xffd5d9e2)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tableWidth =
                      constraints.maxWidth > 680 ? constraints.maxWidth : 680.0;
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    primary: false,
                    child: SizedBox(
                      width: tableWidth,
                      child: Column(
                children: [
                  Container(
                    color: const Color(0xfff0f3f7),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    child: const Row(
                      children: [
                        Expanded(
                            flex: 2,
                            child: Text('Date',
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                            flex: 2,
                            child: Text('Invoice No',
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                            flex: 3,
                            child: Text('Description',
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                            child: Text('Debit',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                            child: Text('Credit',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                            child: Text('Balance',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontWeight: FontWeight.w700))),
                      ],
                    ),
                  ),
                  if (_isLoading)
                    const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_ledgerRows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 14),
                      child: Row(
                        children: const [
                          Expanded(flex: 2, child: Text('')),
                          Expanded(flex: 2, child: Text('')),
                          Expanded(flex: 3, child: Text('')),
                          Expanded(
                              child: Text('0.00', textAlign: TextAlign.right)),
                          Expanded(
                              child: Text('0.00', textAlign: TextAlign.right)),
                          Expanded(
                              child: Text('0.00', textAlign: TextAlign.right)),
                        ],
                      ),
                    )
                  else
                    ..._ledgerRows.map(
                      (row) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: Color(0xffeef1f5)),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                                flex: 2,
                                child: Text(_formatDate(row.date))),
                            Expanded(flex: 2, child: Text(row.invoiceNo)),
                            Expanded(flex: 3, child: Text(row.description)),
                            Expanded(
                                child: Text(row.debit.toStringAsFixed(2),
                                    textAlign: TextAlign.right)),
                            Expanded(
                                child: Text(row.credit.toStringAsFixed(2),
                                    textAlign: TextAlign.right)),
                            Expanded(
                                child: Text(row.balance.toStringAsFixed(2),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700))),
                          ],
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Color(0xffd5d9e2)),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                            flex: 2,
                            child: Text('Totals',
                                style: TextStyle(fontWeight: FontWeight.w700))),
                        const Expanded(flex: 2, child: SizedBox()),
                        const Expanded(flex: 3, child: SizedBox()),
                        Expanded(
                            child: Text(totalDebit.toStringAsFixed(2),
                                textAlign: TextAlign.right,
                                style:
                                    const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                            child: Text(totalCredit.toStringAsFixed(2),
                                textAlign: TextAlign.right,
                                style:
                                    const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(
                            child: Text(closingBalance.toStringAsFixed(2),
                                textAlign: TextAlign.right,
                                style:
                                    const TextStyle(fontWeight: FontWeight.w700))),
                      ],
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
  }
}

class _AccountLedgerPrintPreviewPage extends StatelessWidget {
  final Account account;
  final DateTime fromDate;
  final DateTime toDate;
  final List<_AccountLedgerRow> rows;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;

  const _AccountLedgerPrintPreviewPage({
    super.key,
    required this.account,
    required this.fromDate,
    required this.toDate,
    required this.rows,
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
  });

  Future<Uint8List> _buildPdf(PdfPageFormat format) async {
    return _buildAccountLedgerPdfBytes(
      account: account,
      fromDate: fromDate,
      toDate: toDate,
      rows: rows,
      totalDebit: totalDebit,
      totalCredit: totalCredit,
      closingBalance: closingBalance,
    );
  }

  Future<void> _exportExcel(BuildContext context) async {
    final bytes = _buildAccountLedgerExcelBytes(
      account: account,
      fromDate: fromDate,
      toDate: toDate,
      rows: rows,
      totalDebit: totalDebit,
      totalCredit: totalCredit,
      closingBalance: closingBalance,
    );

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Account Ledger',
      fileName: 'account_ledger_${account.accountName}.xlsx',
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
      SnackBar(content: Text('Ledger exported to $savedPath')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff0f8f83),
        foregroundColor: Colors.white,
        title: Text('Ledger Preview - ${account.accountName}'),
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
        pdfFileName: 'account_ledger_${account.accountName}.pdf',
      ),
    );
  }
}

String _formatLedgerDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

Future<Uint8List> _buildAccountLedgerPdfBytes({
  required Account account,
  required DateTime fromDate,
  required DateTime toDate,
  required List<_AccountLedgerRow> rows,
  required double totalDebit,
  required double totalCredit,
  required double closingBalance,
}) async {
  final document = pw.Document();
  final headerStyle = pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10);
  const cellStyle = pw.TextStyle(fontSize: 9);
  const itemStyle = pw.TextStyle(fontSize: 8, color: PdfColors.grey700);

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(24),
      header: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Account Ledger',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Customer: ${account.accountName}', style: headerStyle),
                  pw.Text('Address: ${account.address}', style: cellStyle),
                  pw.Text('City: ${account.cityName}', style: cellStyle),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('From: ${_formatLedgerDate(fromDate)}', style: cellStyle),
                  pw.Text('To: ${_formatLedgerDate(toDate)}', style: cellStyle),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Container(
            color: PdfColors.grey300,
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: pw.Row(
              children: [
                pw.Expanded(flex: 2, child: pw.Text('Date', style: headerStyle)),
                pw.Expanded(flex: 2, child: pw.Text('Invoice No', style: headerStyle)),
                pw.Expanded(flex: 3, child: pw.Text('Description', style: headerStyle)),
                pw.Expanded(child: pw.Text('Debit', style: headerStyle, textAlign: pw.TextAlign.right)),
                pw.Expanded(child: pw.Text('Credit', style: headerStyle, textAlign: pw.TextAlign.right)),
                pw.Expanded(child: pw.Text('Balance', style: headerStyle, textAlign: pw.TextAlign.right)),
              ],
            ),
          ),
        ],
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: 8),
        child: pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
        ),
      ),
      build: (context) {
        if (rows.isEmpty) {
          return [
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 16),
              child: pw.Text('No ledger entries for the selected filters.', style: cellStyle),
            ),
          ];
        }

        final widgets = <pw.Widget>[];
        for (final row in rows) {
          widgets.add(
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(flex: 2, child: pw.Text(_formatLedgerDate(row.date), style: cellStyle)),
                  pw.Expanded(flex: 2, child: pw.Text(row.invoiceNo, style: cellStyle)),
                  pw.Expanded(flex: 3, child: pw.Text(row.description, style: cellStyle)),
                  pw.Expanded(child: pw.Text(row.debit.toStringAsFixed(2), style: cellStyle, textAlign: pw.TextAlign.right)),
                  pw.Expanded(child: pw.Text(row.credit.toStringAsFixed(2), style: cellStyle, textAlign: pw.TextAlign.right)),
                  pw.Expanded(child: pw.Text(row.balance.toStringAsFixed(2), style: cellStyle, textAlign: pw.TextAlign.right)),
                ],
              ),
            ),
          );

          // invoice line-item breakdown printed underneath its parent row
          if (row.items.isNotEmpty) {
            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.only(left: 20, bottom: 6, top: 2),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      children: [
                        pw.Expanded(flex: 4, child: pw.Text('Product', style: itemStyle)),
                        pw.Expanded(child: pw.Text('Qty', style: itemStyle, textAlign: pw.TextAlign.right)),
                        pw.Expanded(child: pw.Text('Rate', style: itemStyle, textAlign: pw.TextAlign.right)),
                        pw.Expanded(child: pw.Text('Amount', style: itemStyle, textAlign: pw.TextAlign.right)),
                      ],
                    ),
                    for (final line in row.items)
                      pw.Row(
                        children: [
                          pw.Expanded(flex: 4, child: pw.Text(line.productName, style: itemStyle)),
                          pw.Expanded(child: pw.Text(line.qty.toStringAsFixed(0), style: itemStyle, textAlign: pw.TextAlign.right)),
                          pw.Expanded(child: pw.Text(line.rate.toStringAsFixed(2), style: itemStyle, textAlign: pw.TextAlign.right)),
                          pw.Expanded(child: pw.Text(line.amount.toStringAsFixed(2), style: itemStyle, textAlign: pw.TextAlign.right)),
                        ],
                      ),
                  ],
                ),
              ),
            );
          }
        }

        widgets.add(
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: PdfColors.black, width: 1)),
            ),
            child: pw.Row(
              children: [
                pw.Expanded(flex: 2, child: pw.Text('Totals', style: headerStyle)),
                pw.Expanded(flex: 2, child: pw.SizedBox()),
                pw.Expanded(flex: 3, child: pw.SizedBox()),
                pw.Expanded(child: pw.Text(totalDebit.toStringAsFixed(2), style: headerStyle, textAlign: pw.TextAlign.right)),
                pw.Expanded(child: pw.Text(totalCredit.toStringAsFixed(2), style: headerStyle, textAlign: pw.TextAlign.right)),
                pw.Expanded(child: pw.Text(closingBalance.toStringAsFixed(2), style: headerStyle, textAlign: pw.TextAlign.right)),
              ],
            ),
          ),
        );

        return widgets;
      },
    ),
  );

  return document.save();
}

Uint8List _buildAccountLedgerExcelBytes({
  required Account account,
  required DateTime fromDate,
  required DateTime toDate,
  required List<_AccountLedgerRow> rows,
  required double totalDebit,
  required double totalCredit,
  required double closingBalance,
}) {
  final workbook = Excel.createExcel();
  final sheetName = 'Ledger';
  final sheet = workbook[sheetName];
  if (workbook.getDefaultSheet() != null && workbook.getDefaultSheet() != sheetName) {
    workbook.delete(workbook.getDefaultSheet()!);
  }

  void addRow(List<CellValue?> values) {
    sheet.appendRow(values);
  }

  addRow([TextCellValue('Account Ledger')]);
  addRow([TextCellValue('Customer'), TextCellValue(account.accountName)]);
  addRow([TextCellValue('Address'), TextCellValue(account.address)]);
  addRow([TextCellValue('City'), TextCellValue(account.cityName)]);
  addRow([
    TextCellValue('From'),
    TextCellValue(_formatLedgerDate(fromDate)),
    TextCellValue('To'),
    TextCellValue(_formatLedgerDate(toDate)),
  ]);
  addRow([]);
  addRow([
    TextCellValue('Date'),
    TextCellValue('Invoice No'),
    TextCellValue('Description'),
    TextCellValue('Debit'),
    TextCellValue('Credit'),
    TextCellValue('Balance'),
  ]);

  for (final row in rows) {
    addRow([
      TextCellValue(_formatLedgerDate(row.date)),
      TextCellValue(row.invoiceNo),
      TextCellValue(row.description),
      DoubleCellValue(row.debit),
      DoubleCellValue(row.credit),
      DoubleCellValue(row.balance),
    ]);

    for (final line in row.items) {
      addRow([
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue('  ${line.productName}'),
        TextCellValue('Qty: ${line.qty.toStringAsFixed(0)}'),
        TextCellValue('Rate: ${line.rate.toStringAsFixed(2)}'),
        DoubleCellValue(line.amount),
      ]);
    }
  }

  addRow([]);
  addRow([
    TextCellValue('Totals'),
    TextCellValue(''),
    TextCellValue(''),
    DoubleCellValue(totalDebit),
    DoubleCellValue(totalCredit),
    DoubleCellValue(closingBalance),
  ]);

  final bytes = workbook.encode();
  return Uint8List.fromList(bytes ?? <int>[]);
}