import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperclip_client/widgets/status_badge.dart';

void main() {
  testWidgets('status badge renders a readable label', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusBadge(status: 'in_progress')),
      ),
    );

    expect(find.text('in progress'), findsOneWidget);
  });
}
