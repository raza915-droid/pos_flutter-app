import 'package:pos_flutter_app/services/business_date_service.dart'; 
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/models/user.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/services/auth_service.dart';
import 'package:pos_flutter_app/widgets/app_drawer.dart';
import 'package:pos_flutter_app/widgets/user_profile_menu.dart';
import 'login_page.dart';
import 'sale_page.dart';
import 'sale_return_page.dart';
import 'quotation_page.dart';
import 'purchase_page.dart';
import 'purchase_form_page.dart';
import 'vouchers_page.dart';
import 'accounts_page.dart';
import 'reports_page.dart';
import 'management_page.dart';
import 'settings_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  MenuSection? _selectedSection;
  SaleWindowMode _selectedSaleMode = SaleWindowMode.newSale;
  PurchaseFormMode _selectedPurchaseMode = PurchaseFormMode.newPurchase;
  VoucherSubmenu _selectedVoucherSubmenu = VoucherSubmenu.cashReceipt;
  AccountsSubmenu _selectedAccountsSubmenu = AccountsSubmenu.addAccount;
  ReportSubmenu _selectedReportsSubmenu = ReportSubmenu.dayBook;
  ManagementSubmenu _selectedManagementSubmenu = ManagementSubmenu.user;
  
  final _authService = AuthService();
  final _apiClient = ApiClient();
  bool _loggingOff = false;

  // Dashboard Data State
  bool _isLoading = true;
  Map<String, dynamic> _metrics = {};
  
  List<dynamic> _topCustomersSale = [];
  List<dynamic> _topCustomersRecovery = [];
  List<dynamic> _topProductsSale = [];

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiClient.get('/reports/dashboard-metrics');
      if (mounted) {
        setState(() {
          _metrics = data;
          _topCustomersSale = data['topCustomersSale'] ?? [];
          _topCustomersRecovery = data['topCustomersRecovery'] ?? [];
          _topProductsSale = data['topProductsSale'] ?? [];
        });
      }
    } catch (e) {
      debugPrint('Failed to load dashboard: $e');
      if (mounted) {
        setState(() {
          _metrics = {
            'todaySales': 0, 'monthSales': 0,
            'todayRecovery': 0, 'monthRecovery': 0,
            'customerBal': 0, 'supplierBal': 0,
            'cashBal': 0, 'bankBal': 0,
            'expenseBal': 0,
          };
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logoff() async {
    if (_loggingOff) return;
    setState(() => _loggingOff = true);
    try {
      await _authService.logout(); 
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    } on StateError catch (e) {
      debugPrint('Logoff error: $e');
    }
  }

  void _viewProfile(User user) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('User Profile'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: UserProfileAvatar(radius: 36)),
              const SizedBox(height: 20),
              SelectableText('Name: ${user.username}'),
              const SizedBox(height: 8),
              SelectableText('Email: ${user.email}'),
              const SizedBox(height: 8),
              Text('Role: ${user.roleDisplayName}'),
              const SizedBox(height: 8),
              Text('Status: ${user.isActive ? 'Active' : 'Inactive'}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final isWideLayout = MediaQuery.of(context).size.width >= 1100;
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final content = _selectedSection == null
        ? _buildHomePage(user)
        : _buildSectionPage(_selectedSection!);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: isMobile ? 60 : 70,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff0f8f83), Color(0xff2563eb), Color(0xff7c3aed)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _authService.businessData?['BusinessName'] ?? 'My Business',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isMobile) ...[
                  Flexible(
                    child: Text(
                      '${_authService.businessData?['Address'] ?? 'Address'} • ${_authService.businessData?['Phone'] ?? 'Phone'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_today, size: 11, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        BusinessDateService.formattedDate,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          UserProfileMenu(
            user: user,
            loggingOff: _loggingOff,
            onLogoff: _logoff,
            onViewProfile: () {
              if (user != null) _viewProfile(user);
            },
          ),
          SizedBox(width: isMobile ? 4 : 16),
        ],
      ),

      drawer: isWideLayout
          ? null
          : ListenableBuilder(
              listenable: AuthService(),
              builder: (context, _) {
                final currentUser = AuthService().currentUser;
                if (currentUser == null) {
                  return const Drawer(child: Center(child: CircularProgressIndicator()));
                }
                return AppDrawer(
                  key: ValueKey('drawer_${currentUser.email}_${currentUser.permissions.length}'),
                  selectedSection: _selectedSection,
                  onSectionSelected: (section) => setState(() => _selectedSection = section),
                  onDashboardSelected: () => setState(() => _selectedSection = null),
                  user: currentUser,
                  onLogoff: _logoff,
                  selectedSaleMode: _selectedSaleMode,
                  onSaleModeSelected: (mode) => setState(() { _selectedSaleMode = mode; _selectedSection = MenuSection.sale; }),
                  selectedPurchaseMode: _selectedPurchaseMode,
                  onPurchaseModeSelected: (mode) => setState(() { _selectedPurchaseMode = mode; _selectedSection = MenuSection.purchase; }),
                  selectedVoucherSubmenu: _selectedVoucherSubmenu,
                  onVoucherSubmenuSelected: (submenu) => setState(() { _selectedVoucherSubmenu = submenu; _selectedSection = MenuSection.vouchers; }),
                  selectedAccountsSubmenu: _selectedAccountsSubmenu,
                  onAccountsSubmenuSelected: (submenu) => setState(() { _selectedAccountsSubmenu = submenu; _selectedSection = MenuSection.accounts; }),
                  selectedReportsSubmenu: _selectedReportsSubmenu,
                  onReportsSubmenuSelected: (submenu) => setState(() { _selectedReportsSubmenu = submenu; _selectedSection = MenuSection.reports; }),
                  selectedManagementSubmenu: _selectedManagementSubmenu,
                  onManagementSubmenuSelected: (submenu) => setState(() { _selectedManagementSubmenu = submenu; _selectedSection = MenuSection.management; }),
                );
              },
            ),

      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xffeef6ff), Color(0xfff8fbff), Color(0xffeefaf7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: isWideLayout
            ? Row(
                children: [
                  SizedBox(
                    width: 290,
                    // 👈 DESKTOP SIDEBAR (with Key for rebuild)
                    child: ListenableBuilder(
                      listenable: AuthService(),
                      builder: (context, _) {
                        final currentUser = AuthService().currentUser;
                        if (currentUser == null) return const SizedBox.shrink();
                        
                        return AppDrawer(
                          key: ValueKey('sidebar_${currentUser.email}_${currentUser.permissions.length}'),
                          selectedSection: _selectedSection,
                          onSectionSelected: (section) => setState(() => _selectedSection = section),
                          onDashboardSelected: () => setState(() => _selectedSection = null),
                          user: currentUser,
                          onLogoff: _logoff,
                          pinned: true,
                          selectedSaleMode: _selectedSaleMode,
                          onSaleModeSelected: (mode) => setState(() { _selectedSaleMode = mode; _selectedSection = MenuSection.sale; }),
                          selectedPurchaseMode: _selectedPurchaseMode,
                          onPurchaseModeSelected: (mode) => setState(() { _selectedPurchaseMode = mode; _selectedSection = MenuSection.purchase; }),
                          selectedVoucherSubmenu: _selectedVoucherSubmenu,
                          onVoucherSubmenuSelected: (submenu) => setState(() { _selectedVoucherSubmenu = submenu; _selectedSection = MenuSection.vouchers; }),
                          selectedAccountsSubmenu: _selectedAccountsSubmenu,
                          onAccountsSubmenuSelected: (submenu) => setState(() { _selectedAccountsSubmenu = submenu; _selectedSection = MenuSection.accounts; }),
                          selectedReportsSubmenu: _selectedReportsSubmenu,
                          onReportsSubmenuSelected: (submenu) => setState(() { _selectedReportsSubmenu = submenu; _selectedSection = MenuSection.reports; }),
                          selectedManagementSubmenu: _selectedManagementSubmenu,
                          onManagementSubmenuSelected: (submenu) => setState(() { _selectedManagementSubmenu = submenu; _selectedSection = MenuSection.management; }),
                        );
                      },
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
    );
  }


  Widget _buildHomePage(User user) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 1000
          ? _buildHomePageWide(user)
          : _buildHomePageCompact(constraints.maxWidth),
    );
  }

  Widget _buildHomePageCompact(double width) {
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    final isPhone = width < 600;
    final pad = isPhone ? 12.0 : 16.0;
    const gap = 12.0;
    final balanceColumns = width >= 850
        ? 3
        : width >= 650
            ? 2
            : 1;
    final balanceTileWidth =
        (width - (pad * 2) - (gap * (balanceColumns - 1))) / balanceColumns;

    final metricCards = <Widget>[
      _buildMetricCard(
        title: 'NET SALES',
        mainValue: currencyFormat.format(_metrics['monthSales'] ?? 0),
        todayValue: currencyFormat.format(_metrics['todaySales'] ?? 0),
        color: const Color(0xff0f8f83),
      ),
      _buildMetricCard(
        title: 'RECOVERY',
        mainValue: currencyFormat.format(_metrics['monthRecovery'] ?? 0),
        todayValue: currencyFormat.format(_metrics['todayRecovery'] ?? 0),
        color: const Color(0xff2563eb),
      ),
      _buildMetricCard(
        title: 'CASH IN HAND',
        mainValue: currencyFormat.format(_metrics['cashBal'] ?? 0),
        color: const Color(0xff10b981),
      ),
      _buildMetricCard(
        title: 'CASH IN BANK',
        mainValue: currencyFormat.format(_metrics['bankBal'] ?? 0),
        color: const Color(0xff3b82f6),
      ),
    ];

    final metricRows = <Widget>[];
    final perRow = isPhone ? 1 : 2;
    for (var i = 0; i < metricCards.length; i += perRow) {
      final rowCards = metricCards.sublist(i, i + perRow);
      metricRows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < rowCards.length; j++) ...[
                if (j > 0) const SizedBox(width: gap),
                rowCards[j],
              ],
            ],
          ),
        ),
      );
      metricRows.add(const SizedBox(height: gap));
    }

    final customerTile = _buildBalanceTile('Customer Balance', _metrics['customerBal'], Icons.people, const Color(0xfff59e0b));
    final supplierTile = _buildBalanceTile('Supplier Balance', _metrics['supplierBal'], Icons.local_shipping, const Color(0xffe11d48));
    final expenseTile = _buildBalanceTile('Expenses', _metrics['expenseBal'], Icons.money_off, const Color(0xffef4444));

    return SingleChildScrollView(
      padding: EdgeInsets.all(pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Sales Dashboard', style: TextStyle(fontSize: isPhone ? 22 : 26, fontWeight: FontWeight.bold, color: const Color(0xff1e293b))),
                  const SizedBox(height: 4),
                  Text(
                    'Last 30 days · ${DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 30)))} → ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _fetchDashboardData,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xff7c3aed),
                  side: const BorderSide(color: Color(0xffe2e8f0)),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          SizedBox(height: pad),
          ...metricRows,
          _buildHorizontalBarChartCard(
            title: 'Top 10 Products by Sale',
            subtitle: 'Quantity sold · last 30 days',
            data: _topProductsSale,
            color: const Color(0xfff59e0b),
          ),
          const SizedBox(height: gap),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(width: balanceTileWidth, child: customerTile),
                SizedBox(width: balanceTileWidth, child: supplierTile),
                SizedBox(width: balanceTileWidth, child: expenseTile),
              ],
            ),
          const SizedBox(height: gap),
          _buildHorizontalBarChartCard(
            title: 'Top 10 Customers by Sale',
            subtitle: 'Net amount · last 30 days',
            data: _topCustomersSale,
            color: const Color(0xff0f8f83),
          ),
          const SizedBox(height: gap),
          _buildHorizontalBarChartCard(
            title: 'Top 10 Customers by Recovery',
            subtitle: 'Credit vouchers · last 30 days',
            data: _topCustomersRecovery,
            color: const Color(0xff2563eb),
          ),
        ],
      ),
    );
  }

  Widget _buildHomePageWide(User user) {
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sales Dashboard', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
                  const SizedBox(height: 4),
                  Text(
                    'Last 30 days · ${DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 30)))} → ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _fetchDashboardData,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Refresh'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xff7c3aed),
                  side: const BorderSide(color: Color(0xffe2e8f0)),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              )
            ],
          ),
          const SizedBox(height: 24),

          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMetricCard(
                  title: 'NET SALES',
                  mainValue: currencyFormat.format(_metrics['monthSales'] ?? 0),
                  todayValue: currencyFormat.format(_metrics['todaySales'] ?? 0),
                  color: const Color(0xff0f8f83),
                ),
                const SizedBox(width: 16),
                _buildMetricCard(
                  title: 'RECOVERY',
                  mainValue: currencyFormat.format(_metrics['monthRecovery'] ?? 0),
                  todayValue: currencyFormat.format(_metrics['todayRecovery'] ?? 0),
                  color: const Color(0xff2563eb),
                ),
                const SizedBox(width: 16),
                _buildMetricCard(
                  title: 'CASH IN HAND',
                  mainValue: currencyFormat.format(_metrics['cashBal'] ?? 0),
                  color: const Color(0xff10b981),
                ),
                const SizedBox(width: 16),
                _buildMetricCard(
                  title: 'CASH IN BANK',
                  mainValue: currencyFormat.format(_metrics['bankBal'] ?? 0),
                  color: const Color(0xff3b82f6),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: _buildHorizontalBarChartCard(
                    title: 'Top 10 Products by Sale',
                    subtitle: 'Quantity sold · last 30 days',
                    data: _topProductsSale,
                    color: const Color(0xfff59e0b),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      Expanded(
                        child: _buildBalanceTile(
                          'Customer Balance', 
                          _metrics['customerBal'], 
                          Icons.people, 
                          const Color(0xfff59e0b),
                          isExpanded: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: _buildBalanceTile(
                          'Supplier Balance', 
                          _metrics['supplierBal'], 
                          Icons.local_shipping, 
                          const Color(0xffe11d48),
                          isExpanded: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: _buildHorizontalBarChartCard(
                    title: 'Top 10 Customers by Sale',
                    subtitle: 'Net amount · last 30 days',
                    data: _topCustomersSale,
                    color: const Color(0xff0f8f83),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 3,
                  child: _buildHorizontalBarChartCard(
                    title: 'Top 10 Customers by Recovery',
                    subtitle: 'Credit vouchers · last 30 days',
                    data: _topCustomersRecovery,
                    color: const Color(0xff2563eb),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 2,
                  child: _buildBalanceTile(
                    'Expenses', 
                    _metrics['expenseBal'], 
                    Icons.money_off, 
                    const Color(0xffef4444),
                    isExpanded: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String mainValue,
    String? todayValue,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (todayValue != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Month', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Flexible(
                        child: Text(
                          mainValue,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Today', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Flexible(
                        child: Text(
                          todayValue,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  Text(
                    mainValue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ]
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceTile(String title, dynamic amount, IconData icon, Color color, {bool isExpanded = false}) {
    final currencyFormat = NumberFormat.currency(symbol: 'Rs. ', decimalDigits: 0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffe2e8f0)),
      ),
      child: Column(
        mainAxisAlignment: isExpanded ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xff475569)),
                ),
              ),
            ],
          ),
          if (!isExpanded) const SizedBox(height: 16),
          Text(
            currencyFormat.format(amount ?? 0),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalBarChartCard({
    required String title,
    required String subtitle,
    required List<dynamic> data,
    required Color color,
  }) {
    final currencyFormat = NumberFormat.currency(symbol: '', decimalDigits: 0);
    double maxVal = 1;
    for (var item in data) {
      double v = double.tryParse(item['value'].toString()) ?? 0;
      if (v > maxVal) maxVal = v;
    }

    final narrow = MediaQuery.sizeOf(context).width < 600;

    return Container(
      padding: EdgeInsets.all(narrow ? 16 : 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xffe2e8f0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xff1e293b))),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 24),
          
          if (data.isEmpty)
            const SizedBox(height: 150, child: Center(child: Text('No data available')))
          else
            Column(
              children: data.map((item) {
                final name = item['name']?.toString() ?? 'Unknown';
                final val = double.tryParse(item['value'].toString()) ?? 0;
                final percentage = val / maxVal;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16.0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: narrow ? 90 : 120,
                        child: Text(
                          name.length > 18 ? '${name.substring(0, 18)}...' : name,
                          textAlign: TextAlign.right,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: Color(0xff475569)),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Stack(
                          children: [
                            Container(
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              width: double.infinity,
                            ),
                            FractionallySizedBox(
                              widthFactor: percentage.clamp(0.05, 1.0), 
                              child: Container(
                                height: 28,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 10,
                              top: 5,
                              child: Text(
                                currencyFormat.format(val),
                                style: const TextStyle(
                                  fontSize: 13, 
                                  color: Colors.white, 
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionPage(MenuSection section) {
    switch (section) {
      case MenuSection.sale:
        if (_selectedSaleMode == SaleWindowMode.saleReturn) return const SaleReturnPage();
        if (_selectedSaleMode == SaleWindowMode.quotation) return const QuotationPage();
        return SalePage(initialMode: _selectedSaleMode, onModeChanged: (mode) => setState(() => _selectedSaleMode = mode));
      
      case MenuSection.purchase:
        return PurchasePage(initialMode: _selectedPurchaseMode, onModeChanged: (mode) => setState(() => _selectedPurchaseMode = mode));
      
      case MenuSection.vouchers:
        return VouchersPage(initialSubmenu: _selectedVoucherSubmenu, onSubmenuChanged: (submenu) => setState(() => _selectedVoucherSubmenu = submenu));
      
      case MenuSection.StockTransfer:
        return const Center(child: Text('Stock Transfer Page Coming Soon')); 
      
      case MenuSection.accounts:
        return AccountsPage(initialSubmenu: _selectedAccountsSubmenu, onSubmenuChanged: (submenu) => setState(() => _selectedAccountsSubmenu = submenu));
      
      case MenuSection.reports:
        if (_selectedReportsSubmenu == ReportSubmenu.saleReport) {
          return SalePage(initialMode: SaleWindowMode.history, includeSaleReturns: true, onModeChanged: (mode) => setState(() => _selectedSaleMode = mode));
        }
        if (_selectedReportsSubmenu == ReportSubmenu.purchaseReport) {
          return PurchasePage(initialMode: PurchaseFormMode.history, onModeChanged: (mode) => setState(() => _selectedPurchaseMode = mode));
        }
        if (_selectedReportsSubmenu == ReportSubmenu.voucherReport) {
          return VouchersPage(initialSubmenu: VoucherSubmenu.voucherList, onSubmenuChanged: (submenu) => setState(() => _selectedVoucherSubmenu = submenu));
        }
        return ReportsPage(initialSubmenu: _selectedReportsSubmenu, onSubmenuChanged: (submenu) => setState(() => _selectedReportsSubmenu = submenu));
      
      case MenuSection.management:
        return ManagementPage(initialSubmenu: _selectedManagementSubmenu, onSubmenuChanged: (submenu) => setState(() => _selectedManagementSubmenu = submenu));
      
      case MenuSection.settings:
        return const SettingsPage();
    }
  }
}