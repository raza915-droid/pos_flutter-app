import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'add_business_page.dart';
import 'edit_business_page.dart';
import 'login_page.dart';
import '../services/auth_service.dart';
import '../utils/responsive.dart';

class SuperAdminDashboardPage extends StatefulWidget {
  const SuperAdminDashboardPage({super.key});

  @override
  State<SuperAdminDashboardPage> createState() => _SuperAdminDashboardPageState();
}

class _SuperAdminDashboardPageState extends State<SuperAdminDashboardPage> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<Map<String, dynamic>> _businesses = [];
  bool _isLoading = true;

  // Feature state
  String? _selectedFeatureBusinessId;
  List<Map<String, dynamic>> _menuTree = [];
  Map<String, String> _featureState = {}; // key = menu title, value = 'on'/'off'
  bool _featureLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBusinesses();
    _loadPlans();
  }

  List<Map<String, dynamic>> _plans = [];
  bool _plansLoading = false;

  // Users state
  String? _selectedUserBusinessId;
  List<Map<String, dynamic>> _businessUsers = [];
  bool _usersLoading = false;
Future<void> _loadPlans() async {
  setState(() => _plansLoading = true);
  try {
    final data = await api.getSubscriptionPlansList();
    setState(() {
      _plans = data.map<Map<String, dynamic>>((p) => Map<String, dynamic>.from(p as Map)).toList();
      _plansLoading = false;
    });
  } catch (e) {
    setState(() => _plansLoading = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load plans: $e')),
      );
    }
  }
}

Future<void> _editPlan({Map<String, dynamic>? plan}) async {
  final isEdit = plan != null;
  final nameCtrl = TextEditingController(text: plan?['name']?.toString() ?? '');
  final priceCtrl = TextEditingController(text: plan?['price']?.toString() ?? '0');
  final monthsCtrl = TextEditingController(text: plan?['duration_months']?.toString() ?? '1');
  bool isActive = plan == null
      ? true
      : (plan['is_active'] == 1 || plan['is_active'] == true);

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(isEdit ? 'Edit Subscription Plan' : 'New Subscription Plan'),
        content: SizedBox(
          width: Responsive.dialogWidth(context, 420),
          child: SingleChildScrollView(
           child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Plan Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Price (Rs.)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: monthsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (months)',
                  helperText: 'Leave blank or 0 for "Free Forever"',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Active', style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Switch(
                    value: isActive,
                    activeColor: const Color(0xff3b82f6),
                    onChanged: (v) => setDialogState(() => isActive = v),
                  ),
                ],
              ),
            ],
          ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(isEdit ? 'Save Changes' : 'Create'),
          ),
        ],
      ),
    ),
  );

  if (saved != true) return;

  final payload = {
    'name': nameCtrl.text.trim(),
    'price': double.tryParse(priceCtrl.text) ?? 0,
    'duration_months': int.tryParse(monthsCtrl.text) ?? 1,
    'is_active': isActive,
  };

  try {
    if (isEdit) {
      await api.updateSubscriptionPlan(plan['id'].toString(), payload);
    } else {
      await api.createSubscriptionPlan(payload);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Plan updated' : 'Plan created'),
          backgroundColor: Colors.green,
        ),
      );
    }
    _loadPlans();
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

Future<void> _deletePlan(Map<String, dynamic> plan) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete plan?'),
      content: Text('Delete "${plan['name']}"? This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;

  try {
    await api.deleteSubscriptionPlan(plan['id'].toString());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Plan deleted'), backgroundColor: Colors.green),
      );
    }
    _loadPlans();
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

  Future<void> _loadBusinesses() async {
    setState(() => _isLoading = true);
    try {
      final data = await api.getAdminBusinesses();
      setState(() {
        _businesses = data
            .map<Map<String, dynamic>>((b) => Map<String, dynamic>.from(b as Map))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load: $e')));
      }
    }
  }

  Future<void> _editUser(Map<String, dynamic> user) async {
  final nameCtrl = TextEditingController(text: user['name']?.toString() ?? '');
  final emailCtrl = TextEditingController(text: user['email']?.toString() ?? '');
  final passwordCtrl = TextEditingController();

  String? selectedRoleId;
  bool isActive = user['is_active'] == 1 || user['is_active'] == true;
  List<Map<String, dynamic>> roles = [];
  bool loadingRoles = true;

  // Fetch roles for this business
  try {
    final data = await api.getRolesListForBusiness(_selectedUserBusinessId!);
    roles = data.map<Map<String, dynamic>>((r) => Map<String, dynamic>.from(r as Map)).toList();
    // Match the current role by name
    final currentRoleName = user['role_name']?.toString() ?? '';
    final match = roles.firstWhere(
      (r) => r['name'] == currentRoleName,
      orElse: () => <String, dynamic>{},
    );
    if (match.isNotEmpty) selectedRoleId = match['id'].toString();
  } catch (_) {}
  loadingRoles = false;

  if (!mounted) return;

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Edit User Credentials'),
        content: SizedBox(
          width: Responsive.dialogWidth(context, 420),
          child: loadingRoles
              ? const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(labelText: 'Full Name'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: emailCtrl,
                        decoration: const InputDecoration(labelText: 'Email'),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: selectedRoleId,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: roles
                            .map((r) => DropdownMenuItem(
                                  value: r['id'].toString(),
                                  child: Text(r['name'].toString()),
                                ))
                            .toList(),
                        onChanged: (v) => setDialogState(() => selectedRoleId = v),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'New Password (leave blank to keep)',
                          hintText: 'Minimum 6 characters',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Text('Active', style: TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Switch(
                            value: isActive,
                            activeColor: const Color(0xff3b82f6),
                            onChanged: (v) => setDialogState(() => isActive = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: loadingRoles
                ? null
                : () => Navigator.pop(context, true),
            child: const Text('Save Changes'),
          ),
        ],
      ),
    ),
  );

  if (saved != true) return;

  try {
    await api.updateUserFull(
      user['id'].toString(),
      name: nameCtrl.text.trim(),
      email: emailCtrl.text.trim(),
      roleId: selectedRoleId,
      isActive: isActive,
      newPassword: passwordCtrl.text.isEmpty ? null : passwordCtrl.text,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User updated successfully'), backgroundColor: Colors.green),
      );
    }
    // Reload the list to reflect changes
    _loadUsersForBusiness(_selectedUserBusinessId!);
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e'), backgroundColor: Colors.red),
      );
    }
  }
}

Future<void> _loadUsersForBusiness(String businessId) async {
  setState(() {
    _selectedUserBusinessId = businessId;
    _usersLoading = true;
    _businessUsers = [];
  });
  try {
    final data = await api.getBusinessUsers(businessId);
    setState(() {
      _businessUsers = data.map<Map<String, dynamic>>((u) => Map<String, dynamic>.from(u as Map)).toList();
      _usersLoading = false;
    });
  } catch (e) {
    setState(() => _usersLoading = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load users: $e')));
    }
  }
}

Future<void> _toggleUserActive(Map<String, dynamic> user) async {
  final currentActive = user['is_active'] == 1 || user['is_active'] == true;
  final newActive = !currentActive;
  try {
    await api.toggleUserActive(user['id'].toString(), newActive);
    setState(() {
      final idx = _businessUsers.indexWhere((u) => u['id'] == user['id']);
      if (idx != -1) _businessUsers[idx]['is_active'] = newActive ? 1 : 0;
    });
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }
}

Future<void> _resetUserPassword(Map<String, dynamic> user) async {
  final controller = TextEditingController();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Reset password for ${user['name']}'),
      content: TextField(
        controller: controller,
        obscureText: true,
        decoration: const InputDecoration(labelText: 'New password (min 6 chars)'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Reset')),
      ],
    ),
  );

  if (confirmed != true) return;
  try {
    await api.resetUserPassword(user['id'].toString(), controller.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset successfully'), backgroundColor: Colors.green),
      );
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red));
    }
  }
}

  Future<void> _loadFeaturesForBusiness(String businessId) async {
    setState(() {
      _selectedFeatureBusinessId = businessId;
      _featureLoading = true;
      _menuTree = [];
      _featureState = {};
    });

    try {
      // 1. Load the full menu tree from DB
      final menus = await api.getBusinessMenuTree(businessId);
      final list = menus
          .map<Map<String, dynamic>>((m) => Map<String, dynamic>.from(m as Map))
          .toList();

      // Build parent -> children structure
      final topLevel = list.where((m) => m['parent_id'] == null).toList();
      final tree = <Map<String, dynamic>>[];
      for (final parent in topLevel) {
        parent['children'] =
            list.where((m) => m['parent_id'] == parent['id']).toList();
        tree.add(parent);
      }

      // 2. Default all features to "on"
      final features = <String, String>{};
      for (final m in list) {
        features[m['title'].toString()] = 'on';
      }

      // 3. Try to load saved feature states
      try {
        final saved = await api.getBusinessFeatures(businessId);
        for (final row in saved) {
          final m = Map<String, dynamic>.from(row as Map);
          final code = m['feature_code']?.toString() ?? '';
          final enabled = m['is_enabled'] == 1 || m['is_enabled'] == true;
          if (features.containsKey(code)) {
            features[code] = enabled ? 'on' : 'off';
          }
        }
      } catch (_) {
        // No saved state — defaults are fine
      }

      if (mounted) {
        setState(() {
          _menuTree = tree;
          _featureState = features;
          _featureLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _featureLoading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load: $e')));
      }
    }
  }

  Future<void> _saveFeatures() async {
    if (_selectedFeatureBusinessId == null) return;
    try {
      final payload = _featureState.entries
          .map((e) => {'code': e.key, 'enabled': e.value == 'on'})
          .toList();
      await api.updateBusinessFeatures(_selectedFeatureBusinessId!, payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Features saved'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _logout() async {
    await AuthService().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final showSidebar = Responsive.width(context) >= 900;
    final isMobile = Responsive.isMobile(context);
    final contentPadding = Responsive.value(context, mobile: 12.0, tablet: 20.0, desktop: 32.0);
    final sidebar = Container(
            width: 240,
            color: const Color(0xff0f172a),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.storefront, color: Color(0xff0f172a)),
                      ),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('POSPlus',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          Text('SUPER ADMIN',
                              style: TextStyle(
                                  color: Color(0xff94a3b8),
                                  fontSize: 10,
                                  letterSpacing: 1)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _sidebarItem(0, Icons.dashboard_outlined, 'Overview'),
                        _sidebarItem(1, Icons.store_outlined, 'Businesses'),
                        _sidebarItem(2, Icons.card_membership_outlined, 'Subscriptions'),
                        _sidebarItem(3, Icons.toggle_on_outlined, 'Features'),
                        _sidebarItem(4, Icons.people_outline, 'Users'),
                        _sidebarItem(5, Icons.person_outline, 'My Account'),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0xff1e293b)))),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xff6366f1),
                        child: Text(
                          (AuthService().currentUser?.username ?? 'S')
                              .substring(0, 1)
                              .toUpperCase(),
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AuthService().currentUser?.username ?? 'Super Admin',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Text('SUPER ADMIN',
                                style: TextStyle(
                                    color: Color(0xff94a3b8), fontSize: 10)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout,
                            color: Color(0xff94a3b8), size: 18),
                        onPressed: _logout,
                        tooltip: 'Logout',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xfff1f5f9),
      drawer: showSidebar ? null : Drawer(width: 240, child: sidebar),
      body: Row(
        children: [
          if (showSidebar) sidebar,

          // ============================================
          // MAIN CONTENT
          // ============================================
          Expanded(
            child: Column(
              children: [
                // TOP BAR
                Container(
                  padding: EdgeInsets.symmetric(horizontal: contentPadding, vertical: isMobile ? 10 : 20),
                  color: Colors.white,
                  child: Row(
                    children: [
                      if (!showSidebar)
                        IconButton(
                          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                          icon: const Icon(Icons.menu),
                          tooltip: 'Menu',
                        ),
                      Flexible(
                        child: Text(_sectionTitle(_selectedIndex),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: isMobile ? 18 : 22,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xff1e293b))),
                      ),
                      if (Responsive.width(context) >= 700) ...[
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(_sectionSubtitle(_selectedIndex),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Color(0xff64748b), fontSize: 13)),
                        ),
                      ],
                      const Spacer(),
                      if (_selectedIndex == 3)
                        ElevatedButton.icon(
                          onPressed: _saveFeatures,
                          icon: const Icon(Icons.save, size: 16),
                          label: Text(isMobile ? 'Save' : 'Save changes'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff818cf8),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 20, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      if (_selectedIndex == 0 || _selectedIndex == 1)
                        ElevatedButton.icon(
                          onPressed: () async {
                            final result = await Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const AddBusinessPage()),
                            );
                            if (result == true) _loadBusinesses();
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: Text(isMobile ? 'New' : 'New Business'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff6366f1),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 20, vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      SizedBox(width: isMobile ? 4 : 12),
                      IconButton(
                        onPressed: _loadBusinesses,
                        icon: const Icon(Icons.refresh,
                            color: Color(0xff6366f1)),
                      ),
                    ],
                  ),
                ),

                // BODY
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          padding: EdgeInsets.all(contentPadding),
                          child: _buildBody(),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _sectionTitle(int i) => [
        'Overview',
        'Businesses',
        'Subscriptions',
        'Features',
        'Users',
        'My Account'
      ][i];

  String _sectionSubtitle(int i) => [
        'Platform summary',
        'All businesses on POSPlus',
        'Subscription plans',
        'Module on/off per business',
        'All platform users',
        'Your account'
      ][i];

  Widget _sidebarItem(int index, IconData icon, String label) {
    final isSelected = _selectedIndex == index;
    return Material(
      color: isSelected ? const Color(0xff6366f1) : Colors.transparent,
      child: InkWell(
        onTap: () {
  _scaffoldKey.currentState?.closeDrawer();
  setState(() => _selectedIndex = index);
  if (index == 3 && _selectedFeatureBusinessId == null && _businesses.isNotEmpty) {
    _loadFeaturesForBusiness(_businesses[0]['BusinessID']);
  }
  if (index == 4 && _selectedUserBusinessId == null && _businesses.isNotEmpty) {
    _loadUsersForBusiness(_businesses[0]['BusinessID']);
  }
    if (index == 2 && _plans.isEmpty) {
    _loadPlans();
  }
},

        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              Icon(icon,
                  color:
                      isSelected ? Colors.white : const Color(0xff94a3b8),
                  size: 20),
              const SizedBox(width: 12),
              Text(label,
                  style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : const Color(0xffcbd5e1),
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

Widget _buildBody() {
  switch (_selectedIndex) {
    case 0: return _buildOverview();
    case 1: return _buildBusinessTable();
    case 2: return _buildSubscriptions();
    case 3: return _buildFeatures();
    case 4: return _buildUsers();
    default: return _placeholder(_sectionTitle(_selectedIndex));
  }
}

  Widget _placeholder(String title) => Container(
        padding: const EdgeInsets.all(40),
        alignment: Alignment.center,
        child: Text('$title — coming soon',
            style: const TextStyle(fontSize: 18, color: Color(0xff64748b))),
      );

  // ==========================================
  // OVERVIEW
  // ==========================================
  Widget _buildOverview() {
    final total = _businesses.length;
    final active = _businesses.where((b) {
      final s = (b['SubscriptionStatus'] ?? '').toString().toLowerCase();
      return s == 'active' || s == 'permanent';
    }).length;
    final trial = _businesses
        .where((b) =>
            (b['SubscriptionStatus'] ?? '').toString().toLowerCase() ==
            'trial')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth < 760 ? 2 : 4;
          final w = (c.maxWidth - 16 * (cols - 1)) / cols;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                  width: w,
                  child: _kpiCard('Businesses', total.toString(), Icons.store,
                      const Color(0xffdbeafe), const Color(0xff2563eb))),
              SizedBox(
                  width: w,
                  child: _kpiCard(
                      'Active',
                      active.toString(),
                      Icons.check_circle_outline,
                      const Color(0xffdcfce7),
                      const Color(0xff16a34a))),
              SizedBox(
                  width: w,
                  child: _kpiCard('On Trial', trial.toString(),
                      Icons.hourglass_empty, const Color(0xfffef3c7), const Color(0xfff59e0b))),
              SizedBox(
                  width: w,
                  child: _kpiCard('Blocked', '0', Icons.block,
                      const Color(0xfffee2e2), const Color(0xffdc2626))),
            ],
          );
        }),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xffe2e8f0))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Recent businesses',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff1e293b))),
              const SizedBox(height: 16),
              ..._businesses.take(5).map((b) {
                final status = (b['SubscriptionStatus'] ?? '').toString();
                final isActive = status.toLowerCase() == 'active' ||
                    status.toLowerCase() == 'permanent';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b['BusinessName'] ?? '',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xff1e293b))),
                            Text(b['OwnerEmail'] ?? '',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xff64748b))),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                            color: isActive
                                ? const Color(0xffdcfce7)
                                : const Color(0xfffef3c7),
                            borderRadius: BorderRadius.circular(20)),
                        child: Text(isActive ? 'Active' : 'Trial',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isActive
                                    ? const Color(0xff15803d)
                                    : const Color(0xffb45309))),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ],
    );
  }
Widget _buildSubscriptions() {
  if (_plansLoading) {
    return const Center(child: CircularProgressIndicator());
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Header row
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Subscription Plans',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff1e293b)),
              ),
              SizedBox(height: 4),
              Text(
                'Plans available for businesses to purchase',
                style: TextStyle(fontSize: 13, color: Color(0xff64748b)),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () => _editPlan(),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New Plan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff6366f1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),

      // Plans list
      if (_plans.isEmpty)
        Container(
          padding: const EdgeInsets.all(40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xffe2e8f0)),
          ),
          child: const Text('No plans yet. Click "New Plan" to create one.'),
        )
      else
        ..._plans.map((plan) {
          final isActive = plan['is_active'] == 1 || plan['is_active'] == true;
          final price = double.tryParse(plan['price'].toString()) ?? 0;
          final months = int.tryParse(plan['duration_months'].toString()) ?? 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.symmetric(
                horizontal: Responsive.isMobile(context) ? 12 : 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xffe2e8f0)),
            ),
            child: Row(
              children: [
                // Icon
                if (!Responsive.isMobile(context)) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xffede9fe),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.card_membership,
                      color: Color(0xff7c3aed), size: 20),
                ),
                const SizedBox(width: 14),
                ],

                // Name + duration
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan['name']?.toString() ?? '',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xff1e293b),
                            fontSize: 14),
                      ),
                      Text(
                        months == 0
                            ? 'Free Forever'
                            : '$months month${months == 1 ? '' : 's'}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xff64748b)),
                      ),
                      if (Responsive.isMobile(context))
                        Text(
                          'Rs. ${price.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xff1e293b)),
                        ),
                    ],
                  ),
                ),

                // Price
                if (!Responsive.isMobile(context))
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Price',
                          style: TextStyle(
                              fontSize: 11,
                              color: Color(0xff94a3b8),
                              fontWeight: FontWeight.w500)),
                      Text(
                        'Rs. ${price.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xff1e293b)),
                      ),
                    ],
                  ),
                ),

                // Status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xffdcfce7)
                        : const Color(0xfffee2e2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isActive ? 'ACTIVE' : 'INACTIVE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isActive
                          ? const Color(0xff15803d)
                          : const Color(0xffdc2626),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Actions
                Tooltip(
                  message: 'Edit',
                  child: IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        size: 18, color: Color(0xff6366f1)),
                    onPressed: () => _editPlan(plan: plan),
                  ),
                ),
                Tooltip(
                  message: 'Delete',
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: Color(0xffdc2626)),
                    onPressed: () => _deletePlan(plan),
                  ),
                ),
              ],
            ),
          );  
        }).toList(),
    ],
  );
}

  Widget _kpiCard(
      String label, String value, IconData icon, Color bg, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xffe2e8f0))),
      child: Row(
        children: [
          Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: iconColor, size: 22)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff1e293b))),
                Text(label,
                    style: const TextStyle(
                        fontSize: 12, color: Color(0xff64748b))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // BUSINESSES TABLE
  // ==========================================
  Widget _buildBusinessTable() {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xffe2e8f0))),
      child: LayoutBuilder(builder: (context, c) {
        final table = Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
                color: Color(0xfff8fafc),
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                border: Border(bottom: BorderSide(color: Color(0xffe2e8f0)))),
            child: const Row(
              children: [
                Expanded(
                    flex: 3,
                    child: Text('BUSINESS',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xff64748b)))),
                Expanded(
                    flex: 2,
                    child: Text('PHONE',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xff64748b)))),
                Expanded(
                    flex: 2,
                    child: Text('PLAN',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xff64748b)))),
                Expanded(
                    flex: 2,
                    child: Text('STATUS',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xff64748b)))),
                SizedBox(
                    width: 90,
                    child: Text('ACTIONS',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xff64748b)))),
              ],
            ),
          ),
          ..._businesses.map((b) {
            final status = (b['SubscriptionStatus'] ?? '').toString();
            final isActive = status.toLowerCase() == 'active' ||
                status.toLowerCase() == 'permanent';
            return Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xfff1f5f9)))),
              child: Row(
                children: [
                  Expanded(
                      flex: 3,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b['BusinessName'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xff1e293b))),
                            Text(b['OwnerEmail'] ?? '',
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xff94a3b8))),
                          ])),
                  Expanded(
                      flex: 2,
                      child: Text(b['Phone'] ?? '—',
                          style: const TextStyle(color: Color(0xff475569)))),
                  Expanded(
                      flex: 2,
                      child: Text(b['PlanName'] ?? '—',
                          style: const TextStyle(color: Color(0xff475569)))),
                  Expanded(
                      flex: 2,
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: isActive
                                  ? const Color(0xffdcfce7)
                                  : const Color(0xfffef3c7),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(isActive ? 'Active' : 'Trial',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isActive
                                      ? const Color(0xff15803d)
                                      : const Color(0xffb45309))))),
                  SizedBox(
                      width: 90,
                      child: PopupMenuButton<String>(
                        child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                                border:
                                    Border.all(color: const Color(0xffe2e8f0)),
                                borderRadius: BorderRadius.circular(6)),
                            child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Actions',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xff475569))),
                                  Icon(Icons.arrow_drop_down,
                                      size: 16, color: Color(0xff475569))
                                ])),
                        onSelected: (a) async {
                          if (a == 'edit') {
                            final result = await Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) =>
                                        EditBusinessPage(businessData: b)));
                            if (result == true) _loadBusinesses();
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [
                                Icon(Icons.edit, size: 16),
                                SizedBox(width: 8),
                                Text('Edit')
                              ]))
                        ],
                      )),
                ],
              ),
            );
          }).toList(),
        ],
        );
        return c.maxWidth >= 760
            ? table
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: 760, child: table),
              );
      }),
    );
  }

  // ==========================================
  // FEATURES
  // ==========================================
  Widget _buildFeatures() {
    if (_businesses.isEmpty) {
      return const Center(child: Text('No businesses yet'));
    }

    if (_selectedFeatureBusinessId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadFeaturesForBusiness(_businesses[0]['BusinessID']);
      });
      return const Center(child: CircularProgressIndicator());
    }

    final enabledCount = _featureState.values.where((v) => v == 'on').length;
    final totalCount = _featureState.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Business dropdown + Enable all / Disable all
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xffe2e8f0))),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              const Text('Business',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: Color(0xff475569))),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _selectedFeatureBusinessId,
                  decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      isDense: true),
                  items: _businesses
                      .map((b) => DropdownMenuItem(
                          value: b['BusinessID'].toString(),
                          child: Text(b['BusinessName']?.toString() ?? '')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) _loadFeaturesForBusiness(v);
                  },
                ),
              ),
              Text('$enabledCount of $totalCount enabled',
                  style: const TextStyle(color: Color(0xff64748b))),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    for (final k in _featureState.keys) {
                      _featureState[k] = 'on';
                    }
                  });
                },
                child: const Text('Enable all'),
              ),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    for (final k in _featureState.keys) {
                      _featureState[k] = 'off';
                    }
                  });
                },
                child: const Text('Disable all'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (_featureLoading)
          const Center(
              child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator()))
        else
          ..._menuTree.map((parent) {
            final parentTitle = parent['title'] as String;
            final children = (parent['children'] as List?) ?? [];

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category header
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8, left: 4),
                  child: Text(parentTitle.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff94a3b8),
                          letterSpacing: 1.2)),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xffe2e8f0))),
                  child: Column(
                    children: [
                      // Parent toggle
                      _featureRow(
                          parentTitle,
                          _featureState[parentTitle] ?? 'on',
                          (v) {
                        setState(() => _featureState[parentTitle] = v);
                      },
                          showDivider: children.isNotEmpty),
                      // Children toggles
                      ...children.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final child = entry.value;
                        final childTitle = child['title'] as String;
                        return _featureRow(
                            childTitle,
                            _featureState[childTitle] ?? 'on',
                            (v) {
                          setState(() => _featureState[childTitle] = v);
                        },
                            showDivider: idx < children.length - 1);
                      }).toList(),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
      ],
    );
  }
// ==========================================
// USERS
// ==========================================
Widget _buildUsers() {
  if (_businesses.isEmpty) {
    return const Center(child: Text('No businesses yet'));
  }

  if (_selectedUserBusinessId == null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsersForBusiness(_businesses[0]['BusinessID']);
    });
    return const Center(child: CircularProgressIndicator());
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Section header
      const Text(
        'Users',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xff1e293b)),
      ),
      const SizedBox(height: 4),
      Text(
        '${_businessUsers.length} users in selected business',
        style: const TextStyle(fontSize: 13, color: Color(0xff64748b)),
      ),
      const SizedBox(height: 16),

      // Business selector card
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xffe2e8f0)),
        ),
        child: Row(
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                value: _selectedUserBusinessId,
                decoration: InputDecoration(
                  labelText: 'Business',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  isDense: true,
                ),
                items: _businesses
                    .map((b) => DropdownMenuItem(
                          value: b['BusinessID'].toString(),
                          child: Text(b['BusinessName']?.toString() ?? ''),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) _loadUsersForBusiness(v);
                },
              ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // Users list
      if (_usersLoading)
        const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
      else if (_businessUsers.isEmpty)
        const Center(child: Padding(padding: EdgeInsets.all(40), child: Text('No users in this business')))
      else
        ..._businessUsers.map((u) {
          final name = u['name']?.toString() ?? '';
          final email = u['email']?.toString() ?? '';
          final roleName = (u['role_name']?.toString() ?? 'STAFF').toUpperCase();
          final isActive = u['is_active'] == 1 || u['is_active'] == true;
          final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?';
          final mobile = Responsive.isMobile(context);
          final roleBadge = Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xfff1f5f9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              roleName,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xff475569), letterSpacing: 0.5),
            ),
          );

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.symmetric(horizontal: mobile ? 10 : 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xffe2e8f0)),
            ),
            child: Row(
              children: [
                // Avatar
                if (!mobile) ...[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xffdbeafe),
                  child: Text(
                    initial,
                    style: const TextStyle(color: Color(0xff2563eb), fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 14),
                ],

                // Name + email
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xff1e293b))),
                      Text(email, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xff64748b))),
                      if (mobile) ...[
                        const SizedBox(height: 4),
                        roleBadge,
                      ],
                    ],
                  ),
                ),

                // Role badge
                if (!mobile) ...[
                roleBadge,
                const SizedBox(width: 10),
                ],
                  Tooltip(
                  message: 'Edit credentials',
                  child: IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xff6366f1)),
                    onPressed: () => _editUser(u),
                  ),
                ),

                // Reset password button
                Tooltip(
                  message: 'Reset password',
                  child: IconButton(
                    icon: const Icon(Icons.key_outlined, size: 18, color: Color(0xff64748b)),
                    onPressed: () => _resetUserPassword(u),
                  ),
                ),

                // Active toggle
                Switch(
                  value: isActive,
                  activeColor: const Color(0xff3b82f6),
                  onChanged: (_) => _toggleUserActive(u),
                ),
              ],
            ),
          );
        }).toList(),
    ],
  );
}

  Widget _featureRow(
    String title,
    String state,
    ValueChanged<String> onChanged, {
    bool showDivider = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
          border: showDivider
              ? const Border(bottom: BorderSide(color: Color(0xfff1f5f9)))
              : null),
      child: Row(
        children: [
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Color(0xff1e293b)))),
          Switch(
            value: state == 'on',
            activeColor: const Color(0xff3b82f6),
            onChanged: (v) => onChanged(v ? 'on' : 'off'),
          ),
        ],
      ),
    );
  }
}