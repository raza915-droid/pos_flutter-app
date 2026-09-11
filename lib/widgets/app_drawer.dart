import 'package:flutter/material.dart';
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/models/user.dart';
import 'package:pos_flutter_app/pages/sale_page.dart';
import 'package:pos_flutter_app/pages/accounts_page.dart';
import 'package:pos_flutter_app/pages/management_page.dart';
import 'package:pos_flutter_app/pages/purchase_form_page.dart';
import 'package:pos_flutter_app/pages/reports_page.dart';
import 'package:pos_flutter_app/pages/vouchers_page.dart';

class AppDrawer extends StatefulWidget {
  final MenuSection? selectedSection;
  final Function(MenuSection) onSectionSelected;
  final User? user;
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
    Key? key,
    required this.selectedSection,
    required this.onSectionSelected,
    this.user,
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
  }) : super(key: key);

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  late bool _saleExpanded;
  late bool _purchaseExpanded;
  late bool _accountsExpanded;
  late bool _vouchersExpanded;
  late bool _reportsExpanded;
  late bool _managementExpanded;

  @override
  void initState() {
    super.initState();
    _saleExpanded = widget.selectedSection == MenuSection.sale;
    _purchaseExpanded = widget.selectedSection == MenuSection.purchase;
    _accountsExpanded = widget.selectedSection == MenuSection.accounts;
    _vouchersExpanded = widget.selectedSection == MenuSection.vouchers;
    _reportsExpanded = widget.selectedSection == MenuSection.reports;
    _managementExpanded = widget.selectedSection == MenuSection.management;
  }

  @override
  void didUpdateWidget(covariant AppDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSection != widget.selectedSection) {
      if (widget.selectedSection == MenuSection.sale) {
        _saleExpanded = true;
      }
      if (widget.selectedSection == MenuSection.purchase) {
        _purchaseExpanded = true;
      }
      if (widget.selectedSection == MenuSection.accounts) {
        _accountsExpanded = true;
      }
      if (widget.selectedSection == MenuSection.vouchers) {
        _vouchersExpanded = true;
      }
      if (widget.selectedSection == MenuSection.reports) {
        _reportsExpanded = true;
      }
      if (widget.selectedSection == MenuSection.management) {
        _managementExpanded = true;
      }
    }
  }

  bool _canAccessSection(MenuSection section) {
    if (widget.user == null) return false;

    switch (section) {
      case MenuSection.sale:
        return widget.user!.canProcessTransactions;
      case MenuSection.purchase:
        return widget.user!.canProcessTransactions;
      case MenuSection.vouchers:
        return widget.user!.canProcessTransactions;
      case MenuSection.accounts:
        return widget.user!.canViewReports;
      case MenuSection.reports:
        return widget.user!.canViewReports;
      case MenuSection.management:
        return widget.user!.canManageBranches;
      case MenuSection.settings:
        return true; // Everyone can access settings
    }
  }

  void _selectSection(BuildContext context, MenuSection section) {
    widget.onSectionSelected(section);
    if (!widget.pinned) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff0f172a), Color(0xff16243e), Color(0xff1d3557)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xff14b8a6),
                  const Color(0xff0f8f83),
                  const Color(0xff2563eb),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 14,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Text(
                      (widget.user?.username ?? 'U').toUpperCase()[0],
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff0f8f83),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.user?.username ?? 'User',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  widget.user?.roleDisplayName ?? 'Guest',
                  style: const TextStyle(
                    color: Color(0xffd5f5f1),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          for (final section in [
            MenuSection.sale,
            MenuSection.purchase,
            MenuSection.accounts,
            MenuSection.vouchers,
            MenuSection.reports,
            MenuSection.management,
            MenuSection.settings,
          ])
            if (_canAccessSection(section))
              section == MenuSection.sale
                ? _buildSaleMenu(context)
                : section == MenuSection.purchase
                  ? _buildPurchaseMenu(context)
                  : section == MenuSection.accounts
                      ? _buildAccountsMenu(context)
                    : section == MenuSection.vouchers
                      ? _buildVouchersMenu(context)
                  : section == MenuSection.reports
                      ? _buildReportsMenu(context)
                  : section == MenuSection.management
                      ? _buildManagementMenu(context)
                      : _buildMenuItemTile(
                          context,
                          section,
                          widget.selectedSection == section,
                        ),
          Divider(color: Colors.white.withValues(alpha: 0.14)),
          ListTile(
            leading: const Icon(Icons.logout, color: Color(0xfffca5a5)),
            title: const Text(
              'Logout',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () {
              if (!widget.pinned) {
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
    );

    if (widget.pinned) {
      return Material(
        elevation: 1,
        child: content,
      );
    }

    return Drawer(
      child: content,
    );
  }

  Widget _buildMenuItemTile(
    BuildContext context,
    MenuSection section,
    bool isSelected,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? section.color.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: isSelected
            ? Border.all(color: section.color.withValues(alpha: 0.45))
            : null,
      ),
      child: ListTile(
        leading: Icon(
          section.icon,
          color: isSelected ? Colors.white : const Color(0xffc7d2fe),
        ),
        title: Text(
          section.title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xffe2e8f0),
          ),
        ),
        trailing: isSelected
            ? const Icon(Icons.chevron_right, color: Colors.white)
            : null,
        selected: isSelected,
        onTap: () {
          _selectSection(context, section);
        },
      ),
    );
  }

  Widget _buildSaleMenu(BuildContext context) {
    final isSelected = widget.selectedSection == MenuSection.sale;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? MenuSection.sale.color.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        initiallyExpanded: _saleExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _saleExpanded = expanded;
          });
        },
        leading: Icon(
          MenuSection.sale.icon,
          color: isSelected ? Colors.white : const Color(0xffc7d2fe),
        ),
        title: Text(
          MenuSection.sale.title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xffe2e8f0),
          ),
        ),
        iconColor: isSelected ? Colors.white : const Color(0xffc7d2fe),
        collapsedIconColor: const Color(0xffc7d2fe),
        childrenPadding: const EdgeInsets.only(left: 12, right: 8, bottom: 6),
        children: [
          _buildSubmenuItem(
            label: 'New Sale',
            icon: Icons.point_of_sale,
            selected:
                widget.selectedSaleMode == SaleWindowMode.newSale && isSelected,
            onTap: () {
              widget.onSaleModeSelected?.call(SaleWindowMode.newSale);
              _selectSection(context, MenuSection.sale);
            },
          ),
          _buildSubmenuItem(
            label: 'Sale Return',
            icon: Icons.assignment_return,
            selected: widget.selectedSaleMode == SaleWindowMode.saleReturn &&
                isSelected,
            onTap: () {
              widget.onSaleModeSelected?.call(SaleWindowMode.saleReturn);
              _selectSection(context, MenuSection.sale);
            },
          ),
          _buildSubmenuItem(
            label: 'New Quotation',
            icon: Icons.description_outlined,
            selected: widget.selectedSaleMode == SaleWindowMode.quotation &&
                isSelected,
            onTap: () {
              widget.onSaleModeSelected?.call(SaleWindowMode.quotation);
              _selectSection(context, MenuSection.sale);
            },
          ),
          _buildSubmenuItem(
            label: 'Sale History',
            icon: Icons.history,
            selected:
                widget.selectedSaleMode == SaleWindowMode.history && isSelected,
            onTap: () {
              widget.onSaleModeSelected?.call(SaleWindowMode.history);
              _selectSection(context, MenuSection.sale);
            },
          ),
          _buildSubmenuItem(
            label: 'Sale Invoices',
            icon: Icons.receipt_long_outlined,
            selected: widget.selectedSaleMode == SaleWindowMode.invoices &&
                isSelected,
            onTap: () {
              widget.onSaleModeSelected?.call(SaleWindowMode.invoices);
              _selectSection(context, MenuSection.sale);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPurchaseMenu(BuildContext context) {
    final isSelected = widget.selectedSection == MenuSection.purchase;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? MenuSection.purchase.color.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        initiallyExpanded: _purchaseExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _purchaseExpanded = expanded;
          });
        },
        leading: Icon(
          MenuSection.purchase.icon,
          color: isSelected ? Colors.white : const Color(0xffc7d2fe),
        ),
        title: Text(
          MenuSection.purchase.title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xffe2e8f0),
          ),
        ),
        iconColor: isSelected ? Colors.white : const Color(0xffc7d2fe),
        collapsedIconColor: const Color(0xffc7d2fe),
        childrenPadding: const EdgeInsets.only(left: 12, right: 8, bottom: 6),
        children: [
          _buildSubmenuItem(
            label: 'New Purchase',
            icon: Icons.add_shopping_cart_outlined,
            selected:
                widget.selectedPurchaseMode == PurchaseFormMode.newPurchase &&
                    isSelected,
            onTap: () {
              widget.onPurchaseModeSelected?.call(PurchaseFormMode.newPurchase);
              _selectSection(context, MenuSection.purchase);
            },
          ),
          _buildSubmenuItem(
            label: 'Purchase Return',
            icon: Icons.assignment_return_outlined,
            selected: widget.selectedPurchaseMode ==
                    PurchaseFormMode.purchaseReturn &&
                isSelected,
            onTap: () {
              widget.onPurchaseModeSelected?.call(
                PurchaseFormMode.purchaseReturn,
              );
              _selectSection(context, MenuSection.purchase);
            },
          ),
          _buildSubmenuItem(
            label: 'Purchase History',
            icon: Icons.history,
            selected: widget.selectedPurchaseMode == PurchaseFormMode.history &&
                isSelected,
            onTap: () {
              widget.onPurchaseModeSelected?.call(PurchaseFormMode.history);
              _selectSection(context, MenuSection.purchase);
            },
          ),
          _buildSubmenuItem(
            label: 'Purchase Invoices',
            icon: Icons.receipt_long_outlined,
            selected:
                widget.selectedPurchaseMode == PurchaseFormMode.invoices &&
                    isSelected,
            onTap: () {
              widget.onPurchaseModeSelected?.call(PurchaseFormMode.invoices);
              _selectSection(context, MenuSection.purchase);
            },
          ),
          _buildSubmenuItem(
            label: 'Purchase Order',
            icon: Icons.description_outlined,
            selected: widget.selectedPurchaseMode == PurchaseFormMode.order &&
                isSelected,
            onTap: () {
              widget.onPurchaseModeSelected?.call(PurchaseFormMode.order);
              _selectSection(context, MenuSection.purchase);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAccountsMenu(BuildContext context) {
    final isSelected = widget.selectedSection == MenuSection.accounts;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? MenuSection.accounts.color.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        initiallyExpanded: _accountsExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _accountsExpanded = expanded;
          });
        },
        leading: Icon(
          MenuSection.accounts.icon,
          color: isSelected ? Colors.white : const Color(0xffc7d2fe),
        ),
        title: Text(
          MenuSection.accounts.title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xffe2e8f0),
          ),
        ),
        iconColor: isSelected ? Colors.white : const Color(0xffc7d2fe),
        collapsedIconColor: const Color(0xffc7d2fe),
        childrenPadding: const EdgeInsets.only(left: 12, right: 8, bottom: 6),
        children: [
          _buildSubmenuItem(
            label: 'Add Account',
            icon: Icons.person_add_outlined,
            selected: isSelected &&
                widget.selectedAccountsSubmenu == AccountsSubmenu.addAccount,
            onTap: () {
              widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.addAccount);
              _selectSection(context, MenuSection.accounts);
            },
          ),
          _buildSubmenuItem(
            label: 'Account List',
            icon: Icons.people_outline,
            selected: isSelected &&
                widget.selectedAccountsSubmenu == AccountsSubmenu.accountList,
            onTap: () {
              widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.accountList);
              _selectSection(context, MenuSection.accounts);
            },
          ),
          _buildSubmenuItem(
            label: 'Account Ledger',
            icon: Icons.account_balance_outlined,
            selected: isSelected &&
                widget.selectedAccountsSubmenu == AccountsSubmenu.accountBalance,
            onTap: () {
              widget.onAccountsSubmenuSelected
                  ?.call(AccountsSubmenu.accountBalance);
              _selectSection(context, MenuSection.accounts);
            },
          ),
          _buildSubmenuItem(
            label: 'Acct Type',
            icon: Icons.account_balance_wallet_outlined,
            selected: isSelected &&
                widget.selectedAccountsSubmenu == AccountsSubmenu.accountType,
            onTap: () {
              widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.accountType);
              _selectSection(context, MenuSection.accounts);
            },
          ),
          _buildSubmenuItem(
            label: 'Cities',
            icon: Icons.location_city_outlined,
            selected: isSelected &&
                widget.selectedAccountsSubmenu == AccountsSubmenu.cities,
            onTap: () {
              widget.onAccountsSubmenuSelected?.call(AccountsSubmenu.cities);
              _selectSection(context, MenuSection.accounts);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVouchersMenu(BuildContext context) {
    final isSelected = widget.selectedSection == MenuSection.vouchers;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? MenuSection.vouchers.color.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        initiallyExpanded: _vouchersExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _vouchersExpanded = expanded;
          });
        },
        leading: Icon(
          MenuSection.vouchers.icon,
          color: isSelected ? Colors.white : const Color(0xffc7d2fe),
        ),
        title: Text(
          MenuSection.vouchers.title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xffe2e8f0),
          ),
        ),
        iconColor: isSelected ? Colors.white : const Color(0xffc7d2fe),
        collapsedIconColor: const Color(0xffc7d2fe),
        childrenPadding: const EdgeInsets.only(left: 12, right: 8, bottom: 6),
        children: [
          _buildSubmenuItem(
            label: 'Cash Receipt',
            icon: Icons.receipt_long_outlined,
            selected: isSelected &&
                widget.selectedVoucherSubmenu == VoucherSubmenu.cashReceipt,
            onTap: () {
              widget.onVoucherSubmenuSelected?.call(VoucherSubmenu.cashReceipt);
              _selectSection(context, MenuSection.vouchers);
            },
          ),
          _buildSubmenuItem(
            label: 'Cash Paid',
            icon: Icons.payments_outlined,
            selected: isSelected &&
                widget.selectedVoucherSubmenu == VoucherSubmenu.cashPaid,
            onTap: () {
              widget.onVoucherSubmenuSelected?.call(VoucherSubmenu.cashPaid);
              _selectSection(context, MenuSection.vouchers);
            },
          ),
          _buildSubmenuItem(
            label: 'Journal Voucher',
            icon: Icons.note_alt_outlined,
            selected: isSelected &&
                widget.selectedVoucherSubmenu == VoucherSubmenu.journalVoucher,
            onTap: () {
              widget.onVoucherSubmenuSelected
                  ?.call(VoucherSubmenu.journalVoucher);
              _selectSection(context, MenuSection.vouchers);
            },
          ),
          _buildSubmenuItem(
            label: 'Voucher List',
            icon: Icons.list_alt_outlined,
            selected: isSelected &&
                widget.selectedVoucherSubmenu == VoucherSubmenu.voucherList,
            onTap: () {
              widget.onVoucherSubmenuSelected?.call(VoucherSubmenu.voucherList);
              _selectSection(context, MenuSection.vouchers);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReportsMenu(BuildContext context) {
    final isSelected = widget.selectedSection == MenuSection.reports;
    Widget item(String label, IconData icon, ReportSubmenu submenu) {
      return _buildSubmenuItem(
        label: label,
        icon: icon,
        selected: isSelected && widget.selectedReportsSubmenu == submenu,
        onTap: () {
          widget.onReportsSubmenuSelected?.call(submenu);
          _selectSection(context, MenuSection.reports);
        },
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? MenuSection.reports.color.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        initiallyExpanded: _reportsExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _reportsExpanded = expanded;
          });
        },
        leading: Icon(
          MenuSection.reports.icon,
          color: isSelected ? Colors.white : const Color(0xffc7d2fe),
        ),
        title: Text(
          MenuSection.reports.title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xffe2e8f0),
          ),
        ),
        iconColor: isSelected ? Colors.white : const Color(0xffc7d2fe),
        collapsedIconColor: const Color(0xffc7d2fe),
        childrenPadding: const EdgeInsets.only(left: 12, right: 8, bottom: 6),
        children: [
          item('Day Book', Icons.menu_book_outlined, ReportSubmenu.dayBook),
          item('Cash Book', Icons.account_balance_wallet_outlined,
              ReportSubmenu.cashBook),
          item('Sale Report', Icons.trending_up, ReportSubmenu.saleReport),
          item('Purchase Report', Icons.shopping_bag_outlined,
              ReportSubmenu.purchaseReport),
          item('Voucher Report', Icons.receipt_long_outlined,
              ReportSubmenu.voucherReport),
          item('Stock Report', Icons.bar_chart, ReportSubmenu.stockReport),
          item('Sale Of Product', Icons.point_of_sale_outlined,
              ReportSubmenu.saleOfProduct),
          item('Sale Ledger', Icons.list_alt_outlined,
              ReportSubmenu.saleLedger),
          item('Product Statement', Icons.inventory_2_outlined,
              ReportSubmenu.productStatement),
          item('Purchase Ledger', Icons.list_alt,
              ReportSubmenu.purchaseLedger),
          item('Purchase Of Product', Icons.shopping_cart_outlined,
              ReportSubmenu.purchaseOfProduct),
          item('Profit Report', Icons.pie_chart, ReportSubmenu.profitReport),
        ],
      ),
    );
  }

  Widget _buildManagementMenu(BuildContext context) {
    final isSelected = widget.selectedSection == MenuSection.management;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected
            ? MenuSection.management.color.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        initiallyExpanded: _managementExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _managementExpanded = expanded;
          });
        },
        leading: Icon(
          MenuSection.management.icon,
          color: isSelected ? Colors.white : const Color(0xffc7d2fe),
        ),
        title: Text(
          MenuSection.management.title,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? Colors.white : const Color(0xffe2e8f0),
          ),
        ),
        iconColor: isSelected ? Colors.white : const Color(0xffc7d2fe),
        collapsedIconColor: const Color(0xffc7d2fe),
        childrenPadding: const EdgeInsets.only(left: 12, right: 8, bottom: 6),
        children: [
          _buildSubmenuItem(
            label: 'User Management',
            icon: Icons.people_alt_outlined,
            selected:
                widget.selectedManagementSubmenu == ManagementSubmenu.user &&
                    isSelected,
            onTap: () {
              widget.onManagementSubmenuSelected?.call(ManagementSubmenu.user);
              _selectSection(context, MenuSection.management);
            },
          ),
          _buildSubmenuItem(
            label: 'Branch Management',
            icon: Icons.account_tree_outlined,
            selected:
                widget.selectedManagementSubmenu == ManagementSubmenu.branch &&
                    isSelected,
            onTap: () {
              widget.onManagementSubmenuSelected
                  ?.call(ManagementSubmenu.branch);
              _selectSection(context, MenuSection.management);
            },
          ),
          _buildSubmenuItem(
            label: 'Product Management',
            icon: Icons.inventory_2_outlined,
            selected:
                widget.selectedManagementSubmenu == ManagementSubmenu.product &&
                    isSelected,
            onTap: () {
              widget.onManagementSubmenuSelected
                  ?.call(ManagementSubmenu.product);
              _selectSection(context, MenuSection.management);
            },
          ),
          _buildSubmenuItem(
            label: 'Business Management',
            icon: Icons.business_outlined,
            selected: widget.selectedManagementSubmenu ==
                    ManagementSubmenu.business &&
                isSelected,
            onTap: () {
              widget.onManagementSubmenuSelected
                  ?.call(ManagementSubmenu.business);
              _selectSection(context, MenuSection.management);
            },
          ),
          _buildSubmenuItem(
            label: 'Store Management',
            icon: Icons.store_outlined,
            selected:
                widget.selectedManagementSubmenu == ManagementSubmenu.store &&
                    isSelected,
            onTap: () {
              widget.onManagementSubmenuSelected?.call(ManagementSubmenu.store);
              _selectSection(context, MenuSection.management);
            },
          ),
          _buildSubmenuItem(
            label: 'Account Management',
            icon: Icons.account_balance_wallet_outlined,
            selected:
                widget.selectedManagementSubmenu == ManagementSubmenu.account &&
                    isSelected,
            onTap: () {
              widget.onManagementSubmenuSelected
                  ?.call(ManagementSubmenu.account);
              _selectSection(context, MenuSection.management);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubmenuItem({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor:
          selected ? Colors.white.withValues(alpha: 0.12) : Colors.transparent,
      contentPadding: const EdgeInsets.only(left: 16, right: 8),
      leading: Icon(
        icon,
        size: 18,
        color: selected ? Colors.white : const Color(0xff93c5fd),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? Colors.white : const Color(0xffdbeafe),
        ),
      ),
      onTap: onTap,
    );
  }
}
