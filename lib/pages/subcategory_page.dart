import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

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

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
      };

  factory Subcategory.fromJson(Map<String, dynamic> json) => Subcategory(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
      );
}

class SubcategoryPage extends StatefulWidget {
  const SubcategoryPage({Key? key}) : super(key: key);

  @override
  State<SubcategoryPage> createState() => _SubcategoryPageState();
}

class _SubcategoryPageState extends State<SubcategoryPage> {
  late List<Subcategory> subcategories;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _importController = TextEditingController();
  Subcategory? _editingSubcategory;
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  static const String _subcategoriesStorageKey = 'subcategories';

  @override
  void initState() {
    super.initState();
    _loadSubcategories();
  }

  Future<void> _loadSubcategories() async {
    final scopedKey =
        await _businessContextService.scopedKey(_subcategoriesStorageKey);
    final loadedSubcategories = await _persistenceService.loadList<Subcategory>(
      scopedKey,
      (json) => Subcategory.fromJson(json),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      subcategories = loadedSubcategories;
    });
  }

  Future<void> _saveSubcategories() async {
    final scopedKey =
        await _businessContextService.scopedKey(_subcategoriesStorageKey);
    await _persistenceService.saveList<Subcategory>(
      scopedKey,
      subcategories,
      (subcategory) => subcategory.toJson(),
    );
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
          width: 520,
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

                subcategories.add(
                  Subcategory(
                    id: DateTime.now().microsecondsSinceEpoch.toString() +
                        importedCount.toString(),
                    name: name,
                    description: description,
                  ),
                );
                existingNames.add(normalizedName);
                importedCount++;
              }

              if (importedCount == 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('No new subcategories were imported')),
                );
                return;
              }

              setState(() {});
              await _saveSubcategories();
              if (!mounted) {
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
            onPressed: () {
              if (_nameController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Please enter a subcategory name')),
                );
                return;
              }

              if (isEdit && _editingSubcategory != null) {
                final index = subcategories.indexWhere(
                  (sub) => sub.id == _editingSubcategory!.id,
                );
                if (index != -1) {
                  setState(() {
                    subcategories[index] = _editingSubcategory!.copyWith(
                      name: _nameController.text.trim(),
                      description: _descriptionController.text.trim(),
                    );
                  });
                  _saveSubcategories();
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Subcategory updated successfully')),
                );
              } else {
                final newSubcategory = Subcategory(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: _nameController.text.trim(),
                  description: _descriptionController.text.trim(),
                );
                setState(() {
                  subcategories.add(newSubcategory);
                });
                _saveSubcategories();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Subcategory added successfully')),
                );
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
            onPressed: () {
              setState(() {
                subcategories.removeWhere((sub) => sub.id == subcategory.id);
              });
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          ],
        ),
      ),
    );
  }
}
