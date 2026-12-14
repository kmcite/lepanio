import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lepanio/main.dart';

void main() {
  testWidgets('App loads dashboard', (WidgetTester tester) async {
    await tester.pumpWidget(const LepanioApp());
    await tester.pump();

    expect(find.text('Battery'), findsOneWidget);
  });
}