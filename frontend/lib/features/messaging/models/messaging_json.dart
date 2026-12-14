Map<String, dynamic> messagingMap(Object? value) {
  if (value is! Map) {
    throw const FormatException('Invalid messaging object');
  }

  return Map<String, dynamic>.from(value);
}

DateTime messagingDate(Object? value) =>
    DateTime.parse(value as String).toUtc();

DateTime? messagingNullableDate(Object? value) =>
    value == null ? null : messagingDate(value);

List<T> messagingList<T>(
  Object? value,
  T Function(Map<String, dynamic>) parser,
) {
  if (value is! List) {
    throw const FormatException('Invalid messaging list');
  }

  return List<T>.unmodifiable(value.map((item) => parser(messagingMap(item))));
}
