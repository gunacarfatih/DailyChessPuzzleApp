import 'package:daily_chess_puzzle/core/theme/app_theme.dart';
import 'package:daily_chess_puzzle/core/widgets/checkrix_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final theme in [AppTheme.darkTheme, ThemeData.light()]) {
    testWidgets('Logo follows the ${theme.brightness.name} palette', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: Center(child: CheckrixLogo())),
        ),
      );

      final title = tester.widget<Text>(find.text('CHECKRIX'));
      final tagline = tester.widget<Text>(find.text('Think. Solve. Master.'));
      expect(title.style?.color, theme.colorScheme.onSurface);
      expect(tagline.style?.color, theme.colorScheme.onSurfaceVariant);
      expect(
        find.bySemanticsLabel('Checkrix. Think. Solve. Master.'),
        findsOneWidget,
      );

      final mark = tester.widget<SvgPicture>(find.byType(SvgPicture));
      final bytes = await tester.runAsync(
        () => mark.bytesLoader.loadBytes(null),
      );
      expect(bytes?.lengthInBytes, greaterThan(0));
    });
  }

  testWidgets('Logo fits a constrained toolbar slot', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(width: 120, height: 40, child: CheckrixLogo()),
          ),
        ),
      ),
    );

    final bounds = tester.getRect(find.byType(CheckrixLogo));
    for (final child in [
      find.byType(SvgPicture),
      find.text('CHECKRIX'),
      find.text('Think. Solve. Master.'),
    ]) {
      final rect = tester.getRect(child);
      expect(rect.intersect(bounds), rect);
    }
    expect(tester.takeException(), isNull);
  });
}
