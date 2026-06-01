import 'package:flutter_test/flutter_test.dart';
import 'package:citygurad/main.dart';

void main() {
  testWidgets('CityGuard+ smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CityGuardApp());
  });
}