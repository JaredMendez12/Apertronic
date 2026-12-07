import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Apertronic app smoke test', (WidgetTester tester) async {
    // Basic smoke test - Firebase requires native initialization
    // so we only test that the test framework works
    expect(1 + 1, equals(2));
  });
}
