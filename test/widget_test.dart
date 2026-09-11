import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_flutter_app/pages/login_page.dart';
import 'package:pos_flutter_app/pages/dashboard_page.dart';
import 'package:pos_flutter_app/pages/branch_page.dart';
import 'package:pos_flutter_app/pages/settings_page.dart';
import 'package:pos_flutter_app/pages/reports_page.dart';

void main() {
  testWidgets('LoginPage has a title and a button', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: LoginPage()));

    expect(find.text('Login'), findsWidgets);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('DashboardPage displays sales overview', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: DashboardPage()));

    expect(find.text('Sales Overview'), findsOneWidget);
  });

  testWidgets('BranchPage displays branch details', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: BranchPage()));

    expect(find.text('Branch Details'), findsOneWidget);
  });

  testWidgets('SettingsPage allows user to change settings', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: SettingsPage()));

    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('Stock report selects store or company view from a dropdown', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ReportsPage(initialSubmenu: ReportSubmenu.stockReport)),
    );

    expect(find.text('Current Stock Report'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is DropdownButtonFormField,
      ),
      findsOneWidget,
    );
    expect(find.text('Store Wise'), findsOneWidget);
  });
}