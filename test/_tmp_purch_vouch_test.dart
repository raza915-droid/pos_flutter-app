import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos_flutter_app/pages/purchase_form_page.dart';
import 'package:pos_flutter_app/pages/purchase_page.dart';
import 'package:pos_flutter_app/pages/vouchers_page.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const sizes = [Size(360, 740), Size(768, 1024), Size(1366, 768)];

http.Response handler(http.Request r) {
  final p = r.url.path;
  if (p == '/api/stores') {
    return http.Response(
        jsonEncode([
          {'StoreID': 's1', 'Name': 'Main Store With A Very Long Name', 'Location': 'x'}
        ]),
        200);
  }
  if (p == '/api/accounts') {
    return http.Response(
        jsonEncode([
          for (var i = 0; i < 3; i++)
            {
              'AcctID': i,
              'AcctName': 'Customer Account With Really Long Name Number $i',
              'AcctType': i == 0 ? 'Customers' : 'Cash',
              'Address': 'Some very long address line, Block 7, Sector 9, City',
              'OBalance': 1234567.5,
              'Balance': 1234567.5,
            }
        ]),
        200);
  }
  if (p == '/api/products') {
    return http.Response(
        jsonEncode([
          {'ProductID': 1, 'ProductName': 'Long Product Name Panadol Extra', 'PPrice': 10}
        ]),
        200);
  }
  if (p == '/api/purchases') {
    return http.Response(
        jsonEncode([
          for (var i = 0; i < 4; i++)
            {
              'InvoiceID': 'i$i',
              'InvoiceNo': i == 1 ? 'PR-000$i' : 'PUR-00000$i',
              'InvoiceDate': '2024-01-0${i + 1}',
              'AcctName': 'Customer Account With Really Long Name $i',
              'Amount': 1234567.5,
              'NetAmount': 1234000.0,
              'Discount': 100,
              'Paid': 500,
              'IsPosted': i % 2,
            }
        ]),
        200);
  }
  if (p == '/api/vouchers') {
    return http.Response(
        jsonEncode([
          for (var i = 0; i < 4; i++)
            {
              'DetailID': i,
              'VouchNo': 'CR-00000$i',
              'Date': '2024-01-0${i + 1}',
              'FromAcctName': 'Customer Account With Really Long Name Number $i',
              'ToAcctName': 'Cash Account With Really Long Name',
              'RefType': 1,
              'amount': 1234567.5,
              'IsPosted': 0,
            }
        ]),
        200);
  }
  return http.Response('[]', 200);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await DataPersistenceService().init();
  });

  Future<void> run(WidgetTester tester, Widget page, Size s) async {
    tester.view.physicalSize = s;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    final client = MockClient((r) async => handler(r));
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$s');
    }, () => client);
  }

  for (final s in sizes) {
    testWidgets('purchase new $s', (t) async {
      await run(t, const PurchasePage(), s);
    });
    testWidgets('purchase return $s', (t) async {
      await run(t, const PurchasePage(initialMode: PurchaseFormMode.purchaseReturn), s);
    });
    testWidgets('purchase history $s', (t) async {
      await run(t, const PurchasePage(initialMode: PurchaseFormMode.history), s);
      expect(find.text('PUR-000000'), findsWidgets);
    });
    testWidgets('purchase invoices $s', (t) async {
      await run(t, const PurchasePage(initialMode: PurchaseFormMode.invoices), s);
    });
    testWidgets('vouchers receipt $s', (t) async {
      await run(t, const VouchersPage(initialSubmenu: VoucherSubmenu.cashReceipt), s);
    });
    testWidgets('vouchers paid $s', (t) async {
      await run(t, const VouchersPage(initialSubmenu: VoucherSubmenu.cashPaid), s);
    });
    testWidgets('vouchers journal $s', (t) async {
      await run(t, const VouchersPage(initialSubmenu: VoucherSubmenu.journalVoucher), s);
    });
    testWidgets('vouchers list $s', (t) async {
      await run(t, const VouchersPage(initialSubmenu: VoucherSubmenu.voucherList), s);
      expect(find.textContaining('CR-000000'), findsWidgets);
    });
    testWidgets('invoice details $s', (t) async {
      final v = PurchaseVoucher(
        id: '1',
        invoiceNo: 'PUR-000001',
        date: DateTime(2024, 1, 1),
        accountName: 'Customer Account With Really Long Name',
        address: 'Long address line, Block 7, Sector 9',
        previousBalance: 0,
        storeName: 's',
        items: [
          PurchaseLineItem(
              id: '1',
              storeName: 's',
              productName: 'Long Product Name Panadol Extra Strength',
              qtyPacks: 100000,
              packing: '10',
              pieces: 0,
              rate: 12345.5,
              amount: 1234550.0),
        ],
        notes: 'n',
        discount: 0,
        cashPaid: 0,
      );
      await run(t, PurchaseInvoiceDetailsPage(voucher: v), s);
    });
  }
}
