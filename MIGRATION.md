# 迁移说明（workspace → solution）

## 结构 diff
- 新增 `solution/lib/core/order_store.dart`：`OrderStore` 单一数据源（filter/page/favorites + listeners）。
- `order_controller.dart`：公开 API 不变，内部改为委托 store（页面与 harness 零改动契约）。
- `lib/ui/order_list_page.dart`：页面不再持有订单状态，initState 订阅 store、dispose 取消订阅，build 只读 store。
- `lib/main.dart`：创建唯一 store 并注入页面。
- `order.dart`（数据生成）、`tool/harness.dart`（契约）、`pubspec.yaml` 两边一致，可直接 diff。

## 行为修复对照
| 缺陷 | workspace | solution |
|---|---|---|
| 筛选不重置页码 | setFilter 只改 filter | setFilter 同时 page=1 |
| 页码无上界 | setPage(999) 停在 999 空页 | 钳制到 pageCount |
| 收藏按页隔离 | Map<page, Set> | store 内全局 Set |
| 缓存 v1 且异常崩溃 | importCache 抛 FormatException | v1 迁移、v2 直读、异常回默认返回 false |

## 回退方案
公开接口未变，回退只需把 `order_controller.dart` 与 UI 换回 workspace 版本；缓存方面 v2 写入后旧版读不了（旧版只认 v1），回退前需先用 v1 格式导出或接受收藏/筛选重置——这是迁移的单向点，已在此明示。
