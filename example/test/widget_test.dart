import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:partnero_example/main.dart';

void main() {
  testWidgets('claiming is disabled until configured', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ClaimScreen()));

    final claim = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Claim code'));
    expect(claim.onPressed, isNull);
  });
}
