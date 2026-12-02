import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Locale aware display formatting for values shown in the app.
/// API dates and puzzle timing calculations remain unchanged.
class AppFormatters {
  const AppFormatters._();

  static String date(DateTime value, Locale locale) =>
      DateFormat.yMMMd(locale.toString()).format(value);

  static String dateTime(DateTime value, Locale locale) =>
      DateFormat.yMMMd(locale.toString()).add_jm().format(value.toLocal());

  static String integer(num value, Locale locale) =>
      NumberFormat.decimalPattern(locale.toString()).format(value);

  static String decimal(num value, Locale locale, {int decimalDigits = 2}) =>
      NumberFormat.decimalPatternDigits(
        locale: locale.toString(),
        decimalDigits: decimalDigits,
      ).format(value);

  static String percent(double value, Locale locale) =>
      NumberFormat.percentPattern(locale.toString()).format(value);

  static String percentValue(num value, Locale locale) =>
      percent(value / 100, locale);

  /// Formats numeric arguments already interpolated by generated ARB methods.
  static String formatNumbersInText(
    String text,
    Iterable<int> values,
    Locale locale,
  ) {
    var formatted = text;
    final uniqueValues = values.toSet().toList()
      ..sort(
        (first, second) =>
            second.toString().length.compareTo(first.toString().length),
      );

    for (final value in uniqueValues) {
      final localized = integer(value, locale);
      if (localized == value.toString()) continue;

      final pattern = RegExp(
        '(?<!\\d)${RegExp.escape(value.toString())}(?!\\d)',
      );
      formatted = formatted.replaceAll(pattern, localized);
    }

    return formatted;
  }

  static String duration(int seconds, Locale locale) {
    final safeSeconds = seconds < 0 ? 0 : seconds;
    final hours = safeSeconds ~/ 3600;
    final minutes = (safeSeconds % 3600) ~/ 60;
    final remainingSeconds = safeSeconds % 60;
    final numberFormat = NumberFormat('00', locale.toString());

    if (hours > 0) {
      return '${NumberFormat.decimalPattern(locale.toString()).format(hours)}:'
          '${numberFormat.format(minutes)}:${numberFormat.format(remainingSeconds)}';
    }

    return '${NumberFormat.decimalPattern(locale.toString()).format(minutes)}:'
        '${numberFormat.format(remainingSeconds)}';
  }
}
