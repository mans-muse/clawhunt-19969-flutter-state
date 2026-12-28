import 'order.dart';
import 'order_store.dart';

/// Public API kept identical to the workspace version so pages, routes and
/// the harness contract do not change; all state now lives in [OrderStore].
class OrderController {
  final OrderStore store;
  OrderController({List<Order>? orders}) : store = OrderStore(orders: orders);

  List<Order> get orders => store.orders;
  String get filter => store.filter;
  int get page => store.page;
  int get pageSize => store.pageSize;
  List<Order> get filtered => store.filtered;
  int get total => store.total;
  int get pageCount => store.pageCount;
  bool get isEmpty => store.isEmpty;
  List<Order> get visible => store.visible;
  List<int> get favoriteIds => store.favoriteIds;
  bool isFavorite(int id) => store.isFavorite(id);
  void toggleFavorite(int id) => store.toggleFavorite(id);
  void setFilter(String value) => store.setFilter(value);
  void setPage(int value) => store.setPage(value);
  void nextPage() => store.nextPage();
  void prevPage() => store.prevPage();
  String exportCache() => store.exportCache();
  bool importCache(String raw) => store.importCache(raw);
}
