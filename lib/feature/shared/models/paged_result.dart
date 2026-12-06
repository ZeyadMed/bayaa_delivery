import '../utils/formatters.dart';

/// Paged `data`: `{ items, page, pageSize, totalItems, totalPages }`.
class PagedResult<T> {
  final List<T> items;
  final int page;
  final int pageSize;
  final int totalItems;
  final int totalPages;

  const PagedResult({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalItems,
    required this.totalPages,
  });

  factory PagedResult.fromJson(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    // Tolerate a bare list too.
    if (data is List) {
      final items = data
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return PagedResult(
        items: items,
        page: 1,
        pageSize: items.length,
        totalItems: items.length,
        totalPages: 1,
      );
    }
    final map = data as Map<String, dynamic>;
    return PagedResult(
      items: (map['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      page: parseInt(map['page'], 1),
      pageSize: parseInt(map['pageSize']),
      totalItems: parseInt(map['totalItems']),
      totalPages: parseInt(map['totalPages'], 1),
    );
  }

  bool get hasMore => page < totalPages;
}
