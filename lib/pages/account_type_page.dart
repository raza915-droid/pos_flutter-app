import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class AccountType {
  final String id;
  final String name;
  final String description;

  AccountType({
    required this.id,
    required this.name,
    required this.description,
  });

  AccountType copyWith({
    String? id,
    String? name,
    String? description,
  }) {
    return AccountType(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
    );
  }

  factory AccountType.fromApi(Map<String, dynamic> json) => AccountType(
    id: (json['AcctTypeID'] ?? '').toString(),
    name: (json['AcctType'] ?? '').toString(),
    description: (json['Category'] ?? '').toString(),
  );
}

class AccountTypePage extends StatefulWidget {
  const AccountTypePage({super.key});

  @override
  State<AccountTypePage> createState() => _AccountTypePageState();
}

class _AccountTypePageState extends State<AccountTypePage> {
  List<AccountType> accountTypes = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  AccountType? _editingAccountType;
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _loadAccountTypes();
  }

  Future<void> _loadAccountTypes() async {
    try {
      final data = await _apiClient.get('/acct-types');
      final loadedAccountTypes = (data as List)
          .map((json) =>
              AccountType.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) {
        return;
      }
      setState(() {
        accountTypes = loadedAccountTypes;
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

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<AccountType> _getFilteredAccountTypes() {
    if (_searchQuery.isEmpty) {
      return accountTypes;
    }
    return accountTypes.where((accountType) {
      return accountType.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             accountType.description.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  String _getTypeCode(AccountType accountType) {
    final index = accountTypes.indexWhere((at) => at.id == accountType.id);
    if (index == -1) {
      return '00';
    }
    return (index + 1).toString().padLeft(2, '0');
  }

  void _addAccountType() {
    _nameController.clear();
    _descriptionController.clear();
    _editingAccountType = null;
    _showAccountTypeDialog(isEdit: false);
  }

  void _editAccountType(AccountType accountType) {
    _nameController.text = accountType.name;
    _descriptionController.text = accountType.description;
    _editingAccountType = accountType;
    _showAccountTypeDialog(isEdit: true);
  }

  void _showAccountTypeDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Account Type' : 'Add Account Type'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Account Type Name',
                  hintText: 'Enter account type name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter account type description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_nameController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter an account type name')),
                );
                return;
              }

              final name = _nameController.text.trim();
              final description = _descriptionController.text.trim();

              try {
                if (isEdit && _editingAccountType != null) {
                  await _apiClient.put(
                    '/acct-types/${_editingAccountType!.id}',
                    body: {'AcctType': name, 'Category': description},
                  );
                  await _loadAccountTypes();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account type updated successfully')),
                  );
                } else {
                  await _apiClient.post('/acct-types',
                      body: {'AcctType': name, 'Category': description});
                  await _loadAccountTypes();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account type added successfully')),
                  );
                }
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to save account type: ${e.message}')),
                );
                return;
              }

              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
            },
            child: Text(isEdit ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _deleteAccountType(AccountType accountType) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account Type'),
        content: Text(
          'Are you sure you want to delete "${accountType.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _apiClient.delete('/acct-types/${accountType.id}');
                await _loadAccountTypes();
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to delete account type: ${e.message}')),
                );
                return;
              }
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Account type deleted successfully')),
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
    final filteredAccountTypes = _getFilteredAccountTypes();

    return Scaffold(
      appBar: AppBar(title: const Text('Account Type Management')),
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
                  'Account Types',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addAccountType,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Account Type'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by account type name or description...',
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
            Text(
              'Total: ${filteredAccountTypes.length}${_searchQuery.isNotEmpty ? ' (${accountTypes.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredAccountTypes.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.account_balance_wallet,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No account types found matching "$_searchQuery"'
                                : 'No account types yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addAccountType,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Account Type'),
                            ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      child: HorizontalScrollTable(
                      minWidth: 700,
                      child: DataTable(
                        columnSpacing: 16,
                        headingRowColor: WidgetStateProperty.all(
                          Colors.indigo.shade100,
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'Type Code',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Account Type Name',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Description',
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
                        rows: filteredAccountTypes.map((accountType) {
                          return DataRow(
                            color: WidgetStateProperty.all(
                              Colors.indigo.shade50,
                            ),
                            cells: [
                              DataCell(Text(_getTypeCode(accountType))),
                              DataCell(Text(accountType.name)),
                              DataCell(
                                SizedBox(
                                  width: 300,
                                  child: Text(
                                    accountType.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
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
                                      onPressed: () => _editAccountType(accountType),
                                      tooltip: 'Edit',
                                      splashRadius: 20,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          size: 18, color: Colors.red),
                                      onPressed: () => _deleteAccountType(accountType),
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
