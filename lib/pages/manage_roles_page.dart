import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'edit_role_permissions_page.dart';
import '../utils/responsive.dart';

class ManageRolesPage extends StatefulWidget {
  const ManageRolesPage({super.key});

  @override
  State<ManageRolesPage> createState() => _ManageRolesPageState();
}

class _ManageRolesPageState extends State<ManageRolesPage> {
  bool _loading = true;
  List _roles = [];

  @override
  void initState() {
    super.initState();
    _fetchRoles();
  }

  Future<void> _fetchRoles() async {
    setState(() => _loading = true);
    try {
      final data = await api.getMyBusinessRoles();
      setState(() { _roles = data; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Roles & Permissions'), backgroundColor: const Color(0xff7c3aed), foregroundColor: Colors.white),
      body: _loading 
        ? const Center(child: CircularProgressIndicator())
        : ListView.builder(
            padding: Responsive.pagePadding(context),
            itemCount: _roles.length,
            itemBuilder: (context, index) {
              final role = _roles[index];
              bool isOwner = role['name'] == 'Owner';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isOwner ? Colors.amber.shade100 : Colors.purple.shade50,
                    child: Icon(isOwner ? Icons.star : Icons.security, color: isOwner ? Colors.amber.shade700 : Colors.purple),
                  ),
                  title: Text(role['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(isOwner ? 'Full Access (Locked)' : 'Tap to edit permissions'),
                  trailing: isOwner ? const Icon(Icons.lock, color: Colors.grey) : const Icon(Icons.chevron_right),
                  onTap: isOwner ? null : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => EditRolePermissionsPage(role: role)),
                    ).then((_) => _fetchRoles());
                  },
                ),
              );
            },
          ),
    );
  }
}