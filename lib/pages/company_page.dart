import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

class Company {
  final String id;
  final String name;

  Company({
    required this.id,
    required this.name,
  });

  Company copyWith({
    String? id,
    String? name,
  }) {
    return Company(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
      };

  factory Company.fromJson(Map<String, dynamic> json) => Company(
        id: json['id'] as String,
        name: json['name'] as String,
      );
}

class CompanyPage extends StatefulWidget {
  const CompanyPage({Key? key}) : super(key: key);

  @override
  State<CompanyPage> createState() => _CompanyPageState();
}

class _CompanyPageState extends State<CompanyPage> {
  List<Company> companies = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _importController = TextEditingController();
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  Company? _editingCompany;
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  static const String _companiesStorageKey = 'companies';

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  Future<void> _loadCompanies() async {
    final scopedKey =
        await _businessContextService.scopedKey(_companiesStorageKey);
    final loadedCompanies = await _persistenceService.loadList<Company>(
      scopedKey,
      (json) => Company.fromJson(json),
    );

    final isLegacySeedData = loadedCompanies.length == 3 &&
        loadedCompanies
            .any((c) => c.id == '1' && c.name == 'Tech Solutions Inc.') &&
        loadedCompanies
            .any((c) => c.id == '2' && c.name == 'Global Enterprises Ltd.') &&
        loadedCompanies.any((c) => c.id == '3' && c.name == 'Innovation Group');

    if (isLegacySeedData) {
      await _persistenceService.clearKey(scopedKey);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      companies = isLegacySeedData ? [] : loadedCompanies;
    });
  }

  Future<void> _saveCompanies() async {
    final scopedKey =
        await _businessContextService.scopedKey(_companiesStorageKey);
    await _persistenceService.saveList<Company>(
      scopedKey,
      companies,
      (company) => company.toJson(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _importController.dispose();
    _searchController.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  List<Company> _getFilteredCompanies() {
    if (_searchQuery.isEmpty) {
      return companies;
    }
    return companies.where((company) {
      return company.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _addCompany() {
    _nameController.clear();
    _editingCompany = null;
    _showCompanyDialog(isEdit: false);
  }

  Future<void> _importCompanies() async {
    _importController.clear();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Companies'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Paste one company name per line.'),
              const SizedBox(height: 12),
              TextField(
                controller: _importController,
                maxLines: 10,
                decoration: const InputDecoration(
                  hintText:
                      'Example:\nCtego\nABC Traders\nGlobal Enterprises Ltd.',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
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
              final lines = _importController.text
                  .split(RegExp(r'\r?\n'))
                  .map((line) => line.trim())
                  .where((line) => line.isNotEmpty)
                  .toList();

              if (lines.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Please enter company data to import')),
                );
                return;
              }

              var importedCount = 0;
              final existingNames = companies
                  .map((company) => company.name.trim().toLowerCase())
                  .toSet();

              for (final line in lines) {
                final name = line.contains('|')
                    ? line.split('|').first.trim()
                    : line.trim();

                if (name.isEmpty) {
                  continue;
                }

                final normalizedName = name.toLowerCase();
                if (existingNames.contains(normalizedName)) {
                  continue;
                }

                companies.add(
                  Company(
                    id: DateTime.now().microsecondsSinceEpoch.toString() +
                        importedCount.toString(),
                    name: name,
                  ),
                );
                existingNames.add(normalizedName);
                importedCount++;
              }

              if (importedCount == 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('No new companies were imported')),
                );
                return;
              }

              setState(() {});
              await _saveCompanies();
              if (!mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content:
                        Text('$importedCount companies imported successfully')),
              );
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _editCompany(Company company) {
    _nameController.text = company.name;
    _editingCompany = company;
    _showCompanyDialog(isEdit: true);
  }

  void _showCompanyDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Company' : 'Add Company'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Company Name',
                  hintText: 'Enter company name',
                  border: OutlineInputBorder(),
                ),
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
                  const SnackBar(content: Text('Please enter a company name')),
                );
                return;
              }

              if (isEdit && _editingCompany != null) {
                final index = companies.indexWhere(
                  (company) => company.id == _editingCompany!.id,
                );
                if (index != -1) {
                  setState(() {
                    companies[index] = _editingCompany!.copyWith(
                      name: _nameController.text.trim(),
                    );
                  });
                  await _saveCompanies();
                  if (!context.mounted) {
                    return;
                  }
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Company updated successfully')),
                );
              } else {
                final newCompany = Company(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: _nameController.text.trim(),
                );
                setState(() {
                  companies.add(newCompany);
                });
                await _saveCompanies();
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Company added successfully')),
                );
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

  void _deleteCompany(Company company) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Company'),
        content: Text(
          'Are you sure you want to delete "${company.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                companies.removeWhere((c) => c.id == company.id);
              });
              await _saveCompanies();
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Company deleted successfully')),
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
    final filteredCompanies = _getFilteredCompanies();

    return Scaffold(
      appBar: AppBar(title: const Text('Company Management')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Companies',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _importCompanies,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: const Text('Import Company'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _addCompany,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Company'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by company name...',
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
              'Total: ${filteredCompanies.length}${_searchQuery.isNotEmpty ? ' (${companies.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredCompanies.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.business,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No companies found matching "$_searchQuery"'
                                : 'No companies yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addCompany,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Company'),
                            ),
                        ],
                      ),
                    )
                  : Scrollbar(
                      controller: _verticalScrollController,
                      thumbVisibility: true,
                      child: SingleChildScrollView(
                        controller: _verticalScrollController,
                        child: Scrollbar(
                          controller: _horizontalScrollController,
                          thumbVisibility: true,
                          notificationPredicate: (notification) =>
                              notification.metrics.axis == Axis.horizontal,
                          child: SingleChildScrollView(
                            controller: _horizontalScrollController,
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columnSpacing: 16,
                              headingRowColor: WidgetStateProperty.all(
                                Colors.green.shade100,
                              ),
                              columns: const [
                                DataColumn(
                                  label: Text(
                                    'Company Name',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Actions',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                              rows: filteredCompanies.map((company) {
                                return DataRow(
                                  color: WidgetStateProperty.all(
                                    Colors.green.shade50,
                                  ),
                                  cells: [
                                    DataCell(Text(company.name)),
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.edit,
                                                size: 18, color: Colors.blue),
                                            onPressed: () =>
                                                _editCompany(company),
                                            tooltip: 'Edit',
                                            splashRadius: 20,
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete,
                                                size: 18, color: Colors.red),
                                            onPressed: () =>
                                                _deleteCompany(company),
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
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
