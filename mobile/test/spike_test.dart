import 'package:flutter_test/flutter_test.dart';
import 'package:gymtara/main_nfc_spike.dart' as spike;
import 'package:flutter/material.dart';

void main() {
  testWidgets('local check-in is separate from reading and writing', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: spike.TestTagScreen()));
    expect(find.text('Test check-in'), findsOneWidget);
    expect(find.text('Read tag'), findsOneWidget);
    expect(find.text('Write blank tag'), findsOneWidget);
  });
}
