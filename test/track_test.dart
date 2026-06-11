import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_module_1/main.dart'; // Ensure it imports the main file

void main() {
  testWidgets('TrackSimulationScreen paints without error', (WidgetTester tester) async {
    // Set a typical mobile screen size
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Now test a very small screen
    tester.view.physicalSize = const Size(200, 200);
    tester.view.devicePixelRatio = 1.0;

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
  });
}
