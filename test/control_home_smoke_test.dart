import 'package:erpnext_stock_mobile/src/features/control/presentation/control_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('control home renders shell title', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ControlHomeScreen(autoConnect: false),
      ),
    );

    expect(find.text('GSCALE Control'), findsOneWidget);
    expect(find.text('Realtime monitor'), findsOneWidget);
  });
}
