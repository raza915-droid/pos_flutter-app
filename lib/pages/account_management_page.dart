import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class Account {
  final String id;
  final String accountCode;
  final String accountName;
  final String accountType;
  final String address;
  final String cityName;
  final String phoneNo;
  final String mobileNo;
  final double openingBalance;
  final String status;
  final String cnic;
  final String ntn;
  final String strn;

  Account({
    required this.id,
    required this.accountCode,
    required this.accountName,
    required this.accountType,
    required this.address,
    required this.cityName,
    required this.phoneNo,
    required this.mobileNo,
    required this.openingBalance,
    required this.status,
    required this.cnic,
    required this.ntn,
    required this.strn,
  });

  // ADD THIS GETTER: 
  // This bridges the String 'id' from your API to the Integer 'acctId' 
  // expected by your Node.js /ledger endpoint.
  int get acctId => int.tryParse(id) ?? 0;

  Account copyWith({
    String? id,
    String? accountCode,
    String? accountName,
    String? accountType,
    String? address,
    String? cityName,
    String? phoneNo,
    String? mobileNo,
    double? openingBalance,
    String? status,
    String? cnic,
    String? ntn,
    String? strn,
  }) {
    return Account(
      id: id ?? this.id,
      accountCode: accountCode ?? this.accountCode,
      accountName: accountName ?? this.accountName,
      accountType: accountType ?? this.accountType,
      address: address ?? this.address,
      cityName: cityName ?? this.cityName,
      phoneNo: phoneNo ?? this.phoneNo,
      mobileNo: mobileNo ?? this.mobileNo,
      openingBalance: openingBalance ?? this.openingBalance,
      status: status ?? this.status,
      cnic: cnic ?? this.cnic,
      ntn: ntn ?? this.ntn,
      strn: strn ?? this.strn,
    );
  }

  factory Account.fromApi(Map<String, dynamic> json) {
    double asDouble(dynamic v) =>
        (v is num) ? v.toDouble() : double.tryParse((v ?? '0').toString()) ?? 0;
    return Account(
      id: (json['AcctID'] ?? '').toString(),
      accountCode: (json['AcctCode'] ?? '').toString(),
      accountName: (json['AcctName'] ?? '').toString(),
      accountType: (json['AcctType'] ?? '').toString(),
      address: (json['Address'] ?? '').toString(),
      cityName: (json['CityName'] ?? '').toString(),
      phoneNo: (json['PhoneNo'] ?? '').toString(),
      mobileNo: (json['MobileNo1'] ?? '').toString(),
      openingBalance: asDouble(json['OBalance']),
      status: (json['Status'] ?? 'Active').toString(),
      cnic: (json['CNIC'] ?? '').toString(),
      ntn: (json['NTN'] ?? '').toString(),
      strn: (json['STRN'] ?? '').toString(),
    );
  }
}

class _FormRow extends StatelessWidget {
  final List<Widget> children;

  const _FormRow({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(children: children);
        }
        final fields = [
          for (final child in children)
            if (child is Expanded) child.child,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < fields.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              fields[i],
            ],
          ],
        );
      },
    );
  }
}

class AccountManagementPage extends StatefulWidget {
  const AccountManagementPage({super.key});

  @override
  State<AccountManagementPage> createState() => _AccountManagementPageState();
}

class _AccountManagementPageState extends State<AccountManagementPage> {
  List<Account> accounts = [];
  Account? _editingAccount;
  String _searchQuery = '';
  String? _selectedFilterAccountType;
  String? _selectedFilterCity;

  // Form Controllers
  final TextEditingController _accountNameController = TextEditingController();
  final TextEditingController _accountCodeController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneNoController = TextEditingController();
  final TextEditingController _mobileNoController = TextEditingController();
  final TextEditingController _openingBalanceController = TextEditingController();
  final TextEditingController _cnicController = TextEditingController();
  final TextEditingController _ntnController = TextEditingController();
  final TextEditingController _strnController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  // Dropdown selections
  String? _selectedAccountType;
  String? _selectedCity;
  String? _selectedStatus = 'Active';

  // Master data lists
  List<String> accountTypes = [];
  List<String> cities = [];
  List<String> statuses = ['Active', 'In-Active'];
  List<Map<String, String>> _accountTypeRecords = [];
  List<Map<String, String>> _cityRecords = [];
  List<Map<String, String>> _statusRecords = [];
  final ApiClient _apiClient = ApiClient();

  String? _accountTypeIdByName(String? name) {
    if (name == null) return null;
    for (final record in _accountTypeRecords) {
      if (record['name'] == name) return record['id'];
    }
    return null;
  }

  String? _cityIdByName(String? name) {
    if (name == null) return null;
    for (final record in _cityRecords) {
      if (record['name'] == name) return record['id'];
    }
    return null;
  }

  String? _statusIdByName(String? name) {
    if (name == null) return null;
    for (final record in _statusRecords) {
      if (record['name'] == name) return record['id'];
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadAccountTypes();
    _loadCities();
    _loadStatuses();
    _loadAccounts();
  }

  Future<void> _loadStatuses() async {
    try {
      final data = await _apiClient.get('/statuses');
      final records = (data as List)
          .map((item) => {
                'id': ((item as Map)['StatusID'] ?? '').toString(),
                'name': (item['Status'] ?? '').toString().trim(),
              })
          .where((record) => record['name']!.isNotEmpty)
          .toList();

      if (!mounted || records.isEmpty) {
        return;
      }

      setState(() {
        _statusRecords = records;
        statuses = records.map((r) => r['name']!).toSet().toList();

        if (!statuses.contains(_selectedStatus)) {
          _selectedStatus = statuses.first;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load statuses: ${e.message}')),
      );
    }
  }

  Future<void> _loadAccountTypes() async {
    try {
      final data = await _apiClient.get('/acct-types');
      final records = (data as List)
          .map((item) => {
                'id': ((item as Map)['AcctTypeID'] ?? '').toString(),
                'name': (item['AcctType'] ?? '').toString().trim(),
              })
          .where((record) => record['name']!.isNotEmpty)
          .toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _accountTypeRecords = records;
        accountTypes = records.map((r) => r['name']!).toSet().toList();

        if (_selectedAccountType != null &&
            !accountTypes.contains(_selectedAccountType)) {
          _selectedAccountType = null;
        }

        if (_selectedFilterAccountType != null &&
            !accountTypes.contains(_selectedFilterAccountType)) {
          _selectedFilterAccountType = null;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load account types: ${e.message}')),
      );
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final data = await _apiClient.get('/accounts');
      final loadedAccounts = (data as List)
          .map((json) =>
              Account.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();

      if (!mounted) {
        return;
      }

      setState(() {
        accounts = loadedAccounts;
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load accounts: ${e.message}')),
      );
    }
  }

  Future<void> _loadCities() async {
    try {
      final data = await _apiClient.get('/cities');
      final records = (data as List)
          .map((item) => {
                'id': ((item as Map)['CityID'] ?? '').toString(),
                'name': (item['CityName'] ?? '').toString().trim(),
              })
          .where((record) => record['name']!.isNotEmpty)
          .toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _cityRecords = records;
        cities = records.map((r) => r['name']!).toSet().toList();

        if (_selectedCity != null && !cities.contains(_selectedCity)) {
          _selectedCity = null;
        }

        if (_selectedFilterCity != null &&
            !cities.contains(_selectedFilterCity)) {
          _selectedFilterCity = null;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load cities: ${e.message}')),
      );
    }
  }

  @override
  void dispose() {
    _accountNameController.dispose();
    _accountCodeController.dispose();
    _addressController.dispose();
    _phoneNoController.dispose();
    _mobileNoController.dispose();
    _openingBalanceController.dispose();
    _cnicController.dispose();
    _ntnController.dispose();
    _strnController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Account> _getFilteredAccounts() {
    final query = _searchQuery.trim().toLowerCase();

    return accounts.where((account) {
      final matchesSearch = query.isEmpty ||
          account.accountName.toLowerCase().contains(query) ||
          account.accountCode.toLowerCase().contains(query) ||
          account.accountType.toLowerCase().contains(query) ||
          account.mobileNo.toLowerCase().contains(query);

      final matchesAccountType =
          _selectedFilterAccountType == null ||
              _selectedFilterAccountType!.isEmpty ||
              account.accountType == _selectedFilterAccountType;

      final matchesCity =
          _selectedFilterCity == null ||
              _selectedFilterCity!.isEmpty ||
              account.cityName == _selectedFilterCity;

      return matchesSearch && matchesAccountType && matchesCity;
    }).toList();
  }

  void _clearForm() {
    _accountNameController.clear();
    _accountCodeController.clear();
    _addressController.clear();
    _phoneNoController.clear();
    _mobileNoController.clear();
    _openingBalanceController.text = '0';
    _cnicController.clear();
    _ntnController.clear();
    _strnController.clear();
    _selectedAccountType = null;
    _selectedCity = null;
    _selectedStatus = 'Active';
    _editingAccount = null;
  }

  String _getAccountTypePrefix(String? accountType) {
    if (accountType == null) {
      return '00';
    }
    final index = accountTypes.indexOf(accountType);
    if (index == -1) {
      return '00';
    }
    return (index + 1).toString().padLeft(2, '0');
  }

  String _extractSuffix(String code) {
    final value = code.trim();
    if (value.contains('-')) {
      return value.split('-').last;
    }
    return value;
  }

  String _generateNextAccountCodeForType(String accountType) {
    final prefix = _getAccountTypePrefix(accountType);
    final usedSuffixes = accounts
        .where((account) => account.accountType == accountType)
        .map((account) => int.tryParse(_extractSuffix(account.accountCode)))
        .whereType<int>()
        .where((suffix) => suffix >= 1 && suffix <= 9999)
        .toSet();

    for (var i = 1; i <= 9999; i++) {
      if (!usedSuffixes.contains(i)) {
        return '$prefix-${i.toString().padLeft(4, '0')}';
      }
    }

    return '$prefix-0001';
  }

  void _refreshAccountCodeByType({bool isEdit = false}) {
    if (_selectedAccountType == null) {
      _accountCodeController.clear();
      return;
    }

    if (isEdit && _editingAccount != null) {
      final currentSuffix = int.tryParse(_extractSuffix(_editingAccount!.accountCode));
      final safeSuffix = (currentSuffix != null && currentSuffix >= 1 && currentSuffix <= 9999)
          ? currentSuffix.toString().padLeft(4, '0')
          : '0001';
      final prefix = _getAccountTypePrefix(_selectedAccountType);
      _accountCodeController.text = '$prefix-$safeSuffix';
      return;
    }

    _accountCodeController.text = _generateNextAccountCodeForType(_selectedAccountType!);
  }

  void _addAccount() {
    _clearForm();
    _refreshAccountCodeByType();
    _showAccountDialog(isEdit: false);
  }

  void _editAccount(Account account) {
    _accountNameController.text = account.accountName;
    _accountCodeController.text = account.accountCode;
    _addressController.text = account.address;
    _phoneNoController.text = account.phoneNo;
    _mobileNoController.text = account.mobileNo;
    _openingBalanceController.text = account.openingBalance.toString();
    _cnicController.text = account.cnic;
    _ntnController.text = account.ntn;
    _strnController.text = account.strn;
    _selectedAccountType = account.accountType;
    _selectedCity = account.cityName;
    _selectedStatus = account.status;
    _editingAccount = account;
    _refreshAccountCodeByType(isEdit: true);
    _showAccountDialog(isEdit: true);
  }

  void _showAccountDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          width: Responsive.dialogWidth(context, 1000),
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
          ),
          child: Column(
            children: [
              // Header
              Container(
                decoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(8),
                    topRight: Radius.circular(8),
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEdit ? 'Edit Account' : 'Add Account',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                      Responsive.value(context, mobile: 16.0, desktop: 24.0)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Account Name, Account Type, City, Status
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Account Name',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _accountNameController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter account name',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Account Type',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: accountTypes.contains(_selectedAccountType)
                                      ? _selectedAccountType
                                      : null,
                                  hint: const Text('Select Account Type'),
                                  items: accountTypes.map((type) {
                                    return DropdownMenuItem(
                                      value: type,
                                      child: Text(type),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedAccountType = value;
                                      _refreshAccountCodeByType(isEdit: isEdit);
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'City',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: cities.contains(_selectedCity)
                                      ? _selectedCity
                                      : null,
                                  hint: const Text('Select City'),
                                  items: cities.map((city) {
                                    return DropdownMenuItem(
                                      value: city,
                                      child: Text(city),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedCity = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Status',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  isExpanded: true,
                                  initialValue: _selectedStatus,
                                  hint: const Text('Select Status'),
                                  items: statuses.map((status) {
                                    return DropdownMenuItem(
                                      value: status,
                                      child: Text(status),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedStatus = value;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Row 2: Account Code and Address
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Account Code',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _accountCodeController,
                                  decoration: InputDecoration(
                                    hintText: 'Auto code (e.g. 01-0001)',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  readOnly: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Address',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _addressController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter address',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  maxLines: 2,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Row 3: Phone No, Mobile No, Opening Balance
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Phone No',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _phoneNoController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter phone number',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Mobile No',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _mobileNoController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter mobile number',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Opening Balance',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _openingBalanceController,
                                  decoration: InputDecoration(
                                    hintText: '0',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Row 4: CNIC, NTN, STRN
                      _FormRow(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'CNIC',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _cnicController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter CNIC',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'NTN',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _ntnController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter NTN',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'STRN',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _strnController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter STRN',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Footer
              Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: Colors.grey.shade300)),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: () async {
                        // Validate required fields
                        if (_accountNameController.text.trim().isEmpty ||
                          _accountCodeController.text.trim().isEmpty ||
                            _selectedAccountType == null ||
                            _selectedCity == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill all required fields'),
                            ),
                          );
                          return;
                        }

                        final accountCode = _accountCodeController.text.trim();
                        if (!RegExp(r'^\d{2}-\d{4}$').hasMatch(accountCode)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Account code must be in format 01-0001'),
                            ),
                          );
                          return;
                        }

                        try {
                          final body = {
                            'AcctTypeID': _accountTypeIdByName(_selectedAccountType),
                            'AcctName': _accountNameController.text.trim(),
                            'Address': _addressController.text.trim(),
                            'CityID': _cityIdByName(_selectedCity),
                            'PhoneNo': _phoneNoController.text.trim(),
                            'MobileNo1': _mobileNoController.text.trim(),
                            'OBalance':
                                double.tryParse(_openingBalanceController.text) ?? 0,
                            'AcctCode': accountCode,
                            'CNIC': _cnicController.text.trim(),
                            'NTN': _ntnController.text.trim(),
                            'STRN': _strnController.text.trim(),
                            'StatusID': _statusIdByName(_selectedStatus),
                          };

                          if (isEdit && _editingAccount != null) {
                            await _apiClient.put(
                              '/accounts/${_editingAccount!.id}',
                              body: body,
                            );
                            await _loadAccounts();
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Account updated successfully'),
                              ),
                            );
                          } else {
                            await _apiClient.post('/accounts', body: body);
                            await _loadAccounts();
                            if (!context.mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Account added successfully'),
                              ),
                            );
                          }
                          if (!context.mounted) {
                            return;
                          }
                          Navigator.pop(context);
                        } on ApiException catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: ${e.message}'),
                            ),
                          );
                        }
                      },
                      child: Text(isEdit ? 'Update' : 'Add'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteAccount(Account account) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: Text(
          'Are you sure you want to delete "${account.accountName}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _apiClient.delete('/accounts/${account.id}');
                await _loadAccounts();
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to delete account: ${e.message}')),
                );
                return;
              }
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Account deleted successfully')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredAccounts = _getFilteredAccounts();

    return Scaffold(
      appBar: AppBar(title: const Text('Account Management')),
      body: Padding(
        padding: Responsive.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                const Text(
                  'Accounts',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addAccount,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Account'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by account name, type, or phone...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 600;
                final fieldWidth = narrow
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 12 * 3 - 150) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: fieldWidth < 160 ? 160 : fieldWidth,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: accountTypes.contains(_selectedFilterAccountType)
                            ? _selectedFilterAccountType
                            : null,
                        hint: const Text('Filter by Account Type'),
                        items: accountTypes.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedFilterAccountType = value;
                          });
                        },
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: fieldWidth < 160 ? 160 : fieldWidth,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: cities.contains(_selectedFilterCity)
                            ? _selectedFilterCity
                            : null,
                        hint: const Text('Filter by City'),
                        items: cities.map((city) {
                          return DropdownMenuItem(
                            value: city,
                            child: Text(city),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedFilterCity = value;
                          });
                        },
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedFilterAccountType = null;
                          _selectedFilterCity = null;
                        });
                      },
                      icon: const Icon(Icons.filter_alt_off),
                      label: const Text('Clear Filters'),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Total: ${filteredAccounts.length}${_searchQuery.isNotEmpty ? ' (${accounts.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredAccounts.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.account_circle,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No accounts found matching "$_searchQuery"'
                                : 'No accounts yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addAccount,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Account'),
                            ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      child: HorizontalScrollTable(
                      minWidth: 1000,
                      child: DataTable(
                        columnSpacing: 16,
                        headingRowColor: WidgetStateProperty.all(
                          Colors.teal.shade100,
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'Account Name',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Account Code',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Type',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'City',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Mobile',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Opening Balance',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'CNIC',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Status',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Actions',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: filteredAccounts.map((account) {
                          return DataRow(
                            color: WidgetStateProperty.all(
                              account.status == 'Active'
                                  ? Colors.teal.shade50
                                  : Colors.red.shade50,
                            ),
                            cells: [
                              DataCell(Text(account.accountName)),
                              DataCell(Text(account.accountCode)),
                              DataCell(Text(account.accountType)),
                              DataCell(Text(account.cityName)),
                              DataCell(Text(account.mobileNo)),
                              DataCell(
                                Text(
                                  'PKR ${account.openingBalance.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                                ),
                              ),
                              DataCell(Text(account.cnic)),
                              DataCell(
                                Chip(
                                  label: Text(
                                    account.status,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  backgroundColor: account.status == 'Active'
                                      ? Colors.green
                                      : Colors.red,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          size: 18, color: Colors.blue),
                                      onPressed: () => _editAccount(account),
                                      tooltip: 'Edit',
                                      splashRadius: 20,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          size: 18, color: Colors.red),
                                      onPressed: () => _deleteAccount(account),
                                      tooltip: 'Delete',
                                      splashRadius: 20,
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
            ),
          ],
        ),
      ),
    );
  }
}