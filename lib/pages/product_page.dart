import 'package:flutter/material.dart';
import 'package:pos_flutter_app/pages/brand_page.dart';
import 'package:pos_flutter_app/pages/category_page.dart';
import 'package:pos_flutter_app/pages/company_page.dart';
import 'package:pos_flutter_app/pages/product_catalog_page.dart';
import 'package:pos_flutter_app/pages/store_management_page.dart';
import 'package:pos_flutter_app/pages/subcategory_page.dart';
import 'package:pos_flutter_app/utils/responsive.dart';

enum ProductSubmenu {
  catalog,
  category,
  subcategory,
  brand,
  company,
  store,
}

class ProductMenuCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final VoidCallback onTap;

  const ProductMenuCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                Colors.grey.shade50,
              ],
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              // Icon Container
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: iconBgColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: iconBgColor.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 40,
                    color: iconColor,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              // Text Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Arrow Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBgColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: iconColor,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductPage extends StatefulWidget {
  const ProductPage({super.key});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  ProductSubmenu _selectedSubmenu = ProductSubmenu.catalog;
  final ScrollController _submenuScrollController = ScrollController();

  @override
  void dispose() {
    _submenuScrollController.dispose();
    super.dispose();
  }

  String _submenuTitle(ProductSubmenu submenu) {
    switch (submenu) {
      case ProductSubmenu.catalog:
        return 'Product Catalog';
      case ProductSubmenu.category:
        return 'Categories';
      case ProductSubmenu.subcategory:
        return 'Sub Categories';
      case ProductSubmenu.brand:
        return 'Brands';
      case ProductSubmenu.company:
        return 'Companies';
      case ProductSubmenu.store:
        return 'Store Management';
    }
  }

  String _submenuSubtitle(ProductSubmenu submenu) {
    switch (submenu) {
      case ProductSubmenu.catalog:
        return 'View and manage your products';
      case ProductSubmenu.category:
        return 'Manage product categories';
      case ProductSubmenu.subcategory:
        return 'Manage product subcategories';
      case ProductSubmenu.brand:
        return 'Manage product brands';
      case ProductSubmenu.company:
        return 'Manage companies';
      case ProductSubmenu.store:
        return 'Add, edit and delete stores';
    }
  }

  IconData _submenuIcon(ProductSubmenu submenu) {
    switch (submenu) {
      case ProductSubmenu.catalog:
        return Icons.inventory_2_rounded;
      case ProductSubmenu.category:
        return Icons.category_rounded;
      case ProductSubmenu.subcategory:
        return Icons.subdirectory_arrow_right_rounded;
      case ProductSubmenu.brand:
        return Icons.branding_watermark_rounded;
      case ProductSubmenu.company:
        return Icons.business_rounded;
      case ProductSubmenu.store:
        return Icons.store_rounded;
    }
  }

  Color _submenuColor(ProductSubmenu submenu) {
    switch (submenu) {
      case ProductSubmenu.catalog:
        return Colors.blue.shade700;
      case ProductSubmenu.category:
        return Colors.orange.shade700;
      case ProductSubmenu.subcategory:
        return Colors.purple.shade700;
      case ProductSubmenu.brand:
        return Colors.green.shade700;
      case ProductSubmenu.company:
        return Colors.red.shade700;
      case ProductSubmenu.store:
        return Colors.teal.shade700;
    }
  }

  Widget _buildSubmenuTile(ProductSubmenu submenu) {
    final isSelected = _selectedSubmenu == submenu;
    final color = _submenuColor(submenu);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: isSelected ? color.withValues(alpha: 0.14) : Colors.white,
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_submenuIcon(submenu), color: color),
        ),
        title: Text(
          _submenuTitle(submenu),
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? color : const Color(0xff243041),
          ),
        ),
        subtitle: Text(_submenuSubtitle(submenu)),
        trailing: Icon(
          Icons.chevron_right,
          color: isSelected ? color : Colors.grey,
        ),
        onTap: () {
          setState(() {
            _selectedSubmenu = submenu;
          });
        },
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedSubmenu) {
      case ProductSubmenu.catalog:
        return const ProductCatalogPage();
      case ProductSubmenu.category:
        return const CategoryPage();
      case ProductSubmenu.subcategory:
        return const SubcategoryPage();
      case ProductSubmenu.brand:
        return const BrandPage();
      case ProductSubmenu.company:
        return const CompanyPage();
      case ProductSubmenu.store:
        return const StoreManagementPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.blue.shade50,
            Colors.white,
            Colors.teal.shade50,
          ],
        ),
      ),
      child: Padding(
        padding: Responsive.pagePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Products',
              style: TextStyle(
                fontSize: Responsive.value(context, mobile: 24.0, desktop: 30.0),
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Switch product-related masters in the same window.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final content = ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _buildContent(),
                  );
                  if (constraints.maxWidth < 800) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final submenu in ProductSubmenu.values)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    avatar: Icon(
                                      _submenuIcon(submenu),
                                      size: 18,
                                      color: _submenuColor(submenu),
                                    ),
                                    label: Text(_submenuTitle(submenu)),
                                    selected: _selectedSubmenu == submenu,
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedSubmenu = submenu;
                                      });
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(child: content),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 320,
                        child: Scrollbar(
                          controller: _submenuScrollController,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            controller: _submenuScrollController,
                            child: Column(
                              children: [
                                _buildSubmenuTile(ProductSubmenu.catalog),
                                _buildSubmenuTile(ProductSubmenu.category),
                                _buildSubmenuTile(ProductSubmenu.subcategory),
                                _buildSubmenuTile(ProductSubmenu.brand),
                                _buildSubmenuTile(ProductSubmenu.company),
                                _buildSubmenuTile(ProductSubmenu.store),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: content),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
