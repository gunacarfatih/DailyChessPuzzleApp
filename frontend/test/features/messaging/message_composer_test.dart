import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:daily_chess_puzzle/features/messaging/widgets/message_composer.dart';
import 'package:daily_chess_puzzle/l10n/generated/app_localizations.dart';

Future<void> mountComposer(
  WidgetTester tester, {
  required Future<bool> Function(String) onSend,
  bool enabled = true,
  bool sendEnabled = true,
  ValueChanged<bool>? onTypingChanged,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MessageComposer(
          enabled: enabled,
          sendEnabled: sendEnabled,
          onSend: onSend,
          onTypingChanged: onTypingChanged,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  final sendButton = find.byType(IconButton);
  final input = find.byType(TextField);

  testWidgets('empty message cannot be sent', (tester) async {
    var calls = 0;

    await mountComposer(
      tester,
      onSend: (_) async {
        calls++;
        return true;
      },
    );

    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
    expect(calls, 0);
  });

  testWidgets('whitespace-only message cannot be sent', (tester) async {
    await mountComposer(tester, onSend: (_) async => true);

    await tester.enterText(input, '   ');
    await tester.pump();

    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
  });

  testWidgets('successful send trims and clears text', (tester) async {
    String? sent;

    await mountComposer(
      tester,
      onSend: (content) async {
        sent = content;
        return true;
      },
    );

    await tester.enterText(input, '  Hello  ');
    await tester.pump();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(sent, 'Hello');
    expect(tester.widget<TextField>(input).controller!.text, '');
  });

  testWidgets('failed send preserves text', (tester) async {
    await mountComposer(tester, onSend: (_) async => false);

    await tester.enterText(input, 'Retry me');
    await tester.pump();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(input).controller!.text, 'Retry me');
  });

  testWidgets('disabled composer cannot accept input', (tester) async {
    await mountComposer(tester, enabled: false, onSend: (_) async => true);

    expect(tester.widget<TextField>(input).enabled, isFalse);
    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
  });

  testWidgets('pending send disables duplicate submission', (tester) async {
    final pending = Completer<bool>();
    var calls = 0;

    await mountComposer(
      tester,
      onSend: (_) {
        calls++;
        return pending.future;
      },
    );

    await tester.enterText(input, 'Hello');
    await tester.pump();
    await tester.tap(sendButton);
    await tester.pump();

    expect(calls, 1);
    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
    expect(tester.widget<TextField>(input).enabled, isTrue);
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);

    await tester.tap(sendButton);
    await tester.pump();

    expect(calls, 1);

    pending.complete(true);
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);
    expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
  });

  testWidgets('parent send lock preserves keyboard and next draft', (
    tester,
  ) async {
    final response = Completer<bool>();
    await mountComposer(tester, onSend: (_) => response.future);
    await tester.enterText(input, 'first');
    await tester.pump();
    await tester.tap(sendButton);
    await tester.pump();
    final node = tester.widget<TextField>(input).focusNode!;
    expect(tester.testTextInput.isVisible, isTrue);
    response.complete(true);
    tester.testTextInput.enterText('second');
    await mountComposer(tester, onSend: (_) async => false, sendEnabled: false);
    expect(node.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(tester.widget<TextField>(input).controller!.text, 'second');
    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
  });

  testWidgets('typing state changes with input', (tester) async {
    final states = <bool>[];

    await mountComposer(
      tester,
      onSend: (_) async => true,
      onTypingChanged: states.add,
    );

    await tester.enterText(input, 'Hello');
    await tester.pump();

    expect(states.last, isTrue);

    await tester.enterText(input, '');
    await tester.pump();

    expect(states.last, isFalse);
  });
}
