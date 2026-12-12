import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'add_staff_page.dart';
import '../utils/responsive.dart';

class ManageStaffPage extends StatefulWidget {
  const ManageStaffPage({super.key});

  @override
  State<ManageStaffPage> createState() => _ManageStaffPageState();
}

class _ManageStaffPageState extends State<ManageStaffPage> {
  bool _loading = true;
  List _staff = [];

  @override
  void initState() {
    super.initState();
    _fetchStaff();
  }

  Future<void> _fetchStaff() async {
    setState(() => _loading = true);
    try {
      final data = await api.getStaffList();
      setState(() { _staff = data; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Staff'),
        backgroundColor: const Color(0xff7c3aed),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: true, // <-- FORCE BACK BUTTON
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(), // <-- Explicit Go Back
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddStaffPage()),
          );
          if (result == true) _fetchStaff();
        },
        backgroundColor: const Color(0xff7c3aed),
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text('Add Staff', style: TextStyle(color: Colors.white)),
      ),
      body: _loading 
        ? const Center(child: CircularProgressIndicator())
        : _staff.isEmpty
          ? const Center(child: Text('No staff members found.'))
          : ListView.builder(
              padding: Responsive.pagePadding(context).copyWith(bottom: 88),
              itemCount: _staff.length,
              itemBuilder: (context, index) {
                final user = _staff[index];
                bool isActive = user['is_active'] == 1;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xff7c3aed).withOpacity(0.1),
                      child: Text(
                        (user['name'] ?? 'U')[0].toUpperCase(), 
                        style: const TextStyle(color: Color(0xff7c3aed), fontWeight: FontWeight.bold)
                      ),
                    ),
                    title: Text(user['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${user['email']} \nRole: ${user['role_name'] ?? 'None'}'),
                    isThreeLine: true,
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isActive ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isActive ? 'Active' : 'Inactive',
                        style: TextStyle(
                          fontSize: 12, 
                          color: isActive ? Colors.green.shade700 : Colors.red.shade700,
                          fontWeight: FontWeight.bold
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}