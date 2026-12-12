import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos_flutter_app/pages/account_management_page.dart';
import 'package:pos_flutter_app/pages/account_type_page.dart';
import 'package:pos_flutter_app/pages/accounts_page.dart';
import 'package:pos_flutter_app/pages/product_catalog_page.dart';
import 'package:pos_flutter_app/pages/product_page.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _handle(http.Request r) {
  final p = r.url.path;
  Object body = [];
  if (p.endsWith('/accounts')) {
    body = [
      for (var i = 0; i < 30; i++)
        {
          'AcctID': i,
          'AcctCode': '01-000$i',
          'AcctName': 'Very long customer account name number $i',
          'AcctType': 'Customer',
          'Address': 'Some long address line here',
          'CityName': 'Karachi',
          'MobileNo1': '0300123456$i',
          'OBalance': 1000,
          'CNIC': '12345-1234567-1',
        }
    ];
  } else if (p.endsWith('/acct-types')) {
    body = [
      for (var i = 0; i < 30; i++)
        {'AcctTypeID': i, 'AcctType': 'Customer', 'Category': 'Long description ' * 5}
    ];
  } else if (p.endsWith('/products')) {
    body = [
      for (var i = 0; i < 30; i++)
        {'ProductID': i, 'ProductName': 'Product $i', 'Company': 'Acme', 'PPrice': 10, 'SPrice': 12}
    ];
  } else if (p.endsWith('/companies')) {
    body = [{'CompanyName': 'Acme Company Very Long Name Here', 'Company': 'Acme Company Very Long Name Here'}];
  } else if (p.endsWith('/cities')) {
    body = [{'CityName': 'Karachi', 'City': 'Karachi'}];
  }
  return http.Response(jsonEncode(body), 200);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await DataPersistenceService().init();
  });

  final sizes = {
    '360x740': const Size(360, 740),
    '768x1024': const Size(768, 1024),
    '1366x768': const Size(1366, 768),
  };

  final pages = <String, Widget Function()>{
    'AccountManagement': () => const AccountManagementPage(),
    'AccountType': () => const AccountTypePage(),
    'ProductCatalog': () => const ProductCatalogPage(),
    'AccountLedger': () => const Scaffold(body: AccountLedgerPage()),
    'ProductPage': () => const Scaffold(body: ProductPage()),
  };

  for (final page in pages.entries) {
    for (final size in sizes.entries) {
      testWidgets('${page.key} @ ${size.key}', (tester) async {
        tester.view.physicalSize = size.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        final client = MockClient((r) async => _handle(r));
        await http.runWithClient(() async {
          await tester.pumpWidget(MaterialApp(home: page.value()));
          await tester.pump(const Duration(milliseconds: 300));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);

          final add = find.byIcon(Icons.add);
          if (add.evaluate().isNotEmpty &&
              (page.key == 'AccountManagement' || page.key == 'ProductCatalog')) {
            await tester.tap(add.first);
            await tester.pump(const Duration(milliseconds: 500));
            await tester.pump(const Duration(milliseconds: 500));
            final ex = tester.takeException();
            if (ex != null) {
              debugPrint('EXC: $ex');
            }
            expect(ex, isNull);
          }
        }, () => client);
      });
    }
  }
}
