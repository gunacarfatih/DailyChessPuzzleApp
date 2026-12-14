import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/friendship/models/social_user.dart';
import 'package:daily_chess_puzzle/features/friendship/widgets/social_user_tile.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('user tile displays username and handles tap', (tester) async {
    var calls = 0;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SocialUserTile(
            user: const SocialUser(
              publicId: 'public-a',
              username: 'ChessPlayer',
              countryCode: 'TR',
            ),
            onTap: () => calls++,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('ChessPlayer'), findsOneWidget);

    await tester.tap(find.text('ChessPlayer'));
    await tester.pump();

    expect(calls, 1);
  });
}
