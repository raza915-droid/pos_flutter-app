import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_flutter_app/pages/quotation_page.dart';
import 'package:pos_flutter_app/pages/sale_page.dart';
import 'package:pos_flutter_app/pages/sale_return_page.dart';

void main() {
  const sizes = [Size(360, 740), Size(768, 1024), Size(1000, 768), Size(1366, 768)];

  for (final size in sizes) {
    Future<void> pumpPage(WidgetTester tester, Widget page) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));
      await tester.pump(const Duration(milliseconds: 500));
    }

    for (final mode in SaleWindowMode.values.where((m) => m == SaleWindowMode.newSale || m == SaleWindowMode.history || m == SaleWindowMode.invoices)) {
      testWidgets('SalePage $mode @ $size', (tester) async {
        await pumpPage(tester, SalePage(initialMode: mode));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('SaleReturnPage new+history @ $size', (tester) async {
      await pumpPage(tester, const SaleReturnPage());
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('History').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });

    testWidgets('QuotationPage new+history @ $size', (tester) async {
      await pumpPage(tester, const QuotationPage());
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Quotation History').first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });
  }
}
