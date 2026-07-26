import 'package:flutter_test/flutter_test.dart';

import 'package:trust_me_bro/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const TrustMeBroApp());
  });
}
