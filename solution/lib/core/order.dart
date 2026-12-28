/// Synthetic order model + deterministic data set (seed 19969).
/// Pure Dart: no Flutter imports, so the core is testable with `dart run`.
class Order {
  final int id;
  final String status; // pending | paid | shipped | delivered | cancelled
  final int totalCents;
  final String customer;
  const Order(this.id, this.status, this.totalCents, this.customer);
  Map<String, Object?> toJson() => {
    'id': id,
    'status': status,
    'totalCents': totalCents,
    'customer': customer,
  };
}

const orderStatuses = ['pending', 'paid', 'shipped', 'delivered', 'cancelled'];
const allFilter = 'all';

/// 150 orders from a fixed-seed LCG. Same seed => same data on every run,
/// in workspace and solution alike (golden-sample comparisons rely on this).
List<Order> generateOrders({int seed = 19969, int count = 150}) {
  var s = seed & 0x7fffffff;
  int next() {
    s = (s * 1103515245 + 12345) & 0x7fffffff;
    return s;
  }

  return List.generate(count, (i) {
    final status = orderStatuses[next() % orderStatuses.length];
    final total = 500 + next() % 49500;
    return Order(i + 1, status, total, 'customer-${(next() % 40) + 1}');
  });
}
