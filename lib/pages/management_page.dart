import 'package:flutter/material.dart';
import 'package:pos_flutter_app/models/menu_section.dart';
import 'package:pos_flutter_app/pages/account_management_page.dart';
import 'package:pos_flutter_app/pages/business_management_page.dart';
import 'package:pos_flutter_app/pages/product_page.dart';
import 'package:pos_flutter_app/pages/store_management_page.dart';
import 'package:pos_flutter_app/utils/responsive.dart';
import 'package:pos_flutter_app/widgets/menu_header.dart';

enum ManagementSubmenu {
  user,
  branch,
  product,
  business,
  store,
  account,
}

class ManagementPage extends StatefulWidget {
  final ManagementSubmenu initialSubmenu;
  final ValueChanged<ManagementSubmenu>? onSubmenuChanged;

  const ManagementPage({
    super.key,
    this.initialSubmenu = ManagementSubmenu.user,
    this.onSubmenuChanged,
  });

  @override
  State<ManagementPage> createState() => _ManagementPageState();
}

class _ManagementPageState extends State<ManagementPage> {
  late ManagementSubmenu _selectedSubmenu;

  @override
  void initState() {
    super.initState();
    _selectedSubmenu = widget.initialSubmenu;
  }

  @override
  void didUpdateWidget(covariant ManagementPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubmenu != widget.initialSubmenu &&
        widget.initialSubmenu != _selectedSubmenu) {
      _selectedSubmenu = widget.initialSubmenu;
    }
  }

  String _submenuTitle(ManagementSubmenu submenu) {
    switch (submenu) {
      case ManagementSubmenu.user:
        return 'User Management';
      case ManagementSubmenu.branch:
        return 'Branch Management';
      case ManagementSubmenu.product:
        return 'Product Management';
      case ManagementSubmenu.business:
        return 'Business Management';
      case ManagementSubmenu.store:
        return 'Store Management';
      case ManagementSubmenu.account:
        return 'Account Management';
    }
  }

  Widget _buildPlaceholderPage({
    required String title,
    required String message,
    required IconData icon,
  }) {
    return Container(
      color: const Color(0xfff6f8fb),
      child: Center(
        child: Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 44, color: const Color(0xff4f6284)),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: const TextStyle(color: Color(0xff5c6472)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedSubmenu) {
      case ManagementSubmenu.user:
        return _buildPlaceholderPage(
          title: 'User Management',
          message: 'User management module can be connected here.',
          icon: Icons.people_alt_outlined,
        );
      case ManagementSubmenu.branch:
        return _buildPlaceholderPage(
          title: 'Branch Management',
          message: 'Branch management module can be connected here.',
          icon: Icons.account_tree_outlined,
        );
      case ManagementSubmenu.product:
        return const ProductPage();
      case ManagementSubmenu.business:
        return const BusinessManagementPage();
      case ManagementSubmenu.store:
        return const StoreManagementPage();
      case ManagementSubmenu.account:
        return const AccountManagementPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MenuHeader(section: MenuSection.management),
        Expanded(
          child: Padding(
            padding: Responsive.pagePadding(context),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _submenuTitle(_selectedSubmenu),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xff2f3340),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: _buildContent(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
