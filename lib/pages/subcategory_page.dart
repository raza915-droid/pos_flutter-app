import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class Subcategory {
  final String id;
  final String name;
  final String description;

  Subcategory({
    required this.id,
    required this.name,
    required this.description,
  });

  Subcategory copyWith({
    String? id,
    String? name,
    String? description,
  }) {
    return Subcategory(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
    );
  }

  factory Subcategory.fromApi(Map<String, dynamic> json) => Subcategory(
        id: json['SubcategoryID'].toString(),
        name: (json['SubcategoryName'] ?? '') as String,
        description: (json['Description'] ?? '') as String,
      );
}

class SubcategoryPage extends StatefulWidget {
  const SubcategoryPage({super.key});

  @override
  State<SubcategoryPage> createState() => _SubcategoryPageState();
}

class _SubcategoryPageState extends State<SubcategoryPage> {
  List<Subcategory> subcategories = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _importController = TextEditingController();
  Subcategory? _editingSubcategory;
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _loadSubcategories();
  }

  Future<void> _loadSubcategories() async {
    try {
      final data = await _apiClient.get('/subcategories');
      final loadedSubcategories = (data as List)
          .map((json) =>
              Subcategory.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) return;
      setState(() {
        subcategories = loadedSubcategories;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load subcategories: ${e.message}')),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _importController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Subcategory> _getFilteredSubcategories() {
    if (_searchQuery.isEmpty) {
      return subcategories;
    }
    return subcategories.where((subcategory) {
      return subcategory.name
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          subcategory.description
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _addSubcategory() {
    _nameController.clear();
    _descriptionController.clear();
    _editingSubcategory = null;
    _showSubcategoryDialog(isEdit: false);
  }

  Future<void> _importSubcategories() async {
    _importController.clear();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Subcategories'),
        content: SizedBox(
          width: Responsive.dialogWidth(context, 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste one subcategory per line. You can also use name|description.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _importController,
                maxLines: 10,
                decoration: const InputDecoration(
                  hintText:
                      'Example:\nBottled Water|All water brands\nEnergy Drinks\nFrozen Food|Items in freezer',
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
                      content: Text('Please enter subcategory data to import')),
                );
                return;
              }

              var importedCount = 0;
              final existingNames = subcategories
                  .map((subcategory) => subcategory.name.trim().toLowerCase())
                  .toSet();
              final toImport = <Map<String, String>>[];

              for (final line in lines) {
                final parts = line.split('|');
                final name = parts.first.trim();
                final description =
                    parts.length > 1 ? parts.sublist(1).join('|').trim() : '';

                if (name.isEmpty) {
                  continue;
                }

                final normalizedName = name.toLowerCase();
                if (existingNames.contains(normalizedName)) {
                  continue;
                }

                toImport.add({'name': name, 'description': description});
                existingNames.add(normalizedName);
              }

              if (toImport.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('No new subcategories were imported')),
                );
                return;
              }

              for (final entry in toImport) {
                try {
                  await _apiClient.post('/subcategories', body: {
                    'SubcategoryName': entry['name'],
                    'Description': entry['description'],
                  });
                  importedCount++;
                } on ApiException catch (_) {
                  // Skip subcategories that failed to import; continue with the rest.
                }
              }

              await _loadSubcategories();
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      '$importedCount subcategories imported successfully'),
                ),
              );
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _editSubcategory(Subcategory subcategory) {
    _nameController.text = subcategory.name;
    _descriptionController.text = subcategory.description;
    _editingSubcategory = subcategory;
    _showSubcategoryDialog(isEdit: true);
  }

  void _showSubcategoryDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Subcategory' : 'Add Subcategory'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Subcategory Name',
                  hintText: 'Enter subcategory name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter subcategory description',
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
                  const SnackBar(
                      content: Text('Please enter a subcategory name')),
                );
                return;
              }

              final name = _nameController.text.trim();
              final description = _descriptionController.text.trim();

              try {
                if (isEdit && _editingSubcategory != null) {
                  await _apiClient.put(
                    '/subcategories/${_editingSubcategory!.id}',
                    body: {
                      'SubcategoryName': name,
                      'Description': description
                    },
                  );
                  await _loadSubcategories();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Subcategory updated successfully')),
                  );
                } else {
                  await _apiClient.post('/subcategories', body: {
                    'SubcategoryName': name,
                    'Description': description
                  });
                  await _loadSubcategories();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Subcategory added successfully')),
                  );
                }
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text('Failed to save subcategory: ${e.message}')),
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

  void _deleteSubcategory(Subcategory subcategory) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subcategory'),
        content: Text(
          'Are you sure you want to delete "${subcategory.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _apiClient.delete('/subcategories/${subcategory.id}');
                await _loadSubcategories();
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text('Failed to delete subcategory: ${e.message}')),
                );
                return;
              }
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Subcategory deleted successfully')),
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
    final filteredSubcategories = _getFilteredSubcategories();

    return Scaffold(
      appBar: AppBar(title: const Text('Subcategory Management')),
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
                  'Sub Categories',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _importSubcategories,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: const Text('Import Subcategory'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _addSubcategory,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Subcategory'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by subcategory name or description...',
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
              'Total: ${filteredSubcategories.length}${_searchQuery.isNotEmpty ? ' (${subcategories.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredSubcategories.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.subdirectory_arrow_right,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No subcategories found matching "$_searchQuery"'
                                : 'No subcategories yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addSubcategory,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Subcategory'),
                            ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 16,
                        headingRowColor: WidgetStateProperty.all(
                          Colors.red.shade100,
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'Subcategory Name',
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
                        rows: filteredSubcategories.map((subcategory) {
                          return DataRow(
                            color: WidgetStateProperty.all(
                              Colors.red.shade50,
                            ),
                            cells: [
                              DataCell(Text(subcategory.name)),
                              DataCell(
                                SizedBox(
                                  width: 300,
                                  child: Text(
                                    subcategory.description,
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
                                      onPressed: () =>
                                          _editSubcategory(subcategory),
                                      tooltip: 'Edit',
                                      splashRadius: 20,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          size: 18, color: Colors.red),
                                      onPressed: () =>
                                          _deleteSubcategory(subcategory),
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
