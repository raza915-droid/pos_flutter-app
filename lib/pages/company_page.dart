import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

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

  factory Company.fromApi(Map<String, dynamic> json) => Company(
        id: json['CompanyID'].toString(),
        name: (json['CompanyName'] ?? '') as String,
      );
}

class CompanyPage extends StatefulWidget {
  const CompanyPage({super.key});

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
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  Future<void> _loadCompanies() async {
    try {
      final data = await _apiClient.get('/companies');
      final loadedCompanies = (data as List)
          .map((json) =>
              Company.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) return;
      setState(() {
        companies = loadedCompanies;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load companies: ${e.message}')),
      );
    }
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
          width: Responsive.dialogWidth(context, 520),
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

              final existingNames = companies
                  .map((company) => company.name.trim().toLowerCase())
                  .toSet();
              final namesToImport = <String>[];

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

                namesToImport.add(name);
                existingNames.add(normalizedName);
              }

              if (namesToImport.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('No new companies were imported')),
                );
                return;
              }

              var importedCount = 0;
              for (final name in namesToImport) {
                try {
                  await _apiClient
                      .post('/companies', body: {'CompanyName': name});
                  importedCount++;
                } on ApiException catch (_) {
                  // Skip names that failed to import; continue with the rest.
                }
              }

              await _loadCompanies();
              if (!context.mounted) {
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
              final name = _nameController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a company name')),
                );
                return;
              }

              try {
                if (isEdit && _editingCompany != null) {
                  await _apiClient.put(
                    '/companies/${_editingCompany!.id}',
                    body: {'CompanyName': name},
                  );
                  await _loadCompanies();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Company updated successfully')),
                  );
                } else {
                  await _apiClient
                      .post('/companies', body: {'CompanyName': name});
                  await _loadCompanies();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Company added successfully')),
                  );
                }
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to save company: ${e.message}')),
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
              try {
                await _apiClient.delete('/companies/${company.id}');
                await _loadCompanies();
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text('Failed to delete company: ${e.message}')),
                );
                return;
              }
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
        padding: Responsive.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 10,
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
