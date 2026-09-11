import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';

class City {
  final String id;
  final String name;
  final String description;

  City({
    required this.id,
    required this.name,
    required this.description,
  });

  City copyWith({
    String? id,
    String? name,
    String? description,
  }) {
    return City(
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

  factory City.fromJson(Map<String, dynamic> json) => City(
    id: (json['id'] ?? '').toString(),
    name: (json['name'] ?? '').toString(),
    description: (json['description'] ?? '').toString(),
  );
}

class CityPage extends StatefulWidget {
  const CityPage({Key? key}) : super(key: key);

  @override
  State<CityPage> createState() => _CityPageState();
}

class _CityPageState extends State<CityPage> {
  List<City> cities = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  City? _editingCity;
  final DataPersistenceService _persistenceService = DataPersistenceService();
  final BusinessContextService _businessContextService = BusinessContextService();
  static const String _citiesStorageKey = 'cities';

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  Future<void> _loadCities() async {
    final scopedKey = await _businessContextService.scopedKey(_citiesStorageKey);
    final loadedCities = await _persistenceService.loadList<City>(
      scopedKey,
      (json) => City.fromJson(json),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      cities = loadedCities;
    });
  }

  Future<void> _saveCities() async {
    final scopedKey = await _businessContextService.scopedKey(_citiesStorageKey);
    await _persistenceService.saveList<City>(
      scopedKey,
      cities,
      (city) => city.toJson(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<City> _getFilteredCities() {
    if (_searchQuery.isEmpty) {
      return cities;
    }
    return cities.where((city) {
      return city.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
             city.description.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _addCity() {
    _nameController.clear();
    _descriptionController.clear();
    _editingCity = null;
    _showCityDialog(isEdit: false);
  }

  void _editCity(City city) {
    _nameController.text = city.name;
    _descriptionController.text = city.description;
    _editingCity = city;
    _showCityDialog(isEdit: true);
  }

  void _showCityDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEdit ? 'Edit City' : 'Add City'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'City Name',
                  hintText: 'Enter city name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Enter city description',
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
                  const SnackBar(content: Text('Please enter a city name')),
                );
                return;
              }

              if (isEdit && _editingCity != null) {
                final index = cities.indexWhere(
                  (city) => city.id == _editingCity!.id,
                );
                if (index != -1) {
                  setState(() {
                    cities[index] = _editingCity!.copyWith(
                      name: _nameController.text.trim(),
                      description: _descriptionController.text.trim(),
                    );
                  });
                  await _saveCities();
                  if (!context.mounted) {
                    return;
                  }
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('City updated successfully')),
                );
              } else {
                final newCity = City(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: _nameController.text.trim(),
                  description: _descriptionController.text.trim(),
                );
                setState(() {
                  cities.add(newCity);
                });
                await _saveCities();
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('City added successfully')),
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

  void _deleteCity(City city) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete City'),
        content: Text(
          'Are you sure you want to delete "${city.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                cities.removeWhere((c) => c.id == city.id);
              });
              await _saveCities();
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('City deleted successfully')),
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
    final filteredCities = _getFilteredCities();

    return Scaffold(
      appBar: AppBar(title: const Text('City Management')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cities',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addCity,
                  icon: const Icon(Icons.add),
                  label: const Text('Add City'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by city name or description...',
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
              'Total: ${filteredCities.length}${_searchQuery.isNotEmpty ? ' (${cities.length} total)' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filteredCities.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.location_city,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No cities found matching "$_searchQuery"'
                                : 'No cities yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addCity,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First City'),
                            ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 16,
                        headingRowColor: WidgetStateProperty.all(
                          Colors.cyan.shade100,
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              'City Name',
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
                        rows: filteredCities.map((city) {
                          return DataRow(
                            color: WidgetStateProperty.all(
                              Colors.cyan.shade50,
                            ),
                            cells: [
                              DataCell(Text(city.name)),
                              DataCell(
                                SizedBox(
                                  width: 300,
                                  child: Text(
                                    city.description,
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
                                      onPressed: () => _editCity(city),
                                      tooltip: 'Edit',
                                      splashRadius: 20,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          size: 18, color: Colors.red),
                                      onPressed: () => _deleteCity(city),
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
