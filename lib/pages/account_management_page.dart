import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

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

  Map<String, dynamic> toJson() => {
    'id': id,
    'accountCode': accountCode,
    'accountName': accountName,
    'accountType': accountType,
    'address': address,
    'cityName': cityName,
    'phoneNo': phoneNo,
    'mobileNo': mobileNo,
    'openingBalance': openingBalance,
    'status': status,
    'cnic': cnic,
    'ntn': ntn,
    'strn': strn,
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: (json['id'] ?? '').toString(),
    accountCode: (json['accountCode'] ?? '').toString(),
    accountName: (json['accountName'] ?? '').toString(),
    accountType: (json['accountType'] ?? '').toString(),
    address: (json['address'] ?? '').toString(),
    cityName: (json['cityName'] ?? '').toString(),
    phoneNo: (json['phoneNo'] ?? '').toString(),
    mobileNo: (json['mobileNo'] ?? '').toString(),
    openingBalance: (json['openingBalance'] is num)
        ? (json['openingBalance'] as num).toDouble()
        : double.tryParse((json['openingBalance'] ?? '0').toString()) ?? 0,
    status: (json['status'] ?? 'Active').toString(),
    cnic: (json['cnic'] ?? '').toString(),
    ntn: (json['ntn'] ?? '').toString(),
    strn: (json['strn'] ?? '').toString(),
  );
}

class AccountManagementPage extends StatefulWidget {
  const AccountManagementPage({Key? key}) : super(key: key);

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
  final List<String> statuses = ['Active', 'In-Active'];
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService = BusinessContextService();
  static const String _accountsStorageKey = 'accounts';
  static const String _accountTypesStorageKey = 'account_types';
  static const String _citiesStorageKey = 'cities';

  @override
  void initState() {
    super.initState();
    _loadAccountTypes();
    _loadCities();
    _loadAccounts();
  }

  Future<void> _loadAccountTypes() async {
    final scopedKey = await _businessContextService.scopedKey(_accountTypesStorageKey);
    final loadedAccountTypes = await _persistenceService.loadList<Map<String, dynamic>>(
      scopedKey,
      (json) => json,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      accountTypes = loadedAccountTypes
          .map((item) => (item['name'] as String?)?.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();

      if (_selectedAccountType != null &&
          !accountTypes.contains(_selectedAccountType)) {
        _selectedAccountType = null;
      }

      if (_selectedFilterAccountType != null &&
          !accountTypes.contains(_selectedFilterAccountType)) {
        _selectedFilterAccountType = null;
      }
    });
  }

  Future<void> _loadAccounts() async {
    final scopedKey = await _businessContextService.scopedKey(_accountsStorageKey);
    final loadedAccounts = await _persistenceService.loadList<Account>(
      scopedKey,
      (json) => Account.fromJson(json),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      accounts = loadedAccounts;
    });
  }

  Future<void> _loadCities() async {
    final scopedKey = await _businessContextService.scopedKey(_citiesStorageKey);
    final loadedCities = await _persistenceService.loadList<Map<String, dynamic>>(
      scopedKey,
      (json) => json,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      cities = loadedCities
          .map((item) => (item['name'] as String?)?.trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();

      if (_selectedCity != null && !cities.contains(_selectedCity)) {
        _selectedCity = null;
      }

      if (_selectedFilterCity != null && !cities.contains(_selectedFilterCity)) {
        _selectedFilterCity = null;
      }
    });
  }

  Future<void> _saveAccounts() async {
    final scopedKey = await _businessContextService.scopedKey(_accountsStorageKey);
    await _persistenceService.saveList<Account>(
      scopedKey,
      accounts,
      (account) => account.toJson(),
    );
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
        child: Container(
          width: 1000,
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
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Account Name, Account Type, City, Status
                      Row(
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
                      Row(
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
                      Row(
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
                      Row(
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
                          if (isEdit && _editingAccount != null) {
                            final index = accounts.indexWhere(
                              (account) => account.id == _editingAccount!.id,
                            );
                            if (index != -1) {
                              setState(() {
                                accounts[index] = _editingAccount!.copyWith(
                                  accountCode: accountCode,
                                  accountName: _accountNameController.text.trim(),
                                  accountType: _selectedAccountType!,
                                  address: _addressController.text.trim(),
                                  cityName: _selectedCity!,
                                  phoneNo: _phoneNoController.text.trim(),
                                  mobileNo: _mobileNoController.text.trim(),
                                  openingBalance: double.tryParse(_openingBalanceController.text) ?? 0,
                                  status: _selectedStatus!,
                                  cnic: _cnicController.text.trim(),
                                  ntn: _ntnController.text.trim(),
                                  strn: _strnController.text.trim(),
                                );
                              });
                              await _saveAccounts();
                              if (!context.mounted) {
                                return;
                              }
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Account updated successfully'),
                              ),
                            );
                          } else {
                            final newAccount = Account(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              accountCode: accountCode,
                              accountName: _accountNameController.text.trim(),
                              accountType: _selectedAccountType!,
                              address: _addressController.text.trim(),
                              cityName: _selectedCity!,
                              phoneNo: _phoneNoController.text.trim(),
                              mobileNo: _mobileNoController.text.trim(),
                              openingBalance: double.tryParse(_openingBalanceController.text) ?? 0,
                              status: _selectedStatus!,
                              cnic: _cnicController.text.trim(),
                              ntn: _ntnController.text.trim(),
                              strn: _strnController.text.trim(),
                            );
                            setState(() {
                              accounts.add(newAccount);
                            });
                            await _saveAccounts();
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
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: ${e.toString()}'),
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
              setState(() {
                accounts.removeWhere((a) => a.id == account.id);
              });
              await _saveAccounts();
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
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
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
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
                const SizedBox(width: 12),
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
                      scrollDirection: Axis.horizontal,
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
          ],
        ),
      ),
    );
  }
}
