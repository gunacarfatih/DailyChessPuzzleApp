import 'profile_history_item.dart';

class ProfileHistoryResponse {
  final int page;
  final int pageSize;
  final int total;
  final List<ProfileHistoryItem> items;

  ProfileHistoryResponse({
    required this.page,
    required this.pageSize,
    required this.total,
    required List<ProfileHistoryItem> items,
  }) : items = List.unmodifiable(items);

  factory ProfileHistoryResponse.fromJson(Map<String, dynamic> json) {
    return ProfileHistoryResponse(
      page: (json['page'] as num).toInt(),
      pageSize: (json['pageSize'] as num).toInt(),
      total: (json['total'] as num).toInt(),
      items: (json['items'] as List)
          .map(
            (item) => ProfileHistoryItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
    );
  }

  int get totalPages {
    if (pageSize <= 0 || total <= 0) return 0;

    return (total + pageSize - 1) ~/ pageSize;
  }

  bool get hasNextPage => page < totalPages && page < 10000;

  bool get hasPreviousPage => page > 1;

  int? get nextPage => hasNextPage ? page + 1 : null;

  int? get previousPage => hasPreviousPage ? page - 1 : null;

  bool get isEmpty => items.isEmpty;

  bool get isNotEmpty => items.isNotEmpty;
}
