import 'package:flutter/material.dart';
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/models/user.dart';
import 'package:pos_flutter_app/pages/sale_page.dart';
import 'package:pos_flutter_app/pages/purchase_form_page.dart';
import 'package:pos_flutter_app/pages/vouchers_page.dart';
import 'package:pos_flutter_app/pages/accounts_page.dart';
import 'package:pos_flutter_app/pages/reports_page.dart';
import 'package:pos_flutter_app/pages/management_page.dart';
import 'package:pos_flutter_app/services/api_service.dart';
import 'package:pos_flutter_app/pages/manage_roles_page.dart';
import 'package:pos_flutter_app/pages/manage_staff_page.dart';


class AppDrawer extends StatefulWidget {
  final MenuSection? selectedSection;
  final Function(MenuSection) onSectionSelected;
  final VoidCallback? onDashboardSelected;
  final User? user;
  final VoidCallback? onLogoff;
  final bool pinned;
  final SaleWindowMode selectedSaleMode;
  final ValueChanged<SaleWindowMode>? onSaleModeSelected;
  final PurchaseFormMode selectedPurchaseMode;
  final ValueChanged<PurchaseFormMode>? onPurchaseModeSelected;
  final VoucherSubmenu selectedVoucherSubmenu;
  final ValueChanged<VoucherSubmenu>? onVoucherSubmenuSelected;
  final AccountsSubmenu selectedAccountsSubmenu;
  final ValueChanged<AccountsSubmenu>? onAccountsSubmenuSelected;
  final ReportSubmenu selectedReportsSubmenu;
  final ValueChanged<ReportSubmenu>? onReportsSubmenuSelected;
  final ManagementSubmenu selectedManagementSubmenu;
  final ValueChanged<ManagementSubmenu>? onManagementSubmenuSelected;

  const AppDrawer({
    super.key,
    required this.selectedSection,
    required this.onSectionSelected,
    this.onDashboardSelected,
    this.user,
    this.onLogoff,
    this.pinned = false,
    this.selectedSaleMode = SaleWindowMode.newSale,
    this.onSaleModeSelected,
    this.selectedPurchaseMode = PurchaseFormMode.newPurchase,
    this.onPurchaseModeSelected,
    this.selectedVoucherSubmenu = VoucherSubmenu.cashReceipt,
    this.onVoucherSubmenuSelected,
    this.selectedAccountsSubmenu = AccountsSubmenu.addAccount,
    this.onAccountsSubmenuSelected,
    this.selectedReportsSubmenu = ReportSubmenu.dayBook,
    this.onReportsSubmenuSelected,
    this.selectedManagementSubmenu = ManagementSubmenu.user,
    this.onManagementSubmenuSelected,
  });

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  List _menuTree = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    try {
      final menus = await api.getMyMenus();
      if (!mounted) return;
      setState(() {
        _menuTree = menus;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  IconData _iconFor(String code) {
    switch (code) {
      case 'shopping_cart': return Icons.shopping_cart;
      case 'shopping_bag': return Icons.shopping_bag;
      case 'account_balance_wallet': return Icons.account_balance_wallet;
      case 'receipt': return Icons.receipt;
      case 'bar_chart': return Icons.bar_chart;
      case 'admin_panel_settings': return Icons.admin_panel_settings;
      case 'settings': return Icons.settings;
      case 'swap_horiz': return Icons.swap_horiz;
      case 'point_of_sale': return Icons.point_of_sale;
      case 'assignment_return': return Icons.assignment_return;
      case 'description': return Icons.description_outlined;
      case 'history': return Icons.history;
      case 'receipt_long': return Icons.receipt_long_outlined;
      case 'add_shopping_cart': return Icons.add_shopping_cart_outlined;
      case 'person_add': return Icons.person_add_outlined;
      case 'people': return Icons.people_outline;
      case 'account_balance': return Icons.account_balance_outlined;
      case 'location_city': return Icons.location_city_outlined;
      case 'payments': return Icons.payments_outlined;
      case 'note_alt': return Icons.note_alt_outlined;
      case 'list_alt': return Icons.list_alt_outlined;
      case 'menu_book': return Icons.menu_book_outlined;
      case 'trending_up': return Icons.trending_up;
      case 'inventory_2': return Icons.inventory_2_outlined;
      case 'pie_chart': return Icons.pie_chart;
      case 'assessment': return Icons.assessment_outlined;
      case 'people_alt': return Icons.people_alt_outlined;
      case 'security': return Icons.security;
      case 'account_tree': return Icons.account_tree_outlined;
      case 'business': return Icons.business_outlined;
      case 'store': return Icons.store_outlined;
      default: return Icons.circle_outlined;
    }
  }

  void _onMenuTap(Map<String, dynamic> menu) {
    final permissionCode = menu['permission_code'] as String;

    switch (permissionCode) {
      case 'sale_new':
        widget.onSaleModeSelected?.call(SaleWindowMode.newSale);
        widget.onSectionSelected(MenuSection.sale);
        break;
      case 'sale_return':
        widget.onSaleModeSelected?.call(SaleWindowMode.saleReturn);
        widget.onSectionSelected(MenuSection.sale);
        break;
      case 'sale_quotation':
        widget.onSaleModeSelected?.call(SaleWindowMode.quotation);
        widget.onSectionSelected(MenuSection.sale);
        break;
      case 'sale_history':
        widget.onSaleModeSelected?.call(SaleWindowMode.history);
        widget.onSectionSelected(MenuSection.sale);
        break;
      case 'sale_invoices':
        widget.onSaleModeSelected?.call(SaleWindowMode.invoices);
        widget.onSectionSelected(MenuSection.sale);
        break;
      case 'purchase_new':
        widget.onPurchaseModeSelected?.call(PurchaseFormMode.newPurchase);
        widget.onSectionSelected(MenuSection.purchase);
        break;
      case 'purchase_return':
        widget.onPurchaseModeSelected?.call(PurchaseFormMode.purchaseReturn);
        widget.onSectionSelected(MenuSection.purchase);
        break;
      case 'purchase_history':
        widget.onPurchaseModeSelected?.call(PurchaseFormMode.history);
        widget.onSectionSelected(MenuSection.purchase);
        break;
      case 'purchase_invoices':
        widget.onPurchaseModeSelected?.call(PurchaseFormMode.invoices);
        widget.onSectionSelected(MenuSection.purchase);
        break;
      case 'purchase_order':
        widget.onPurchaseModeSelected?.call(PurchaseFormMode.order);
        widget.onSectionSelected(MenuSection.purchase);
        break;
      case 'accounts_add':
        widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.addAccount);
        widget.onSectionSelected(MenuSection.accounts);
        break;
      case 'accounts_list':
        widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.accountList);
        widget.onSectionSelected(MenuSection.accounts);
        break;
      case 'accounts_ledger':
        widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.accountBalance);
        widget.onSectionSelected(MenuSection.accounts);
        break;
      case 'accounts_type':
        widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.accountType);
        widget.onSectionSelected(MenuSection.accounts);
        break;
      case 'accounts_cities':
        widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.cities);
        widget.onSectionSelected(MenuSection.accounts);
        break;
      case 'voucher_receipt':
        widget.onVoucherSubmenuSelected?.call(VoucherSubmenu.cashReceipt);
        widget.onSectionSelected(MenuSection.vouchers);
        break;
      case 'voucher_paid':
        widget.onVoucherSubmenuSelected?.call(VoucherSubmenu.cashPaid);
        widget.onSectionSelected(MenuSection.vouchers);
        break;
      case 'voucher_journal':
        widget.onVoucherSubmenuSelected?.call(VoucherSubmenu.journalVoucher);
        widget.onSectionSelected(MenuSection.vouchers);
        break;
      case 'voucher_list':
        widget.onVoucherSubmenuSelected?.call(VoucherSubmenu.voucherList);
        widget.onSectionSelected(MenuSection.vouchers);
        break;
      case 'report_daybook':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.dayBook);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_cashbook':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.cashBook);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_sale':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.saleReport);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_purchase':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.purchaseReport);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_voucher':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.voucherReport);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_stock':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.stockReport);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_sale_product':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.saleOfProduct);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_sale_ledger':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.saleLedger);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_product_statement':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.productStatement);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_purchase_ledger':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.purchaseLedger);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_purchase_product':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.purchaseOfProduct);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_profit':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.profitReport);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_profit_loss':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.profitAndLoss);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'report_balance_sheet':
        widget.onReportsSubmenuSelected?.call(ReportSubmenu.balanceSheet);
        widget.onSectionSelected(MenuSection.reports);
        break;
      case 'manage_staff':
        if (!widget.pinned) Navigator.of(context).pop();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManageStaffPage()));
        });
        break;
      case 'manage_roles':
        if (!widget.pinned) Navigator.of(context).pop();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManageRolesPage()));
        });
        break;
      case 'manage_branch':
        widget.onManagementSubmenuSelected?.call(ManagementSubmenu.branch);
        widget.onSectionSelected(MenuSection.management);
        break;
      case 'manage_product':
        widget.onManagementSubmenuSelected?.call(ManagementSubmenu.product);
        widget.onSectionSelected(MenuSection.management);
        break;
      case 'manage_business':
        widget.onManagementSubmenuSelected?.call(ManagementSubmenu.business);
        widget.onSectionSelected(MenuSection.management);
        break;
      case 'manage_store':
        widget.onManagementSubmenuSelected?.call(ManagementSubmenu.store);
        widget.onSectionSelected(MenuSection.management);
        break;
      case 'manage_account':
        widget.onManagementSubmenuSelected?.call(ManagementSubmenu.account);
        widget.onSectionSelected(MenuSection.management);
        break;
      case 'menu_settings':
        widget.onSectionSelected(MenuSection.settings);
        break;
      case 'menu_stock_transfer':
        widget.onSectionSelected(MenuSection.StockTransfer);
        break;
    }

    if (!widget.pinned) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Drawer(child: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Drawer(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40, color: Colors.red),
              const SizedBox(height: 8),
              const Text('Failed to load menu', style: TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  _loadMenu();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final content = Container(
      decoration: BoxDecoration(
  gradient: LinearGradient(
    colors: [
      Theme.of(context).primaryColor.withValues(alpha: 0.95),
      Theme.of(context).primaryColor.withValues(alpha: 0.75),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  ),
),

      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // LOGO
          Container(
            padding: const EdgeInsets.only(top: 40, bottom: 20, left: 16, right: 16),
            width: double.infinity,
            color: const Color(0xff0f172a),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 240),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Image.asset('assets/images/posplus_logo.png', fit: BoxFit.contain),
              ),
            ),
          ),

          // DASHBOARD
          Material(
            color: Colors.transparent,
            child: ListTile(
              leading: Icon(Icons.dashboard, color: widget.selectedSection == null ? Colors.white : const Color(0xffc7d2fe)),
              title: Text('Dashboard', style: TextStyle(color: widget.selectedSection == null ? Colors.white : const Color(0xffe2e8f0), fontWeight: widget.selectedSection == null ? FontWeight.bold : FontWeight.w600)),
              onTap: () {
                widget.onDashboardSelected?.call();
                if (!widget.pinned) Navigator.of(context).pop();
              },
            ),
          ),

          Divider(color: Colors.white.withValues(alpha: 0.14)),

          // DYNAMIC MENUS FROM DATABASE
          ..._menuTree.map<Widget>((menu) {
            final children = (menu['children'] as List?) ?? [];
            if (children.isEmpty) {
              return _buildSingleMenuTile(menu);
            }
            return _buildExpandingMenu(menu);
          }).toList(),

          Divider(color: Colors.white.withValues(alpha: 0.14)),

          // LOGOFF
          ListTile(
            leading: const Icon(Icons.logout, color: Color(0xfffca5a5)),
            title: const Text('Logoff', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            onTap: () {
              if (!widget.pinned) Navigator.of(context).pop();
              widget.onLogoff?.call();
            },
          ),
        ],
      ),
    );

    if (widget.pinned) {
      return Material(elevation: 1, child: content);
    }
    return Drawer(child: content);
  }

  Widget _buildSingleMenuTile(Map<String, dynamic> menu) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(_iconFor(menu['icon_code']), color: const Color(0xffc7d2fe)),
          title: Text(menu['title'], style: const TextStyle(color: Color(0xffe2e8f0), fontWeight: FontWeight.normal)),
          trailing: const Icon(Icons.chevron_right, color: Color(0xffc7d2fe)),
          onTap: () => _onMenuTap(menu),
        ),
      ),
    );
  }

  Widget _buildExpandingMenu(Map<String, dynamic> menu) {
    final children = (menu['children'] as List?) ?? [];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          leading: Icon(_iconFor(menu['icon_code']), color: const Color(0xffc7d2fe)),
          title: Text(menu['title'], style: const TextStyle(color: Color(0xffe2e8f0))),
          iconColor: const Color(0xffc7d2fe),
          collapsedIconColor: const Color(0xffc7d2fe),
          childrenPadding: const EdgeInsets.only(left: 12, right: 8, bottom: 6),
          children: children.map<Widget>((child) {
            return Material(
              color: Colors.transparent,
              child: ListTile(
                dense: true,
                visualDensity: const VisualDensity(vertical: -2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.only(left: 16, right: 8),
                leading: Icon(_iconFor(child['icon_code']), size: 18, color: const Color(0xff93c5fd)),
                title: Text(child['title'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xffdbeafe))),
                onTap: () => _onMenuTap(child),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}