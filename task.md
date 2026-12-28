# 任务：Flutter 状态管理重构迁移（中等）

## 背景
订单列表页把筛选（status filter）、分页（page）、收藏（favorites）状态散落在 StatefulWidget 的 State 里，详情页另存一份。结果：切筛选后停在旧页码看到空页；在一页收藏、翻页后收藏消失；本地缓存还是旧格式 v1，遇到新格式或损坏缓存直接崩溃。

## 目标
把状态迁到统一状态层（Notifier 模式），单一数据源；页面路由、视觉、公开接口（`OrderController` 的方法与 harness JSON 契约）保持不变。

## 输入 / 输出契约
- 数据：150 条合成订单（seed=19969 固定种子），状态 ∈ pending/paid/shipped/delivered/cancelled，pageSize=12。
- 公开接口：`filter/page/pageSize/total/pageCount/isEmpty/visible/favoriteIds/isFavorite/toggleFavorite/setFilter/setPage/nextPage/prevPage/exportCache/importCache`。
- harness 契约：`tool/harness.dart` 逐行读 JSON 命令（state/setFilter/setPage/next/prev/toggle/export/import/reset），逐行输出 JSON 状态。

## 必须修复的行为
1. 切换筛选自动重置页码到 1。
2. 页码双向钳制（1..pageCount；空结果 page=1、pageCount=0、empty=true）。
3. 收藏全局一致：任意页切换收藏，其他页立即可见；未知 id 忽略。
4. 缓存导出 v2 `{version:2, filter, page, favorites:[...]}`；导入兼容 v1 `{version:1, statusFilter, page, favs:"1,2,3"}` 并迁移；损坏/未知版本/类型错误回默认值且不抛异常，返回 false；导入时收藏去重、剔除不存在的 id、页码钳制。

## 多轮演进（模拟真实反馈轮次）
- 第 1 轮：筛选不重置页码、页码越界空页 → 状态层统一处理。
- 第 2 轮：收藏跨页不一致 → 收藏收进同一 store。
- 第 3 轮：老用户缓存 v1 不能丢、损坏缓存不能崩 → v1→v2 迁移 + 容错回退。

## 不做范围
不换路由/视觉设计；不接真实后端与账号；不引入第三方状态管理包（手写 Notifier，形状可 1:1 映射 Riverpod Notifier / Bloc Cubit）；不做订单增删改。
