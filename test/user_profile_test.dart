import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pos_flutter_app/pages/dashboard_page.dart';
import 'package:pos_flutter_app/pages/login_page.dart';
import 'package:pos_flutter_app/services/api_client.dart';
import 'package:pos_flutter_app/services/auth_service.dart';
import 'package:pos_flutter_app/services/data_persistence_service.dart';
import 'package:pos_flutter_app/widgets/app_drawer.dart';
import 'package:pos_flutter_app/widgets/user_profile_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await DataPersistenceService().init();
  });

  setUp(() async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({
            'token': 'test-session',
            'user': {
              'id': 1,
              'name': 'Test User',
              'email': 'test@example.com',
              'role_name': 'cashier',
              'is_active': 1,
            },
          }),
          200,
        ));
    final result = await http.runWithClient(
      () => AuthService().login('test@example.com', 'test-password'),
      () => client,
    );
    client.close();
    expect(result.success, isTrue);
  });

  tearDown(() async => AuthService().logout());

  testWidgets('User menu shows account details and a read-only profile',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
    await tester.pumpAndSettle();

    expect(find.byType(UserProfileAvatar), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
    await tester.tap(find.byTooltip('User menu'));
    await tester.pumpAndSettle();
    expect(find.text('test@example.com'), findsOneWidget);
    expect(find.text('Logoff'), findsOneWidget);
    await tester.tap(find.text('View Profile'));
    await tester.pumpAndSettle();

    expect(find.text('User Profile'), findsOneWidget);
    expect(find.text('Name: Test User'), findsOneWidget);
    expect(find.text('Email: test@example.com'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Role: Cashier'),
      ),
      findsOneWidget,
    );
    expect(find.text('Status: Active'), findsOneWidget);
    expect(
      tester.widgetList<EditableText>(find.byType(EditableText)).every(
            (field) => field.readOnly,
          ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('User menu logoff clears the session and removes previous routes',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DashboardPage()),
            ),
            child: const Text('Open dashboard'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('User menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logoff'));
    await tester.pumpAndSettle();

    expect(AuthService().currentUser, isNull);
    expect(ApiClient().token, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(
        Navigator.of(tester.element(find.byType(LoginPage))).canPop(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pinned sidebar logoff clears a saved session', (tester) async {
    await AuthService().logout();
    await ApiClient().setToken('test-session');
    tester.view.physicalSize = const Size(1300, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
    await tester.pumpAndSettle();
    expect(tester.widget<AppDrawer>(find.byType(AppDrawer)).pinned, isTrue);
    await tester.scrollUntilVisible(
      find.text('Logoff'),
      200,
      scrollable: find.descendant(
        of: find.byType(AppDrawer),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('Logoff'));
    await tester.pumpAndSettle();

    expect(AuthService().isLoggedIn, isFalse);
    expect(ApiClient().token, isNull);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('User menu fits a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(actions: [
          UserProfileMenu(
            user: AuthService().currentUser,
            onViewProfile: () {},
            onLogoff: () {},
          ),
        ]),
      ),
    ));
    await tester.tap(find.byTooltip('User menu'));
    await tester.pumpAndSettle();
    expect(find.text('test@example.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
