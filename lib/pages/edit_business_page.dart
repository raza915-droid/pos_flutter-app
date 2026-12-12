import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/business_theme.dart';
import '../utils/responsive.dart';
import 'business_permissions_page.dart';

class EditBusinessPage extends StatefulWidget {
  final Map<String, dynamic> businessData;

  const EditBusinessPage({super.key, required this.businessData});

  @override
  State<EditBusinessPage> createState() => _EditBusinessPageState();
}

class _EditBusinessPageState extends State<EditBusinessPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _bizName;
  late TextEditingController _address;
  late TextEditingController _phone;
  late TextEditingController _city;
  late TextEditingController _ntn;
  late TextEditingController _strn;
  late TextEditingController _description;

  String _themeColor = '#7c3aed';

  List _plans = [];
  String? _selectedPlanId;
  bool _loadingPlans = true;
  bool _loading = false;

  List<Map<String, dynamic>> _stores = [];
  String? _defaultStoreId;
  bool _loadingStores = true;

  final List<String> _availableRoles = ['Admin', 'Manager', 'Cashier', 'Purchaser'];
  List<String> _selectedRoles = [];

  final List<Map<String, String>> _palette = const [
    {'hex': '#7c3aed', 'name': 'Purple'},
    {'hex': '#0d9488', 'name': 'Teal'},
    {'hex': '#ea580c', 'name': 'Orange'},
    {'hex': '#1d4ed8', 'name': 'Blue'},
    {'hex': '#e11d48', 'name': 'Rose'},
    {'hex': '#059669', 'name': 'Green'},
    {'hex': '#dc2626', 'name': 'Red'},
    {'hex': '#0f172a', 'name': 'Black'},
    {'hex': '#b45309', 'name': 'Amber'},
    {'hex': '#7e22ce', 'name': 'Deep Purple'},
  ];

  @override
  void initState() {
    super.initState();
    _bizName = TextEditingController(text: widget.businessData['BusinessName'] ?? '');
    _address = TextEditingController(text: widget.businessData['Address'] ?? '');
    _phone = TextEditingController(text: widget.businessData['Phone'] ?? '');
    _city = TextEditingController(text: widget.businessData['City'] ?? '');
    _ntn = TextEditingController(text: widget.businessData['NTN'] ?? '');
    _strn = TextEditingController(text: widget.businessData['STRN'] ?? '');
    _description = TextEditingController(text: widget.businessData['Description'] ?? '');
    _selectedPlanId = widget.businessData['PlanID']?.toString();
    _defaultStoreId = widget.businessData['default_store_id']?.toString();
    _themeColor = widget.businessData['theme_color']?.toString() ?? '#7c3aed';

    if (widget.businessData['Roles'] != null && widget.businessData['Roles'] is List) {
      _selectedRoles = List<String>.from(widget.businessData['Roles']);
    } else {
      _selectedRoles = [];
    }

    _fetchStores();
    _fetchPlans();
  }

  @override
  void dispose() {
    _bizName.dispose();
    _address.dispose();
    _phone.dispose();
    _city.dispose();
    _ntn.dispose();
    _strn.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _fetchStores() async {
  try {
    final data = await api.getStoresForBusiness(widget.businessData['BusinessID']);
    setState(() {
      _stores = data.map<Map<String, dynamic>>((s) => Map<String, dynamic>.from(s as Map)).toList();
      _loadingStores = false;
    });
  } catch (_) {
    setState(() => _loadingStores = false);
  }
}


  Future<void> _fetchPlans() async {
    try {
      final data = await api.getSubscriptionPlans();
      setState(() {
        _plans = data;
        _loadingPlans = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading plans: $e'), backgroundColor: Colors.red),
        );
        setState(() => _loadingPlans = false);
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      await api.updateAdminBusiness(widget.businessData['BusinessID'], {
        'businessName': _bizName.text.trim(),
        'address': _address.text.trim(),
        'phone': _phone.text.trim(),
        'city': _city.text.trim(),
        'ntn': _ntn.text.trim(),
        'strn': _strn.text.trim(),
        'description': _description.text.trim(),
        'planId': _selectedPlanId,
        'roles': _selectedRoles,
        'theme_color': _themeColor,
        'default_store_id': _defaultStoreId,      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Business updated successfully!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
        setState(() => _loading = false);
      }
    }
  }

  InputDecoration _inputDecoration(String label, {bool isDropdown = false}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 13, color: Color(0xff475569), fontWeight: FontWeight.w500),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: BorderSide(color: Colors.grey.shade300)),
      filled: isDropdown,
      fillColor: isDropdown ? Colors.grey.shade50 : Colors.white,
      suffixIcon: isDropdown ? const Icon(Icons.keyboard_arrow_down, size: 20, color: Colors.grey) : null,
    );
  }

  Widget _themeColorChip(Map<String, String> entry) {
    final hex = entry['hex']!;
    final name = entry['name']!;
    final color = BusinessTheme.parseColor(hex);
    final selected = _themeColor == hex;
    return GestureDetector(
      onTap: () => setState(() => _themeColor = hex),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.white,
          border: Border.all(
            color: selected ? color : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 4, spreadRadius: 1),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? color : const Color(0xff475569),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Icon(Icons.check_circle, size: 14, color: color),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fieldRow(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                children[i],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              Expanded(child: children[i]),
            ],
          ],
        );
      },
    );
  }

  Widget _themePreview() {
    final color = BusinessTheme.parseColor(_themeColor);
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: const Icon(Icons.palette, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Current Theme Color', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xff1e293b))),
                const SizedBox(height: 2),
                Text(_themeColor, style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: color)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
            child: const Text('Live Preview', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text('Edit Business', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff1e293b),
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: Responsive.pagePadding(context),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // SECTION 1: COMPANY INFORMATION
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.edit_document, size: 20, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        const Text('Edit Company Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    TextFormField(controller: _bizName, decoration: _inputDecoration('Business Name *'), validator: (v) => v!.isEmpty ? 'Required' : null),
                    const SizedBox(height: 16),

                    _fieldRow([
                      TextFormField(controller: _ntn, decoration: _inputDecoration('NTN')),
                      TextFormField(controller: _strn, decoration: _inputDecoration('STRN')),
                    ]),
                    const SizedBox(height: 16),

                    TextFormField(controller: _address, decoration: _inputDecoration('Address')),
                    const SizedBox(height: 16),

                    _fieldRow([
                      TextFormField(controller: _city, decoration: _inputDecoration('City')),
                      TextFormField(controller: _phone, decoration: _inputDecoration('Phone')),
                    ]),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _description,
                      maxLines: 3,
                      decoration: _inputDecoration('Description'),
                    ),

                    // 👈 THEME COLOR SECTION
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.palette_outlined, size: 20, color: Colors.pink.shade400),
                        const SizedBox(width: 8),
                        const Text('Theme Color', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'This color is applied to the owner\'s POS interface (sidebar, buttons, accents).',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _palette.map(_themeColorChip).toList(),
                    ),

                    _themePreview(),

                    // 👈 DEFAULT STORE SECTION (NEW)
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.store_outlined, size: 20, color: Colors.teal.shade700),
                        const SizedBox(width: 8),
                        const Text('Default Store', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'The Sale, Sale Return, Purchase, and Purchase Return pages will auto-select this store.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),

                    if (_loadingStores)
                      const LinearProgressIndicator()
                    else
                      DropdownButtonFormField<String?>(
                        isExpanded: true,
                        value: _defaultStoreId,
                        decoration: _inputDecoration('Select Default Store', isDropdown: true),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('— None —'),
                          ),
                          ..._stores.map((s) {
                            final id = (s['StoreID'] ?? s['id'] ?? '').toString();
                            final name = (s['Name'] ?? s['name'] ?? '').toString();
                            return DropdownMenuItem<String?>(
                              value: id.isEmpty ? null : id,
                              child: Text(name),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setState(() => _defaultStoreId = val);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // SECTION 2: SUBSCRIPTION PLAN
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.card_membership, size: 20, color: Colors.purple.shade400),
                        const SizedBox(width: 8),
                        const Text('Subscription Plan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    if (_loadingPlans)
                      const Center(child: CircularProgressIndicator())
                    else if (_plans.isEmpty)
                      const Text('No plans available.', style: TextStyle(color: Colors.red))
                    else
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: _inputDecoration('Select Subscription Plan', isDropdown: true),
                        value: _selectedPlanId,
                        items: _plans.map((plan) {
                          return DropdownMenuItem<String>(
                            value: plan['id'].toString(),
                            child: Text('${plan['name']} - Rs. ${plan['price']}'),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() => _selectedPlanId = val);
                        },
                        validator: (val) => val == null ? 'Please select a subscription plan' : null,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // SECTION 3: STAFF ROLES
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.admin_panel_settings, size: 20, color: Colors.teal.shade700),
                        const SizedBox(width: 8),
                        const Text('Staff Roles', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('Select which roles should be available for this business.', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _availableRoles.map((role) {
                        final isSelected = _selectedRoles.contains(role);
                        return FilterChip(
                          label: Text(role),
                          selected: isSelected,
                          selectedColor: Colors.teal.shade100,
                          checkmarkColor: Colors.teal.shade800,
                          onSelected: (bool selected) {
                            setState(() {
                              if (selected) {
                                _selectedRoles.add(role);
                              } else {
                                _selectedRoles.remove(role);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final permissionsButton = ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BusinessPermissionsPage(
                                  businessId: widget.businessData['BusinessID'],
                                  businessName: widget.businessData['BusinessName'],
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.security),
                          label: const Text('Manage Roles & Permissions'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff1e40af),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          ),
                        );
                        const helpText = Text(
                          'Need to restrict what the Owner or Staff can see? Manage their permissions here.',
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        );
                        if (constraints.maxWidth < 560) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              helpText,
                              const SizedBox(height: 12),
                              permissionsButton,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            const Expanded(child: helpText),
                            const SizedBox(width: 16),
                            permissionsButton,
                          ],
                        );
                      },
                    )
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // SUBMIT BUTTON
              SizedBox(
                width: 250,
                height: 48,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1e40af),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Save Changes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}