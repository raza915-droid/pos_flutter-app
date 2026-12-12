import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class Category {
  final String id;
  final String name;
  final String description;

  Category({
    required this.id,
    required this.name,
    required this.description,
  });

  Category copyWith({
    String? id,
    String? name,
    String? description,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
    );
  }

  factory Category.fromApi(Map<String, dynamic> json) => Category(
        id: json['CategoryID'].toString(),
        name: (json['CategoryName'] ?? '') as String,
        description: (json['Description'] ?? '') as String,
      );
}

class CategoryPage extends StatefulWidget {
  const CategoryPage({super.key});

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  List<Category> categories = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _importController = TextEditingController();
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  Category? _editingCategory;
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final data = await _apiClient.get('/categories');
      final loadedCategories = (data as List)
          .map((json) =>
              Category.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) return;
      setState(() {
        categories = loadedCategories;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load categories: ${e.message}')),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    _importController.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  List<Category> _getFilteredCategories() {
    if (_searchQuery.isEmpty) {
      return categories;
    }
    return categories.where((category) {
      return category.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          category.description
              .toLowerCase()
              .contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _addCategory() {
    _nameController.clear();
    _descriptionController.clear();
    _editingCategory = null;
    _showCategoryDialog(isEdit: false);
  }

  Future<void> _importCategories() async {
    _importController.clear();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Categories'),
        content: SizedBox(
          width: Responsive.dialogWidth(context, 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste one category per line. You can also use name|description.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _importController,
                maxLines: 10,
                decoration: const InputDecoration(
                  hintText:
                      'Example:\nBeverages|Cold drinks and juices\nSnacks\nGroceries|Daily use items',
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
                      content: Text('Please enter category data to import')),
                );
                return;
              }

              var importedCount = 0;
              final existingNames = categories
                  .map((category) => category.name.trim().toLowerCase())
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
                      content: Text('No new categories were imported')),
                );
                return;
              }

              for (final entry in toImport) {
                try {
                  await _apiClient.post('/categories', body: {
                    'CategoryName': entry['name'],
                    'Description': entry['description'],
                  });
                  importedCount++;
                } on ApiException catch (_) {
                  // Skip categories that failed to import; continue with the rest.
                }
              }

              await _loadCategories();
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        '$importedCount categories imported successfully')),
              );
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _editCategory(Category category) {
    _nameController.text = category.name;
    _descriptionController.text = category.description;
    _editingCategory = category;
    _showCategoryDialog(isEdit: true);
  }

  void _showCategoryDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Category' : 'Add Category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Category Name',
                  hintText: 'Enter category name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter category description',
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
                  const SnackBar(content: Text('Please enter a category name')),
                );
                return;
              }

              final name = _nameController.text.trim();
              final description = _descriptionController.text.trim();

              try {
                if (isEdit && _editingCategory != null) {
                  await _apiClient.put(
                    '/categories/${_editingCategory!.id}',
                    body: {'CategoryName': name, 'Description': description},
                  );
                  await _loadCategories();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Category updated successfully')),
                  );
                } else {
                  await _apiClient.post('/categories', body: {
                    'CategoryName': name,
                    'Description': description
                  });
                  await _loadCategories();
                  if (!context.mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Category added successfully')),
                  );
                }
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to save category: ${e.message}')),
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

  void _deleteCategory(Category category) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text(
          'Are you sure you want to delete "${category.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _apiClient.delete('/categories/${category.id}');
                await _loadCategories();
              } on ApiException catch (e) {
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text('Failed to delete category: ${e.message}')),
                );
                return;
              }
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Category deleted successfully')),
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
    final filteredCategories = _getFilteredCategories();

    return Scaffold(
      appBar: AppBar(title: const Text('Category Management')),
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
                  'Categories',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _importCategories,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: const Text('Import Category'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _addCategory,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Category'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by category name or description...',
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
              'Total: ${filteredCategories.length}${_searchQuery.isNotEmpty ? ' (${categories.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredCategories.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.folder_open,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No categories found matching "$_searchQuery"'
                                : 'No categories yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addCategory,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Category'),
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
                                Colors.blue.shade100,
                              ),
                              columns: const [
                                DataColumn(
                                  label: Text(
                                    'Category Name',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Description',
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
                              rows: filteredCategories.map((category) {
                                return DataRow(
                                  color: WidgetStateProperty.all(
                                    Colors.orange.shade50,
                                  ),
                                  cells: [
                                    DataCell(Text(category.name)),
                                    DataCell(
                                      SizedBox(
                                        width: 300,
                                        child: Text(
                                          category.description,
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
                                            icon: const Icon(
                                              Icons.edit,
                                              size: 18,
                                              color: Colors.blue,
                                            ),
                                            onPressed: () =>
                                                _editCategory(category),
                                            tooltip: 'Edit',
                                            splashRadius: 20,
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete,
                                              size: 18,
                                              color: Colors.red,
                                            ),
                                            onPressed: () =>
                                                _deleteCategory(category),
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
