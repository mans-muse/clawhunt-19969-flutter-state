import 'package:flutter/material.dart';

import '../core/order.dart';
import '../core/order_controller.dart';

/// BEFORE: the page owns filter/page/favorites in its State object.
/// The detail page keeps its own copy, so the two disagree.
class OrderListPage extends StatefulWidget {
  const OrderListPage({super.key});
  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  final controller = OrderController();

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
                  selected: controller.filter == f,
                  onSelected: (_) => setState(() => controller.setFilter(f)),
                ),
            ],
          ),
          Expanded(
            child: controller.isEmpty
                ? const Center(child: Text('No orders'))
                : ListView(
                    children: [
                      for (final o in controller.visible)
                        ListTile(
                          title: Text('Order #${o.id} - ${o.status}'),
                          subtitle: Text(o.customer),
                          trailing: IconButton(
                            icon: Icon(
                              controller.isFavorite(o.id)
                                  ? Icons.star
                                  : Icons.star_border,
                            ),
                            onPressed: () =>
                                setState(() => controller.toggleFavorite(o.id)),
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
                onPressed: () => setState(controller.prevPage),
              ),
              Text('${controller.page} / ${controller.pageCount}'),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(controller.nextPage),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
