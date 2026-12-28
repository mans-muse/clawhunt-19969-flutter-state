import 'dart:convert';

import 'order.dart';

/// AFTER the migration: one store is the single source of truth for
/// filter / page / favorites. Pages only read state and dispatch intents.
/// Hand-rolled Notifier (no third-party dependency); the same shape maps
/// 1:1 onto Riverpod Notifier / Bloc Cubit if the team adopts one later.
class OrderStore {
  final List<Order> orders;
  OrderStore({List<Order>? orders}) : orders = orders ?? generateOrders();

  String _filter = allFilter;
  int _page = 1;
  final int pageSize = 12;
  final Set<int> _favorites = {};
  final List<void Function()> _listeners = [];

  void addListener(void Function() fn) => _listeners.add(fn);
  void removeListener(void Function() fn) => _listeners.remove(fn);
  void _notify() {
    for (final fn in List.of(_listeners)) {
      fn();
    }
  }

  String get filter => _filter;
  int get page => _page;
  List<Order> get filtered => _filter == allFilter
      ? orders
      : orders.where((o) => o.status == _filter).toList();
  int get total => filtered.length;
  int get pageCount => total == 0 ? 0 : (total + pageSize - 1) ~/ pageSize;
  bool get isEmpty => total == 0;
  List<Order> get visible {
    final start = (_page - 1) * pageSize;
    if (start >= total) return const [];
    final end = start + pageSize > total ? total : start + pageSize;
    return filtered.sublist(start, end);
  }

  List<int> get favoriteIds => _favorites.toList()..sort();
  bool isFavorite(int id) => _favorites.contains(id);

  int _clampPage(int value) {
    final maxPage = pageCount == 0 ? 1 : pageCount;
    return value < 1 ? 1 : (value > maxPage ? maxPage : value);
  }

  /// Changing the filter always returns to page 1 (fix for defect 1).
  void setFilter(String value) {
    if (value == _filter) return;
    _filter = value;
    _page = 1;
    _notify();
  }

  void setPage(int value) {
    final clamped = _clampPage(value);
    if (clamped == _page) return;
    _page = clamped;
    _notify();
  }

  void nextPage() => setPage(_page + 1);
  void prevPage() => setPage(_page - 1);

  /// Favorites live in the store, so every page sees the same set
  /// (fix for defect 2).
  void toggleFavorite(int id) {
    if (!orders.any((o) => o.id == id)) return;
    _favorites.contains(id) ? _favorites.remove(id) : _favorites.add(id);
    _notify();
  }

  String exportCache() => jsonEncode({
    'version': 2,
    'filter': _filter,
    'page': _page,
    'favorites': favoriteIds,
  });

  /// Loads v2, migrates v1 ({statusFilter, favs:"1,2,3"}), and falls back
  /// to defaults on corrupt / unknown / wrong-typed input instead of
  /// crashing (fix for defect 3). Returns true iff a cache was applied.
  bool importCache(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return _resetToDefaults();
      final version = data['version'];
      String? filter;
      Object? page;
      Iterable<Object?> favorites;
      if (version == 2) {
        filter = data['filter'] as String?;
        page = data['page'];
        final favs = data['favorites'];
        if (favs is! List) return _resetToDefaults();
        favorites = favs;
      } else if (version == 1) {
        filter = data['statusFilter'] as String?;
        page = data['page'];
        final favs = data['favs'];
        if (favs is! String) return _resetToDefaults();
        favorites = favs
            .split(',')
            .where((e) => e.isNotEmpty)
            .map(int.tryParse);
      } else {
        return _resetToDefaults();
      }
      if (filter == null || page is! num) return _resetToDefaults();
      final validIds = orders.map((o) => o.id).toSet();
      _filter = filter;
      _favorites
        ..clear()
        ..addAll(
          favorites
              .whereType<num>()
              .map((e) => e.toInt())
              .where(validIds.contains),
        );
      _page = _clampPage(page.toInt());
      _notify();
      return true;
    } catch (_) {
      return _resetToDefaults();
    }
  }

  bool _resetToDefaults() {
    _filter = allFilter;
    _page = 1;
    _favorites.clear();
    _notify();
    return false;
  }
}
