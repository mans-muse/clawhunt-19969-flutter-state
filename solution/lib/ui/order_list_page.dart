import 'package:flutter/material.dart';

import '../core/order.dart';
import '../core/order_store.dart';

/// AFTER: the page is a pure view of [OrderStore]. It holds no order
/// state of its own, so list and detail pages can never disagree.
class OrderListPage extends StatefulWidget {
  final OrderStore store;
  const OrderListPage({super.key, required this.store});
  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  OrderStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    store.addListener(_onStoreChanged);
  }

  @override
  void dispose() {
    store.removeListener(_onStoreChanged);
    super.dispose();
  }

  void _onStoreChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: Column(
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final f in [allFilter, ...orderStatuses])
                ChoiceChip(
                  label: Text(f),
                  selected: store.filter == f,
                  onSelected: (_) => store.setFilter(f),
                ),
            ],
          ),
          Expanded(
            child: store.isEmpty
                ? const Center(child: Text('No orders'))
                : ListView(
                    children: [
                      for (final o in store.visible)
                        ListTile(
                          title: Text('Order #${o.id} - ${o.status}'),
                          subtitle: Text(o.customer),
                          trailing: IconButton(
                            icon: Icon(
                              store.isFavorite(o.id)
                                  ? Icons.star
                                  : Icons.star_border,
                            ),
                            onPressed: () => store.toggleFavorite(o.id),
                          ),
                        ),
                    ],
                  ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: store.prevPage,
              ),
              Text('${store.page} / ${store.pageCount}'),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: store.nextPage,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
