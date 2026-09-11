import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

class Brand {
  final String id;
  final String name;
  final String description;

  Brand({
    required this.id,
    required this.name,
    required this.description,
  });

  Brand copyWith({
    String? id,
    String? name,
    String? description,
  }) {
    return Brand(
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

  factory Brand.fromJson(Map<String, dynamic> json) => Brand(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String,
      );
}

class BrandPage extends StatefulWidget {
  const BrandPage({Key? key}) : super(key: key);

  @override
  State<BrandPage> createState() => _BrandPageState();
}

class _BrandPageState extends State<BrandPage> {
  List<Brand> brands = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _importController = TextEditingController();
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  Brand? _editingBrand;
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService =
      BusinessContextService();
  static const String _brandsStorageKey = 'brands';

  @override
  void initState() {
    super.initState();
    _loadBrands();
  }

  Future<void> _loadBrands() async {
    final scopedKey =
        await _businessContextService.scopedKey(_brandsStorageKey);
    final loadedBrands = await _persistenceService.loadList<Brand>(
      scopedKey,
      (json) => Brand.fromJson(json),
    );

    final isLegacySeedData = loadedBrands.length == 3 &&
        loadedBrands.any((b) => b.id == '1' && b.name == 'Samsung') &&
        loadedBrands.any((b) => b.id == '2' && b.name == 'Apple') &&
        loadedBrands.any((b) => b.id == '3' && b.name == 'Sony');

    if (isLegacySeedData) {
      await _persistenceService.clearKey(scopedKey);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      brands = isLegacySeedData ? [] : loadedBrands;
    });
  }

  Future<void> _saveBrands() async {
    final scopedKey =
        await _businessContextService.scopedKey(_brandsStorageKey);
    await _persistenceService.saveList<Brand>(
      scopedKey,
      brands,
      (brand) => brand.toJson(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _importController.dispose();
    _searchController.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  List<Brand> _getFilteredBrands() {
    if (_searchQuery.isEmpty) {
      return brands;
    }
    return brands.where((brand) {
      return brand.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          brand.description.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _addBrand() {
    _nameController.clear();
    _descriptionController.clear();
    _editingBrand = null;
    _showBrandDialog(isEdit: false);
  }

  Future<void> _importBrands() async {
    _importController.clear();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Brands'),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste one brand per line. You can also use name|description.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _importController,
                maxLines: 10,
                decoration: const InputDecoration(
                  hintText:
                      'Example:\nNestle|Dairy and food brand\nUnilever|FMCG brand\nNational',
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
                      content: Text('Please enter brand data to import')),
                );
                return;
              }

              var importedCount = 0;
              final existingNames = brands
                  .map((brand) => brand.name.trim().toLowerCase())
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

                brands.add(
                  Brand(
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
                  const SnackBar(content: Text('No new brands were imported')),
                );
                return;
              }

              setState(() {});
              await _saveBrands();
              if (!mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content:
                        Text('$importedCount brands imported successfully')),
              );
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _editBrand(Brand brand) {
    _nameController.text = brand.name;
    _descriptionController.text = brand.description;
    _editingBrand = brand;
    _showBrandDialog(isEdit: true);
  }

  void _showBrandDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Brand' : 'Add Brand'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Brand Name',
                  hintText: 'Enter brand name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter brand description',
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
                  const SnackBar(content: Text('Please enter a brand name')),
                );
                return;
              }

              if (isEdit && _editingBrand != null) {
                final index = brands.indexWhere(
                  (brand) => brand.id == _editingBrand!.id,
                );
                if (index != -1) {
                  setState(() {
                    brands[index] = _editingBrand!.copyWith(
                      name: _nameController.text.trim(),
                      description: _descriptionController.text.trim(),
                    );
                  });
                  await _saveBrands();
                  if (!context.mounted) {
                    return;
                  }
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Brand updated successfully')),
                );
              } else {
                final newBrand = Brand(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: _nameController.text.trim(),
                  description: _descriptionController.text.trim(),
                );
                setState(() {
                  brands.add(newBrand);
                });
                await _saveBrands();
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Brand added successfully')),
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

  void _deleteBrand(Brand brand) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Brand'),
        content: Text(
          'Are you sure you want to delete "${brand.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                brands.removeWhere((b) => b.id == brand.id);
              });
              await _saveBrands();
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Brand deleted successfully')),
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
    final filteredBrands = _getFilteredBrands();

    return Scaffold(
      appBar: AppBar(title: const Text('Brand Management')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Brands',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _importBrands,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: const Text('Import Brand'),
                    ),
                    ElevatedButton.icon(
                      onPressed: _addBrand,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Brand'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by brand name or description...',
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
              'Total: ${filteredBrands.length}${_searchQuery.isNotEmpty ? ' (${brands.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredBrands.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.branding_watermark,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No brands found matching "$_searchQuery"'
                                : 'No brands yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addBrand,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Brand'),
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
                                Colors.purple.shade100,
                              ),
                              columns: const [
                                DataColumn(
                                  label: Text(
                                    'Brand Name',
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
                              rows: filteredBrands.map((brand) {
                                return DataRow(
                                  color: WidgetStateProperty.all(
                                    Colors.purple.shade50,
                                  ),
                                  cells: [
                                    DataCell(Text(brand.name)),
                                    DataCell(
                                      SizedBox(
                                        width: 300,
                                        child: Text(
                                          brand.description,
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
                                            onPressed: () => _editBrand(brand),
                                            tooltip: 'Edit',
                                            splashRadius: 20,
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete,
                                                size: 18, color: Colors.red),
                                            onPressed: () =>
                                                _deleteBrand(brand),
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
