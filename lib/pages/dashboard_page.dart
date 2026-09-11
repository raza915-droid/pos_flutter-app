import 'package:flutter/material.dart';
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/models/user.dart';
import 'package:pos_flutter_app/services/auth_service.dart';
import 'package:pos_flutter_app/widgets/app_drawer.dart';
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
  const DashboardPage({Key? key}) : super(key: key);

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

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final isWideLayout = MediaQuery.of(context).size.width >= 1100;

    final content = _selectedSection == null
        ? _buildHomePage(user)
        : _buildSectionPage(_selectedSection!);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'POS System',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xff0f8f83),
                Color(0xff2563eb),
                Color(0xff7c3aed),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    user?.username ?? 'Guest',
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    user?.roleDisplayName ?? 'Unknown',
                    style:
                        const TextStyle(fontSize: 10, color: Color(0xffdbeafe)),
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<String>(
            itemBuilder: (context) => [
              const PopupMenuItem<String>(
                value: 'logout',
                child: Text('Logout'),
              ),
            ],
            onSelected: (value) {
              if (value == 'logout') {
                _authService.logout();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              }
            },
          ),
        ],
      ),
      drawer: isWideLayout
          ? null
          : AppDrawer(
              selectedSection: _selectedSection,
              onSectionSelected: (section) {
                setState(() => _selectedSection = section);
              },
              user: user,
              selectedSaleMode: _selectedSaleMode,
              onSaleModeSelected: (mode) {
                setState(() {
                  _selectedSaleMode = mode;
                  _selectedSection = MenuSection.sale;
                });
              },
              selectedPurchaseMode: _selectedPurchaseMode,
              onPurchaseModeSelected: (mode) {
                setState(() {
                  _selectedPurchaseMode = mode;
                  _selectedSection = MenuSection.purchase;
                });
              },
              selectedVoucherSubmenu: _selectedVoucherSubmenu,
              onVoucherSubmenuSelected: (submenu) {
                setState(() {
                  _selectedVoucherSubmenu = submenu;
                  _selectedSection = MenuSection.vouchers;
                });
              },
              selectedAccountsSubmenu: _selectedAccountsSubmenu,
              onAccountsSubmenuSelected: (submenu) {
                setState(() {
                  _selectedAccountsSubmenu = submenu;
                  _selectedSection = MenuSection.accounts;
                });
              },
              selectedReportsSubmenu: _selectedReportsSubmenu,
              onReportsSubmenuSelected: (submenu) {
                setState(() {
                  _selectedReportsSubmenu = submenu;
                  _selectedSection = MenuSection.reports;
                });
              },
              selectedManagementSubmenu: _selectedManagementSubmenu,
              onManagementSubmenuSelected: (submenu) {
                setState(() {
                  _selectedManagementSubmenu = submenu;
                  _selectedSection = MenuSection.management;
                });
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
                    child: AppDrawer(
                      selectedSection: _selectedSection,
                      onSectionSelected: (section) {
                        setState(() => _selectedSection = section);
                      },
                      user: user,
                      pinned: true,
                      selectedSaleMode: _selectedSaleMode,
                      onSaleModeSelected: (mode) {
                        setState(() {
                          _selectedSaleMode = mode;
                          _selectedSection = MenuSection.sale;
                        });
                      },
                      selectedPurchaseMode: _selectedPurchaseMode,
                      onPurchaseModeSelected: (mode) {
                        setState(() {
                          _selectedPurchaseMode = mode;
                          _selectedSection = MenuSection.purchase;
                        });
                      },
                      selectedVoucherSubmenu: _selectedVoucherSubmenu,
                      onVoucherSubmenuSelected: (submenu) {
                        setState(() {
                          _selectedVoucherSubmenu = submenu;
                          _selectedSection = MenuSection.vouchers;
                        });
                      },
                      selectedAccountsSubmenu: _selectedAccountsSubmenu,
                      onAccountsSubmenuSelected: (submenu) {
                        setState(() {
                          _selectedAccountsSubmenu = submenu;
                          _selectedSection = MenuSection.accounts;
                        });
                      },
                      selectedReportsSubmenu: _selectedReportsSubmenu,
                      onReportsSubmenuSelected: (submenu) {
                        setState(() {
                          _selectedReportsSubmenu = submenu;
                          _selectedSection = MenuSection.reports;
                        });
                      },
                      selectedManagementSubmenu: _selectedManagementSubmenu,
                      onManagementSubmenuSelected: (submenu) {
                        setState(() {
                          _selectedManagementSubmenu = submenu;
                          _selectedSection = MenuSection.management;
                        });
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

  Widget _buildHomePage(User? user) {
    if (user == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('User not authenticated'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                _authService.logout();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              },
              child: const Text('Go to Login'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Card
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.blue.shade700,
                      child: Text(
                        (user.username).toUpperCase()[0],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back, ${user.username}!',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Role: ${user.roleDisplayName}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Quick Stats
            Text(
              'Dashboard Overview',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildStatCard(
                  'Today Sales',
                  'PKR 5,000',
                  Colors.green,
                  Icons.trending_up,
                ),
                _buildStatCard(
                  'Total Users',
                  '4',
                  Colors.blue,
                  Icons.people,
                ),
                _buildStatCard(
                  'Pending Orders',
                  '12',
                  Colors.orange,
                  Icons.pending_actions,
                ),
                _buildStatCard(
                  'Accounts',
                  '24',
                  Colors.purple,
                  Icons.account_balance_wallet,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Main Menu Sections
            Text(
              'Main Sections',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildMenuCard(MenuSection.sale, user),
                _buildMenuCard(MenuSection.purchase, user),
                _buildMenuCard(MenuSection.vouchers, user),
                _buildMenuCard(MenuSection.accounts, user),
                _buildMenuCard(MenuSection.reports, user),
                _buildMenuCard(MenuSection.management, user),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color color,
    IconData icon,
  ) {
    return Card(
      elevation: 6,
      shadowColor: color.withValues(alpha: 0.14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.08),
              Colors.white,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: color.withValues(alpha: 0.14)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(MenuSection section, User user) {
    return GestureDetector(
      onTap: () {
        setState(() => _selectedSection = section);
      },
      child: Card(
        elevation: 8,
        shadowColor: section.color.withValues(alpha: 0.14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              colors: [
                section.color.withValues(alpha: 0.28),
                section.color.withValues(alpha: 0.10),
                Colors.white,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: section.color.withValues(alpha: 0.15)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  section.icon,
                  color: section.color,
                  size: 36,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                section.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: section.color,
                ),
              ),
              const SizedBox(height: 4),
              Icon(
                Icons.arrow_forward,
                color: section.color.withValues(alpha: 0.6),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionPage(MenuSection section) {
    switch (section) {
      case MenuSection.sale:
        if (_selectedSaleMode == SaleWindowMode.saleReturn) {
          return const SaleReturnPage();
        }
        if (_selectedSaleMode == SaleWindowMode.quotation) {
          return const QuotationPage();
        }
        return SalePage(
          initialMode: _selectedSaleMode,
          onModeChanged: (mode) {
            setState(() {
              _selectedSaleMode = mode;
            });
          },
        );
      case MenuSection.purchase:
        return PurchasePage(
          initialMode: _selectedPurchaseMode,
          onModeChanged: (mode) {
            setState(() {
              _selectedPurchaseMode = mode;
            });
          },
        );
      case MenuSection.vouchers:
        return VouchersPage(
          initialSubmenu: _selectedVoucherSubmenu,
          onSubmenuChanged: (submenu) {
            setState(() {
              _selectedVoucherSubmenu = submenu;
            });
          },
        );
      case MenuSection.accounts:
        return AccountsPage(
          initialSubmenu: _selectedAccountsSubmenu,
          onSubmenuChanged: (submenu) {
            setState(() {
              _selectedAccountsSubmenu = submenu;
            });
          },
        );
      case MenuSection.reports:
        if (_selectedReportsSubmenu == ReportSubmenu.saleReport) {
          return SalePage(
            initialMode: SaleWindowMode.history,
            includeSaleReturns: true,
            onModeChanged: (mode) {
              setState(() {
                _selectedSaleMode = mode;
              });
            },
          );
        }
        if (_selectedReportsSubmenu == ReportSubmenu.purchaseReport) {
          return PurchasePage(
            initialMode: PurchaseFormMode.history,
            onModeChanged: (mode) {
              setState(() {
                _selectedPurchaseMode = mode;
              });
            },
          );
        }
        if (_selectedReportsSubmenu == ReportSubmenu.voucherReport) {
          return VouchersPage(
            initialSubmenu: VoucherSubmenu.voucherList,
            onSubmenuChanged: (submenu) {
              setState(() {
                _selectedVoucherSubmenu = submenu;
              });
            },
          );
        }
        return ReportsPage(
          initialSubmenu: _selectedReportsSubmenu,
          onSubmenuChanged: (submenu) {
            setState(() {
              _selectedReportsSubmenu = submenu;
            });
          },
        );
      case MenuSection.management:
        return ManagementPage(
          initialSubmenu: _selectedManagementSubmenu,
          onSubmenuChanged: (submenu) {
            setState(() {
              _selectedManagementSubmenu = submenu;
            });
          },
        );
      case MenuSection.settings:
        return const SettingsPage();
    }
  }
}
