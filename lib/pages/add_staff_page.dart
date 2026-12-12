import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/responsive.dart';

class AddStaffPage extends StatefulWidget {
  const AddStaffPage({super.key});

  @override
  State<AddStaffPage> createState() => _AddStaffPageState();
}

class _AddStaffPageState extends State<AddStaffPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  List _roles = [];
  String? _selectedRoleId;
  bool _loadingRoles = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _fetchRoles();
  }

  Future<void> _fetchRoles() async {
    try {
      final data = await api.getMyBusinessRoles();
      setState(() { _roles = data; _loadingRoles = false; });
    } catch (e) {
      setState(() => _loadingRoles = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading roles: $e')));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a role')));
      return;
    }

    setState(() => _saving = true);

    try {
      await api.createStaffUser({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
        'roleId': _selectedRoleId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Staff member added successfully!'), backgroundColor: Colors.green));
        Navigator.pop(context, true); 
      }
    } catch (e) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Staff Member'),
        backgroundColor: const Color(0xff7c3aed),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: Responsive.pagePadding(context),
        child: Center(
         child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email Address', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email)),
                validator: (v) => !v!.contains('@') ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
                validator: (v) => v!.length < 6 ? 'Min 6 characters' : null,
              ),
              const SizedBox(height: 16),

              // ROLE DROPDOWN
              _loadingRoles 
                ? const Center(child: CircularProgressIndicator())
                : DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Assign Role', border: OutlineInputBorder(), prefixIcon: Icon(Icons.badge)),
                    value: _selectedRoleId,
                    items: _roles.map((role) {
                      return DropdownMenuItem<String>(
                        value: role['id'].toString(),
                        child: Text(role['name']),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedRoleId = val),
                    validator: (v) => v == null ? 'Select a role' : null,
                  ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff7c3aed)),
                  child: _saving 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Create Staff Account', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              )
            ],
          ),
        ),
         ),
        ),
      ),
    );
  }
}