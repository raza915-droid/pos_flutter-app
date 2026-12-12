import 'package:flutter/material.dart';

// 👇 FIXED: Removed 'const' here
enum MenuSection {
  sale,
  purchase,
  vouchers,
  StockTransfer,
  accounts,
  reports,
  management,
  settings,
}

extension MenuSectionExt on MenuSection {
  String get title {
    switch (this) {
      case MenuSection.sale:
        return 'Sale';
      case MenuSection.purchase:
        return 'Purchase';
      case MenuSection.vouchers:
        return 'Vouchers';
      case MenuSection.StockTransfer:
        return 'Stock Transfer'; // 👈 FIXED: Changed ':' to ';'
      case MenuSection.accounts:
        return 'Accounts';
      case MenuSection.reports:
        return 'Reports';
      case MenuSection.management:
        return 'Management';
      case MenuSection.settings:
        return 'Settings';
    }
  }

  IconData get icon {
    switch (this) {
      case MenuSection.sale:
        return Icons.shopping_cart;
      case MenuSection.purchase:
        return Icons.shopping_bag;
      case MenuSection.vouchers:
        return Icons.receipt;
      case MenuSection.StockTransfer:
        return Icons.swap_horiz; 
      case MenuSection.accounts:
        return Icons.account_balance_wallet;
      case MenuSection.reports:
        return Icons.bar_chart;
      case MenuSection.management:
        return Icons.admin_panel_settings;
      case MenuSection.settings:
        return Icons.settings;
    }
  }

  Color get color {
    switch (this) {
      case MenuSection.sale:
        return Colors.green;
      case MenuSection.purchase:
        return Colors.orange;
      case MenuSection.vouchers:
        return Colors.blue;
      case MenuSection.StockTransfer:
        return Colors.cyan; 
      case MenuSection.accounts:
        return Colors.purple;
      case MenuSection.reports:
        return Colors.red;
      case MenuSection.management:
        return Colors.teal;
      case MenuSection.settings:
        return Colors.grey;
    }
  }
}