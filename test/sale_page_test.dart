import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos_flutter_app/pages/sale_page.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await DataPersistenceService().init();
  });

  testWidgets('Sale page loads API products and uses their sale price',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final requests = <Uri>[];
    final client = MockClient((request) async {
      requests.add(request.url);
      if (request.url.path == '/api/stores') {
        return http.Response(jsonEncode([]), 200);
      }
      return http.Response(
        jsonEncode([
          {
            'ProductID': 7,
            'ProductName': 'API product',
            'SPrice': '125.50',
          },
        ]),
        200,
      );
    });
    addTearDown(client.close);

    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SalePage())),
      );
      await tester.pumpAndSettle();
      expect(requests.map((uri) => uri.path), contains('/api/products'));

      final selector = find.byWidgetPredicate(
        (widget) =>
            widget is DropdownButton<String> &&
            widget.items!.any((item) => item.value == 'API product'),
      );
      expect(selector, findsOneWidget);
      await tester.tap(selector);
      await tester.pumpAndSettle();
      await tester.tap(find.text('API product').last);
      await tester.pumpAndSettle();

      expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .any((field) => field.controller?.text == '125.50'),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    }, () => client);
  });

  testWidgets('Sale page displays API product-loading errors', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = MockClient((request) async {
      return http.Response('{"message":"Access denied"}', 403);
    });
    addTearDown(client.close);

    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SalePage())),
      );
      await tester.pumpAndSettle();

      expect(
          find.text('Failed to load products: Access denied'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => client);
  });

  testWidgets('Sale page displays product connection errors', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = MockClient((request) async {
      throw http.ClientException('Connection refused', request.url);
    });
    addTearDown(client.close);

    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SalePage())),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Failed to load products: Connection refused'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }, () => client);
  });
}
