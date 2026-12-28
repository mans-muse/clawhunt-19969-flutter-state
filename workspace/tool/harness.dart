/// Black-box harness: JSON lines in, JSON state lines out.
/// This is the public contract the verifier drives; it only uses the
/// public OrderController API, never internals.
/// Commands: state | setFilter{value} | setPage{value} | next | prev |
///           toggle{id} | export | import{value: raw cache string} | reset
import 'dart:convert';
import 'dart:io';

import '../lib/core/order_controller.dart';

Map<String, Object?> snapshot(
  OrderController c, [
  Map<String, Object?> extra = const {},
]) => {
  'filter': c.filter,
  'page': c.page,
  'pageSize': c.pageSize,
  'total': c.total,
  'pageCount': c.pageCount,
  'empty': c.isEmpty,
  'visible': c.visible.map((o) => o.toJson()).toList(),
  'favoriteIds': c.favoriteIds,
  ...extra,
};

Future<void> main() async {
  var c = OrderController();
  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    final req = jsonDecode(line) as Map<String, dynamic>;
    try {
      switch (req['cmd']) {
        case 'state':
          stdout.writeln(jsonEncode(snapshot(c)));
        case 'setFilter':
          c.setFilter(req['value'] as String);
          stdout.writeln(jsonEncode(snapshot(c)));
        case 'setPage':
          c.setPage((req['value'] as num).toInt());
          stdout.writeln(jsonEncode(snapshot(c)));
        case 'next':
          c.nextPage();
          stdout.writeln(jsonEncode(snapshot(c)));
        case 'prev':
          c.prevPage();
          stdout.writeln(jsonEncode(snapshot(c)));
        case 'toggle':
          c.toggleFavorite((req['id'] as num).toInt());
          stdout.writeln(jsonEncode(snapshot(c)));
        case 'export':
          stdout.writeln(jsonEncode(snapshot(c, {'cache': c.exportCache()})));
        case 'import':
          final ok = c.importCache(req['value'] as String);
          stdout.writeln(jsonEncode(snapshot(c, {'importOk': ok})));
        case 'reset':
          c = OrderController();
          stdout.writeln(jsonEncode(snapshot(c)));
        default:
          stdout.writeln(jsonEncode(snapshot(c, {'error': 'unknown_cmd'})));
      }
    } catch (e) {
      stdout.writeln(
        jsonEncode(snapshot(c, {'error': e.runtimeType.toString()})),
      );
    }
  }
}
