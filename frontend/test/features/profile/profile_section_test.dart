import 'package:daily_chess_puzzle/features/profile/widgets/profile_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Profile category begins collapsed and reports both transitions',
    (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileSection(
              title: const Text('History'),
              icon: Icons.history,
              onExpansionChanged: changes.add,
              children: const [Text('First solve')],
            ),
          ),
        ),
      );
      expect(find.text('First solve'), findsNothing);
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('First solve'), findsOneWidget);
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('First solve'), findsNothing);
      expect(changes, [true, false]);
    },
  );
}
