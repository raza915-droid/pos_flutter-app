import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_flutter_app/pages/login_page.dart';

void main() {
  testWidgets('Login displays the POSPLUS logo without cropping',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName,
        'assets/images/posplus_logo.png');
    expect(image.fit, BoxFit.contain);
    expect(image.semanticLabel, 'POSPLUS - Smart Software Solutions');
    expect(find.byIcon(Icons.shopping_cart), findsNothing);
    expect(find.text('Point of Sale System'), findsNothing);
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
