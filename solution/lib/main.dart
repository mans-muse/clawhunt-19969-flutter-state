import 'package:flutter/material.dart';

import 'core/order_store.dart';
import 'ui/order_list_page.dart';

void main() {
  // One store for the whole app; routes and visuals are unchanged.
  final store = OrderStore();
  runApp(MaterialApp(home: OrderListPage(store: store)));
}
