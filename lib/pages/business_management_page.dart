import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/services/business_context_service.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

class Business {
  final String id;
  final String name;
  final String address;
  final String phoneNo;
  final String ntnNo;
  final String strnNo;
  final String logo;
  final String description;

  Business({
    required this.id,
    required this.name,
    required this.address,
    required this.phoneNo,
    required this.ntnNo,
    required this.strnNo,
    required this.logo,
    required this.description,
  });

  Business copyWith({
    String? id,
    String? name,
    String? address,
    String? phoneNo,
    String? ntnNo,
    String? strnNo,
    String? logo,
    String? description,
  }) {
    return Business(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      phoneNo: phoneNo ?? this.phoneNo,
      ntnNo: ntnNo ?? this.ntnNo,
      strnNo: strnNo ?? this.strnNo,
      logo: logo ?? this.logo,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toApiBody() => {
    'BusinessName': name,
    'Address': address,
    'Phone': phoneNo,
    'City': '',
    'NTN': ntnNo,
    'STRN': strnNo,
    'Logo': logo,
    'Description': description,
  };

  factory Business.fromApi(Map<String, dynamic> json) => Business(
    id: (json['BusinessID'] ?? '').toString(),
    name: (json['BusinessName'] ?? '').toString(),
    address: (json['Address'] ?? '').toString(),
    phoneNo: (json['Phone'] ?? '').toString(),
    ntnNo: (json['NTN'] ?? '').toString(),
    strnNo: (json['STRN'] ?? '').toString(),
    logo: (json['Logo'] ?? '').toString(),
    description: (json['Description'] ?? '').toString(),
  );
}

class BusinessManagementPage extends StatefulWidget {
  const BusinessManagementPage({super.key});

  @override
  State<BusinessManagementPage> createState() => _BusinessManagementPageState();
}

class _BusinessManagementPageState extends State<BusinessManagementPage> {
  final ApiClient _apiClient = ApiClient();
  final BusinessContextService _businessContextService = BusinessContextService();

  List<Business> businesses = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String? _activeBusinessId;
  Business? _editingBusiness;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneNoController = TextEditingController();
  final TextEditingController _ntnNoController = TextEditingController();
  final TextEditingController _strnNoController = TextEditingController();
  final TextEditingController _logoController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBusinesses();
  }

  Future<void> _loadBusinesses() async {
    setState(() {
      _isLoading = true;
    });
    final activeBusinessId = await _businessContextService.getActiveBusinessId();
    try {
      final data = await _apiClient.get('/business');
      final loadedBusinesses = (data as List)
          .map((json) => Business.fromApi(Map<String, dynamic>.from(json as Map)))
          .toList();
      if (!mounted) {
        return;
      }
      setState(() {
        businesses = loadedBusinesses;
        _activeBusinessId = activeBusinessId;
      });
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load businesses: ${e.message}')),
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

  Future<void> _setActiveBusiness(String businessId) async {
    await _businessContextService.setActiveBusinessId(businessId);

    if (!mounted) {
      return;
    }

    setState(() {
      _activeBusinessId = businessId;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Active business updated')),
    );
  }

  List<Business> _getFilteredBusinesses() {
    if (_searchQuery.isEmpty) {
      return businesses;
    }

    final query = _searchQuery.toLowerCase();
    return businesses.where((business) {
      return business.name.toLowerCase().contains(query) ||
          business.address.toLowerCase().contains(query) ||
          business.phoneNo.toLowerCase().contains(query) ||
          business.ntnNo.toLowerCase().contains(query) ||
          business.strnNo.toLowerCase().contains(query) ||
          business.description.toLowerCase().contains(query);
    }).toList();
  }

  void _addBusiness() {
    _nameController.clear();
    _addressController.clear();
    _phoneNoController.clear();
    _ntnNoController.clear();
    _strnNoController.clear();
    _logoController.clear();
    _descriptionController.clear();
    _editingBusiness = null;
    _showBusinessDialog(isEdit: false);
  }

  void _editBusiness(Business business) {
    _nameController.text = business.name;
    _addressController.text = business.address;
    _phoneNoController.text = business.phoneNo;
    _ntnNoController.text = business.ntnNo;
    _strnNoController.text = business.strnNo;
    _logoController.text = business.logo;
    _descriptionController.text = business.description;
    _editingBusiness = business;
    _showBusinessDialog(isEdit: true);
  }

  void _showBusinessDialog({required bool isEdit}) {
    showDialog(
      context: context,
      builder: (context) {
        var logoPreviewValue = _logoController.text.trim();

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(isEdit ? 'Edit Business' : 'Add Business'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Business Name',
                      hintText: 'Enter business name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Address',
                      hintText: 'Enter business address',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _phoneNoController,
                    decoration: const InputDecoration(
                      labelText: 'Phone No',
                      hintText: 'Enter phone number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _ntnNoController,
                    decoration: const InputDecoration(
                      labelText: 'NTN No',
                      hintText: 'Enter NTN number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _strnNoController,
                    decoration: const InputDecoration(
                      labelText: 'STRN No',
                      hintText: 'Enter STRN number',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _logoController,
                    decoration: const InputDecoration(
                      labelText: 'Logo',
                      hintText: 'Enter logo URL, assets path, or local file path',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setDialogState(() {
                        logoPreviewValue = value.trim();
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () async {
                          final pickedPath = await _pickLogoFile();
                          if (pickedPath == null || pickedPath.isEmpty) {
                            return;
                          }

                          _logoController.text = pickedPath;
                          setDialogState(() {
                            logoPreviewValue = pickedPath;
                          });
                        },
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Choose Logo'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          _logoController.clear();
                          setDialogState(() {
                            logoPreviewValue = '';
                          });
                        },
                        icon: const Icon(Icons.clear),
                        label: const Text('Clear'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Logo Preview',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildLogoPreview(logoPreviewValue, size: 72),
                  const SizedBox(height: 6),
                  Text(
                    'Use https://... URL, assets/... path, or choose from disk',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'Enter business description',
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
              final name = _nameController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a business name')),
                );
                return;
              }

              final duplicate = businesses.any((business) {
                final sameName = business.name.toLowerCase() == name.toLowerCase();
                final different = _editingBusiness == null || business.id != _editingBusiness!.id;
                return sameName && different;
              });

              if (duplicate) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Business name already exists')),
                );
                return;
              }

              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              final editedBusiness = Business(
                id: _editingBusiness?.id ?? '',
                name: name,
                address: _addressController.text.trim(),
                phoneNo: _phoneNoController.text.trim(),
                ntnNo: _ntnNoController.text.trim(),
                strnNo: _strnNoController.text.trim(),
                logo: _logoController.text.trim(),
                description: _descriptionController.text.trim(),
              );

              String? createdId;
              try {
                if (isEdit && _editingBusiness != null) {
                  await _apiClient.put(
                    '/business/${_editingBusiness!.id}',
                    body: editedBusiness.toApiBody(),
                  );
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Business updated successfully')),
                  );
                } else {
                  final result = await _apiClient.post(
                    '/business',
                    body: editedBusiness.toApiBody(),
                  );
                  createdId = (result is Map ? result['BusinessID'] : null)?.toString();
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Business added successfully')),
                  );
                }
              } on ApiException catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Failed to save business: ${e.message}')),
                );
                return;
              }

              await _loadBusinesses();
              if (createdId != null &&
                  (_activeBusinessId == null || _activeBusinessId!.isEmpty)) {
                await _setActiveBusiness(createdId);
              }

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
      },
    );
  }

  bool _isWebLogo(String value) {
    final normalized = value.toLowerCase();
    return normalized.startsWith('http://') || normalized.startsWith('https://');
  }

  bool _isAssetLogo(String value) {
    return value.startsWith('assets/');
  }

  Future<String?> _pickLogoFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: false,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    return result.files.single.path;
  }

  Widget _buildLogoPreview(String logoValue, {double size = 56}) {
    if (logoValue.isEmpty) {
      return _buildLogoPlaceholder(size);
    }

    if (_isWebLogo(logoValue)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          logoValue,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildLogoPlaceholder(size),
        ),
      );
    }

    if (_isAssetLogo(logoValue)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          logoValue,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildLogoPlaceholder(size),
        ),
      );
    }

    final localFile = File(logoValue);
    if (localFile.existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          localFile,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildLogoPlaceholder(size),
        ),
      );
    }

    return _buildLogoPlaceholder(size);
  }

  Widget _buildLogoPlaceholder(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade400),
      ),
      child: Icon(Icons.image_not_supported, color: Colors.grey.shade600),
    );
  }

  void _deleteBusiness(Business business) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Business'),
        content: Text(
          'Are you sure you want to delete "${business.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_activeBusinessId == business.id) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select another active business before deleting this one'),
                  ),
                );
                return;
              }

              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _apiClient.delete('/business/${business.id}');
              } on ApiException catch (e) {
                messenger.showSnackBar(
                  SnackBar(content: Text('Failed to delete business: ${e.message}')),
                );
                return;
              }
              await _loadBusinesses();
              if (!mounted) {
                return;
              }
              navigator.pop();
              messenger.showSnackBar(
                const SnackBar(content: Text('Business deleted successfully')),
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
    _addressController.dispose();
    _phoneNoController.dispose();
    _ntnNoController.dispose();
    _strnNoController.dispose();
    _logoController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredBusinesses = _getFilteredBusinesses();

    return Scaffold(
      appBar: AppBar(title: const Text('Business Management')),
      body: Padding(
        padding: Responsive.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Businesses',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  onPressed: _addBusiness,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Business'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search business by name, address, phone, NTN or STRN...',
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
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading && businesses.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : filteredBusinesses.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.business, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No businesses found matching "$_searchQuery"'
                                : 'No businesses yet',
                            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 16),
                          if (_searchQuery.isEmpty)
                            ElevatedButton.icon(
                              onPressed: _addBusiness,
                              icon: const Icon(Icons.add),
                              label: const Text('Create First Business'),
                            ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: filteredBusinesses.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final business = filteredBusinesses[index];
                        final isActive = business.id == _activeBusinessId;

                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isActive
                                  ? Colors.green.shade100
                                  : Colors.blueGrey.shade100,
                              foregroundColor: isActive ? Colors.green : Colors.blueGrey,
                              child: business.logo.isNotEmpty
                                  ? ClipOval(
                                      child: _buildLogoPreview(
                                        business.logo,
                                        size: 40,
                                      ),
                                    )
                                  : Icon(
                                      isActive ? Icons.check_circle : Icons.business,
                                    ),
                            ),
                            title: Text(
                              business.name,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              [
                                if (business.address.isNotEmpty) 'Address: ${business.address}',
                                if (business.phoneNo.isNotEmpty) 'Phone: ${business.phoneNo}',
                                if (business.ntnNo.isNotEmpty) 'NTN: ${business.ntnNo}',
                                if (business.strnNo.isNotEmpty) 'STRN: ${business.strnNo}',
                                if (business.description.isNotEmpty) business.description,
                              ].isEmpty
                                  ? 'No business details'
                                  : [
                                      if (business.address.isNotEmpty) 'Address: ${business.address}',
                                      if (business.phoneNo.isNotEmpty) 'Phone: ${business.phoneNo}',
                                      if (business.ntnNo.isNotEmpty) 'NTN: ${business.ntnNo}',
                                      if (business.strnNo.isNotEmpty) 'STRN: ${business.strnNo}',
                                      if (business.description.isNotEmpty) business.description,
                                    ].join(' | '),
                            ),
                            trailing: Wrap(
                              spacing: 4,
                              children: [
                                if (!isActive)
                                  IconButton(
                                    onPressed: () => _setActiveBusiness(business.id),
                                    tooltip: 'Set Active',
                                    icon: const Icon(Icons.radio_button_checked),
                                    color: Colors.green,
                                  ),
                                IconButton(
                                  onPressed: () => _editBusiness(business),
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit),
                                  color: Colors.blue,
                                ),
                                IconButton(
                                  onPressed: () => _deleteBusiness(business),
                                  tooltip: 'Delete',
                                  icon: const Icon(Icons.delete),
                                  color: Colors.red,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
