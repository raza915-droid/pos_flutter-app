import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/responsive.dart';

class BusinessPermissionsPage extends StatefulWidget {
  final String businessId;
  final String businessName;

  const BusinessPermissionsPage({
    super.key,
    required this.businessId,
    required this.businessName,
  });

  @override
  State<BusinessPermissionsPage> createState() => _BusinessPermissionsPageState();
}

class _BusinessPermissionsPageState extends State<BusinessPermissionsPage> {
  List _roles = [];
  List _allPermissions = [];
  String? _selectedRoleId;
  List<String> _selectedPermissionIds = [];
  
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final data = await api.getBusinessRoles(widget.businessId);
      setState(() {
        _roles = data['roles'] ?? [];
        _allPermissions = data['allPermissions'] ?? [];
        
        if (_roles.isNotEmpty) {
          _selectedRoleId = _roles[0]['id'].toString();
          _updateSelectedPermissions();
        }
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
        setState(() => _loading = false);
      }
    }
  }

  void _updateSelectedPermissions() {
    final role = _roles.firstWhere(
      (r) => r['id'].toString() == _selectedRoleId, 
      orElse: () => null
    );
    
    if (role != null && role['permissions'] != null) {
      _selectedPermissionIds = List<String>.from(
        (role['permissions'] as List).map((p) => p.toString())
      );
    } else {
      _selectedPermissionIds = [];
    }
  }

  Future<void> _savePermissions() async {
    if (_selectedRoleId == null) return;
    setState(() => _saving = true);
    
    try {
      await api.updateRolePermissions(_selectedRoleId!, _selectedPermissionIds);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissions saved!'), backgroundColor: Colors.green),
        );
        // Update local state so checkboxes stay checked if user switches tabs
        final roleIndex = _roles.indexWhere((r) => r['id'].toString() == _selectedRoleId);
        if (roleIndex != -1) {
          _roles[roleIndex]['permissions'] = _selectedPermissionIds;
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _saving = false);
    }
  }

  void _selectAll() {
    setState(() {
      _selectedPermissionIds = _allPermissions
          .map((p) => p['id'].toString())
          .toList();
    });
  }

  void _unselectAll() {
    setState(() {
      _selectedPermissionIds = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final narrow = Responsive.width(context) < 700;
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: Text('Permissions: ${widget.businessName}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff1e293b),
        elevation: 1,
      ),
      body: _loading 
        ? const Center(child: CircularProgressIndicator())
        : Flex(
            direction: narrow ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: narrow ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
            children: [
              // ==========================================
              // LEFT SIDEBAR: ROLES
              // ==========================================
              Material(
                color: Colors.white,
                child: Container(
                  width: narrow ? null : 250,
                  height: narrow ? 56 : null,
                  decoration: BoxDecoration(
                    border: narrow
                        ? const Border(bottom: BorderSide(color: Color(0xffe2e8f0)))
                        : const Border(right: BorderSide(color: Color(0xffe2e8f0))),
                  ),
                  child: ListView.builder(
                    scrollDirection: narrow ? Axis.horizontal : Axis.vertical,
                    itemCount: _roles.length,
                    itemBuilder: (context, index) {
                      final role = _roles[index];
                      final isSelected = role['id'].toString() == _selectedRoleId;
                      final tile = ListTile(
                        title: Text(
                          role['name'], 
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? const Color(0xff1e40af) : Colors.black87,
                          )
                        ),
                        selected: isSelected,
                        selectedTileColor: const Color(0xffeff6ff),
                        onTap: () {
                          setState(() {
                            _selectedRoleId = role['id'].toString();
                            _updateSelectedPermissions();
                          });
                        },
                      );
                      return narrow ? SizedBox(width: 180, child: tile) : tile;
                    },
                  ),
                ),
              ),
              
              // ==========================================
              // RIGHT SIDE: PERMISSIONS
              // ==========================================
              Expanded(
                child: Padding(
                  padding: Responsive.pagePadding(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HEADER & ACTION BUTTONS
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          Text(
                            'Permissions for ${_roles.firstWhere((r) => r['id'].toString() == _selectedRoleId, orElse: () => {'name': ''})['name']}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: _selectAll,
                                child: const Text('Select All'),
                              ),
                              TextButton(
                                onPressed: _unselectAll,
                                child: const Text('Unselect All', style: TextStyle(color: Colors.red)),
                              ),
                              ElevatedButton.icon(
                                onPressed: _saving ? null : _savePermissions,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xff1e40af), 
                                  foregroundColor: Colors.white
                                ),
                                icon: _saving 
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                                  : const Icon(Icons.save),
                                label: const Text('Save Changes'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),
                      
                      // CHECKBOX GRID
                      Expanded(
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: _allPermissions.map((perm) {
                              final permId = perm['id'].toString();
                              final isChecked = _selectedPermissionIds.contains(permId);
                              
                              return ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 300),
                                child: CheckboxListTile(
                                  title: Text(perm['description'] ?? perm['code']),
                                  subtitle: Text(perm['code'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  value: isChecked,
                                  activeColor: const Color(0xff1e40af),
                                  contentPadding: EdgeInsets.zero,
                                  onChanged: (bool? value) {
                                    setState(() {
                                      if (value == true) {
                                        _selectedPermissionIds.add(permId);
                                      } else {
                                        _selectedPermissionIds.remove(permId);
                                      }
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
    );
  }
}