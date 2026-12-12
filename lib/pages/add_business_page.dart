import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/business_theme.dart';
import '../utils/responsive.dart';

class AddBusinessPage extends StatefulWidget {
  const AddBusinessPage({super.key});

  @override
  State<AddBusinessPage> createState() => _AddBusinessPageState();
}

class _AddBusinessPageState extends State<AddBusinessPage> {
  final _formKey = GlobalKey<FormState>();

  // Business Details
  final _bizName = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _ntn = TextEditingController();
  final _strn = TextEditingController();
  final _description = TextEditingController();

  // Owner Details
  final _ownerName = TextEditingController();
  final _ownerEmail = TextEditingController();
  final _password = TextEditingController();

  // Theme color
  String _themeColor = '#7c3aed';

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

  // Subscription Plans State
  List _plans = [];
  String? _selectedPlanId;
  bool _loadingPlans = true;

  // Role Selection State
  final List<String> _availableRoles = ['Admin', 'Manager', 'Cashier', 'Purchaser'];
  final List<String> _selectedRoles = ['Manager', 'Cashier'];

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _fetchPlans();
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
      await api.createAdminBusiness({
        'businessName': _bizName.text.trim(),
        'address': _address.text.trim(),
        'phone': _phone.text.trim(),
        'city': _city.text.trim(),
        'ntn': _ntn.text.trim(),
        'strn': _strn.text.trim(),
        'description': _description.text.trim(),
        'logo': null,
        'ownerName': _ownerName.text.trim(),
        'ownerEmail': _ownerEmail.text.trim(),
        'password': _password.text,
        'planId': _selectedPlanId,
        'roles': _selectedRoles,
        'theme_color': _themeColor,
      });

      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Flexible(child: Text('Business Created!')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Please save these login credentials for the owner:'),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText('Email: ${_ownerEmail.text}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      SelectableText('Password: ${_password.text}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff1e40af)),
                child: const Text('Done', style: TextStyle(color: Colors.white)),
              )
            ],
          ),
        );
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

  InputDecoration _inputDecoration(String label, {bool isDropdown = false, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(fontSize: 13, color: Color(0xff475569), fontWeight: FontWeight.w500),
      hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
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

  Widget _fieldRow(List<Widget> children, {List<int>? flex, double breakpoint = 480}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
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
              if (i > 0) SizedBox(width: breakpoint > 480 ? 24 : 16),
              Expanded(flex: flex?[i] ?? 1, child: children[i]),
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
                const Text('Current Theme Color',
                    style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xff1e293b))),
                const SizedBox(height: 2),
                Text(_themeColor,
                    style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: color)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
            child: const Text('Live Preview',
                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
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
        title: const Text('Create New Business',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
              // ==========================================
              // SECTION 1: COMPANY INFORMATION
              // ==========================================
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
                        Icon(Icons.business, size: 20, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        const Text('Company Information',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    TextFormField(
                      controller: _bizName,
                      decoration: _inputDecoration('Business Name *'),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    _fieldRow([
                      TextFormField(controller: _ntn, decoration: _inputDecoration('NTN (Tax Number)')),
                      TextFormField(controller: _strn, decoration: _inputDecoration('STRN (Sales Tax)')),
                    ]),
                    const SizedBox(height: 16),

                    TextFormField(controller: _address, decoration: _inputDecoration('Address')),
                    const SizedBox(height: 16),

                    _fieldRow([
                      TextFormField(
                        controller: _city,
                        decoration: _inputDecoration('City', isDropdown: true, hint: '— Select City —'),
                      ),
                      TextFormField(
                        enabled: false,
                        decoration: _inputDecoration('Province / State', isDropdown: true, hint: '— Select City First —'),
                      ),
                    ]),
                    const SizedBox(height: 16),

                    _fieldRow([
                      TextFormField(controller: _phone, decoration: _inputDecoration('Phone')),
                      const SizedBox.shrink(),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==========================================
              // SECTION 2: BRANDING & DESCRIPTION + THEME COLOR
              // ==========================================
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
                        Icon(Icons.color_lens, size: 20, color: Colors.pink.shade400),
                        const SizedBox(width: 8),
                        const Text('Branding & Details',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    _fieldRow(
                      flex: const [1, 2],
                      breakpoint: 600,
                      [
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Logo (max 2MB)',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xff475569))),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 16,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                                    ),
                                    child: Center(
                                      child: Text('No logo',
                                          style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: () {},
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: Colors.grey.shade100,
                                      side: BorderSide.none,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                    ),
                                    child: const Text('Choose File',
                                        style: TextStyle(fontSize: 12, color: Colors.black87)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Description',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xff475569))),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _description,
                                maxLines: 3,
                                decoration: _inputDecoration('Short description of the business'),
                              ),
                            ],
                          ),
                      ],
                    ),

                    // THEME COLOR SECTION
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.palette_outlined, size: 20, color: Colors.pink.shade400),
                        const SizedBox(width: 8),
                        const Text('Theme Color',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Applied to the owner\'s POS interface (sidebar, buttons, accents).',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _palette.map(_themeColorChip).toList(),
                    ),

                    _themePreview(),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==========================================
              // SECTION 3: SUBSCRIPTION PLAN
              // ==========================================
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
                        const Text('Subscription Plan',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    if (_loadingPlans)
                      const Center(child: CircularProgressIndicator())
                    else if (_plans.isEmpty)
                      const Text('No plans available. Please add plans to the database.',
                          style: TextStyle(color: Colors.red))
                    else
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: _inputDecoration('Select Subscription Plan *', isDropdown: true),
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

              // ==========================================
              // SECTION 4: DEFAULT STAFF ROLES
              // ==========================================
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
                        const Text('Default Staff Roles',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Select which roles should be auto-generated for this business. (Owner role is always created automatically).',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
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
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==========================================
              // SECTION 5: OWNER ACCOUNT
              // ==========================================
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
                        Icon(Icons.person, size: 20, color: Colors.orange.shade700),
                        const SizedBox(width: 8),
                        const Text('Owner Account',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    _fieldRow([
                      TextFormField(
                        controller: _ownerName,
                        decoration: _inputDecoration('Owner Name *'),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      TextFormField(
                        controller: _ownerEmail,
                        decoration: _inputDecoration('Login Email *'),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                    ]),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: _inputDecoration('Login Password *'),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Password is required';
                        if (v.length < 6) return 'Password must be at least 6 characters';
                        return null;
                      },
                    ),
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
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Create Business',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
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