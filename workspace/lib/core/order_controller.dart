import 'dart:convert';

import 'order.dart';

/// BEFORE the migration: state scattered across the list page.
/// Known defects (the task is to fix these by migrating to one store):
///  1. setFilter does not reset the page -> can land on an empty page.
///  2. Favorites are kept per page -> toggling on one page is invisible
///     on another; the detail page and list page disagree.
///  3. Cache is v1 only and importCache throws on v2 / corrupt input.
///  4. setPage does not clamp the upper bound.
class OrderController {
  final List<Order> orders;
  OrderController({List<Order>? orders}) : orders = orders ?? generateOrders();

  String filter = allFilter;
  int page = 1;
  final int pageSize = 12;
  final Map<int, Set<int>> _favoritesByPage = {};

  List<Order> get filtered => filter == allFilter
      ? orders
      : orders.where((o) => o.status == filter).toList();
  int get total => filtered.length;
  int get pageCount => total == 0 ? 0 : (total + pageSize - 1) ~/ pageSize;
  bool get isEmpty => total == 0;
  List<Order> get visible {
    final start = (page - 1) * pageSize;
    if (start >= total) return const [];
    final end = start + pageSize > total ? total : start + pageSize;
    return filtered.sublist(start, end);
  }

  List<int> get favoriteIds =>
      (_favoritesByPage[page] ?? const <int>{}).toList()..sort();
  bool isFavorite(int id) => _favoritesByPage[page]?.contains(id) ?? false;
  void toggleFavorite(int id) {
    final set = _favoritesByPage.putIfAbsent(page, () => <int>{});
    set.contains(id) ? set.remove(id) : set.add(id);
  }

  void setFilter(String value) {
    filter = value; // defect 1: page not reset
  }

  void setPage(int value) {
    page = value < 1 ? 1 : value; // defect 4: no upper clamp
  }

  void nextPage() => setPage(page + 1);
  void prevPage() => setPage(page - 1);

  String exportCache() => jsonEncode({
    'version': 1,
    'statusFilter': filter,
    'page': page,
    'favs': favoriteIds.join(','),
  });

  bool importCache(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>; // defect 3: throws
    if (data['version'] != 1) {
      throw FormatException('unsupported cache version: ${data['version']}');
    }
    filter = data['statusFilter'] as String;
    page = (data['page'] as num).toInt();
    final favs = (data['favs'] as String)
        .split(',')
        .where((e) => e.isNotEmpty)
        .map(int.parse)
        .toSet();
    _favoritesByPage[page] = favs;
    return true;
  }
}
