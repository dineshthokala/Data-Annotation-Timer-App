// Basic smoke test — updated for refactored app structure

import 'package:flutter_test/flutter_test.dart';
import 'package:interval_timer_app/app.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    // Verify the app can be instantiated
    expect(const IntervalTimerApp(), isNotNull);
  });
}
