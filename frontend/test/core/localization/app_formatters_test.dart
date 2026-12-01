import 'package:daily_chess_puzzle/core/localization/app_formatters.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('de');
    await initializeDateFormatting('fr');
  });

  test('formats numbers, percentages, dates and durations per locale', () {
    const en = Locale('en');
    const de = Locale('de');
    const fr = Locale('fr');

    expect(AppFormatters.integer(1234, en), '1,234');
    expect(AppFormatters.integer(1234, de), contains('.'));
    expect(
      AppFormatters.formatNumbersInText('Level 1234', [1234], en),
      'Level 1,234',
    );
    expect(
      AppFormatters.formatNumbersInText('Rang 1234', [1234], de),
      'Rang 1.234',
    );
    expect(AppFormatters.percent(0.5, en), '50%');
    expect(AppFormatters.decimal(1.5, de, decimalDigits: 1), contains(','));
    expect(AppFormatters.duration(65, en), '1:05');
    expect(AppFormatters.duration(3661, fr), '1:01:01');
    expect(AppFormatters.date(DateTime(2026, 12, 1), fr), contains('2026'));
  });
}
