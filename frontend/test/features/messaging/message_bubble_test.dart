import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/messaging/models/messaging_models.dart';
import 'package:daily_chess_puzzle/features/messaging/widgets/message_bubble.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';

Message fixture({bool deleted = false, bool mine = true}) => Message.fromJson({
  'messageId': 'message-a',
  'conversationId': 'conversation-a',
  'clientMessageId': 'client-a',
  'sequence': 1,
  'type': MessageType.text.wireValue,
  'content': 'Original message',
  'systemPayloadJson': null,
  'isMine': mine,
  'isSenderDeleted': false,
  'createdAtUtc': '2026-12-14T12:00:00Z',
  'editedAtUtc': null,
  'deletedForEveryoneAtUtc': deleted ? '2026-12-14T12:01:00Z' : null,
  'version': 1,
});

Future<void> mountBubble(
  WidgetTester tester,
  Message message, {
  VoidCallback? onLongPress,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MessageBubble(message: message, onLongPress: onLongPress),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('message content is visible', (tester) async {
    await mountBubble(tester, fixture());

    expect(find.text('Original message'), findsOneWidget);
  });

  testWidgets('deleted message hides original content', (tester) async {
    await mountBubble(tester, fixture(deleted: true));

    expect(find.text('Original message'), findsNothing);
  });

  testWidgets('long press triggers message action', (tester) async {
    var calls = 0;

    await mountBubble(tester, fixture(), onLongPress: () => calls++);

    await tester.longPress(find.text('Original message'));
    await tester.pump();

    expect(calls, 1);
  });
}
