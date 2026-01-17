// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flourmilldistribution/app/app.dart';
import 'package:flourmilldistribution/data/app_state.dart';

void main() {
  testWidgets('Shows login screen by default', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.bootstrap();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const WholesaleDeliveryApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Wholesale Product Delivery'), findsOneWidget);
  });
}
