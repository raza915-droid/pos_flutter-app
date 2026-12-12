import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class Store {
  final String id;
  final String name;
  final String location;

  Store({
    required this.id,
    required this.name,
    required this.location,
  });

  Store copyWith({
    String? id,
    String? name,
    String? location,
  }) {
    return Store(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
    );
  }

  Map<String, dynamic> toApiBody() => {
        'Name': name,
        'Location': location,
      };

  factory Store.fromApi(Map<String, dynamic> json) => Store(
        id: (json['StoreID'] ?? '').toString(),
        name: (json['Name'] ?? '').toString(),
        location: (json['Location'] ?? '').toString(),
      );
}

class StoreManagementPage extends StatefulWidget {
  const StoreManagementPage({super.key});

  @override
  State<StoreManagementPage> createState() => _StoreManagementPageState();
}

class _StoreManagementPageState extends State<StoreManagementPage> {
  final ApiClient _apiClient = ApiClient();

  List<Store> stores = [];
  bool _isLoading = false;
  String _searchQuery = '';
  Store? _editingStore;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  Future<void> _loadStores() async {
    setState(() {
      _isLoading = true;
    });
    try {
      final data = await _apiClient.get('/stores');
      final loadedStores = (data as List)
          .map((json) => Store.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) {
        return;
      }
      setState(() {
        stores = loadedStores;
      });
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load stores: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Store> _getFilteredStores() {
    if (_searchQuery.isEmpty) {
      return stores;
    }

    final query = _searchQuery.toLowerCase();
    return stores.where((store) {
      return store.name.toLowerCase().contains(query) ||
          store.location.toLowerCase().contains(query);
    }).toList();
  }

  void _addStore() {
    _nameController.clear();
    _locationController.clear();
    _editingStore = null;
    _showStoreDialog(isEdit: false);
  }

  void _editStore(Store store) {
    _nameController.text = store.name;
    _locationController.text = store.location;
    _editingStore = store;
    _showStoreDialog(isEdit: true);
  }

  void _showStoreDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit Store' : 'Add Store'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Store Name',
                  hintText: 'Enter store name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  hintText: 'Enter store location',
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
              final location = _locationController.text.trim();

              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a store name')),
                );
                return;
              }

              final duplicateExists = stores.any((store) {
                final isSameName = store.name.toLowerCase() == name.toLowerCase();
                final isDifferentRecord =
                    _editingStore == null || store.id != _editingStore!.id;
                return isSameName && isDifferentRecord;
              });

              if (duplicateExists) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Store name already exists')),
                );
                return;
              }

              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              try {
                if (isEdit && _editingStore != null) {
                  await _apiClient.put(
                    '/stores/${_editingStore!.id}',
                    body: Store(id: _editingStore!.id, name: name, location: location)
                        .toApiBody(),
                  );
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Store updated successfully')),
                  );
                } else {
                  await _apiClient.post(
                    '/stores',
                    body: Store(id: '', name: name, location: location).toApiBody(),
                  );
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Store added successfully')),
                  );
                }
              } on ApiException catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Failed to save store: ${e.message}')),
                );
                return;
              }

              await _loadStores();
              if (!mounted) {
                return;
              }
              navigator.pop();
            },
            child: Text(isEdit ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }

  void _deleteStore(Store store) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Store'),
        content: Text(
          'Are you sure you want to delete "${store.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _apiClient.delete('/stores/${store.id}');
              } on ApiException catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Failed to delete store: ${e.message}')),
                );
                return;
              }
              await _loadStores();
              if (!mounted) {
                return;
              }
              navigator.pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('Store deleted successfully')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredStores = _getFilteredStores();

    return Scaffold(
      appBar: AppBar(title: const Text('Store Management')),
      body: Padding(
        padding: Responsive.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Stores',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addStore,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Store'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by store name or location...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Total: ${filteredStores.length}${_searchQuery.isNotEmpty ? ' (${stores.length} total)' : ''}',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading && stores.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : filteredStores.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.store,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No stores found matching "$_searchQuery"'
                                : 'No stores yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addStore,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Store'),
                            ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 16,
                        headingRowColor:
                            WidgetStateProperty.all(Colors.blue.shade100),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'Store Name',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Location',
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
                        rows: filteredStores.map((store) {
                          return DataRow(
                            color: WidgetStateProperty.all(Colors.blue.shade50),
                            cells: [
                              DataCell(Text(store.name)),
                              DataCell(
                                SizedBox(
                                  width: 320,
                                  child: Text(
                                    store.location,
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
                                      onPressed: () => _editStore(store),
                                      tooltip: 'Edit',
                                      splashRadius: 20,
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete,
                                        size: 18,
                                        color: Colors.red,
                                      ),
                                      onPressed: () => _deleteStore(store),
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
