import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_flutter_app/pages/branch_page.dart';
import 'package:pos_flutter_app/pages/login_page.dart';
import 'package:pos_flutter_app/pages/management_page.dart';
import 'package:pos_flutter_app/pages/settings_page.dart';

void main() {
  const sizes = {
    'phone': Size(360, 740),
    'tablet': Size(768, 1024),
    'desktop': Size(1366, 768),
  };
  final pages = <String, Widget Function()>{
    'login': () => const LoginPage(),
    'branch': () => const BranchPage(),
    'management': () => const ManagementPage(),
    'settings': () => const SettingsPage(),
  };

  for (final page in pages.entries) {
    for (final size in sizes.entries) {
      testWidgets('${page.key} layout on ${size.key}', (tester) async {
        tester.view.physicalSize = size.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(MaterialApp(home: page.value()));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      });
    }
  }
}
