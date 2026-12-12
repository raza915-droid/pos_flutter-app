import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/responsive.dart';

class EditRolePermissionsPage extends StatefulWidget {
  final Map<String, dynamic> role;
  const EditRolePermissionsPage({super.key, required this.role});

  @override
  State<EditRolePermissionsPage> createState() =>
      _EditRolePermissionsPageState();
}

class _EditRolePermissionsPageState extends State<EditRolePermissionsPage> {
  bool _loading = true;
  bool _saving = false;
  List _allPermissions = [];
  Set<String> _selectedPermissionIds = {};

  @override
  void initState() {
    super.initState();
    if (widget.role['permissions'] != null) {
      _selectedPermissionIds = Set<String>.from(widget.role['permissions']);
    }
    _fetchAllPermissions();
  }

  Future<void> _fetchAllPermissions() async {
    try {
      final data = await api.getAllPermissions();
      setState(() {
        _allPermissions = data;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _savePermissions() async {
    setState(() => _saving = true);
    try {
      await api.updateRolePermissions(
          widget.role['id'], _selectedPermissionIds.toList());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Permissions saved!'),
            backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.role['name']} Permissions',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: const Color(0xff7c3aed),
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListView.builder(
                        padding: Responsive.pagePadding(context),
                        itemCount: _allPermissions.length,
                        itemBuilder: (context, index) {
                          final perm = _allPermissions[index];
                          final isSelected =
                              _selectedPermissionIds.contains(perm['id']);

                          return CheckboxListTile(
                            title: Text(perm['description']),
                            value: isSelected,
                            activeColor: const Color(0xff7c3aed),
                            onChanged: (bool? value) {
                              setState(() {
                                if (value == true) {
                                  _selectedPermissionIds.add(perm['id']);
                                } else {
                                  _selectedPermissionIds.remove(perm['id']);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: Responsive.pagePadding(context),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _saving ? null : _savePermissions,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff7c3aed)),
                          child: _saving
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text('Save Permissions',
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 16)),
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),
    );
  }
}
