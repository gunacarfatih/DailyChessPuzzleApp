class SocialPage<T> {
  SocialPage({
    required this.page,
    required this.pageSize,
    required this.hasNextPage,
    required List<T> items,
  }) : items = List<T>.unmodifiable(items);

  final int page;
  final int pageSize;
  final bool hasNextPage;
  final List<T> items;

  factory SocialPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parser,
  ) {
    return SocialPage<T>(
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      hasNextPage: json['hasNextPage'] as bool,
      items: (json['items'] as List)
          .map((item) => parser(Map<String, dynamic>.from(item as Map)))
          .toList(),
    );
  }
}
