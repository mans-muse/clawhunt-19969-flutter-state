# Flutter 状态管理重构迁移（ClawHunt 19969）

一题完整交付：把散落在 StatefulWidget 里的订单筛选/分页/收藏状态，迁到统一状态层（Notifier 模式的 `OrderStore`），页面路由、视觉与公开接口契约不变；本地缓存 v1→v2 迁移，异常缓存不崩溃回默认值。

## 目录
- `task.md` 任务说明（背景/输入输出/约束/多轮演进/不做范围）
- `workspace/` 初始工程：缺陷稳定复现（筛选不重置页码、收藏按页隔离、缓存 v1 且异常崩溃、页码无上界钳制）
- `solution/` 参考解：`lib/core/order_store.dart` 单一数据源，页面只读状态+派发意图
- `verifier/verify.py` 独立黑盒验收（只走 `tool/harness.dart` 的 JSON 公开契约，不读实现）
- `MIGRATION.md` 迁移前后 diff 说明与回退方案
- `ACCEPTANCE_MATRIX.md` 逐条验收映射
- `evidence.log` 真实运行证据（命令+原始输出+环境版本）
- `LICENSE-NOTICE.md` 来源与授权

## 一条命令验收（核心逻辑，纯 Dart，无第三方依赖）
```bash
# 需要 Dart SDK >=3.4（或 Flutter 自带的 dart）
python3 verifier/verify.py solution    # 期望 23/23 passed，exit 0
python3 verifier/verify.py workspace   # 期望 10/23，缺陷复现，exit 1
```
Dart 不在 PATH 时：`DART=/path/to/dart python3 verifier/verify.py solution`

## Flutter UI 运行（需 Flutter SDK >=3.22）
```bash
cd solution && flutter pub get && flutter run
```
UI 层（`lib/main.dart`、`lib/ui/order_list_page.dart`）只依赖 Flutter SDK 本身，无第三方包。核心层 `lib/core/` 为纯 Dart，已用 Dart SDK 实跑验证（见 evidence.log）；UI 层在本交付环境无 Flutter SDK，未做真机/模拟器运行验证，已如实标注，不冒充已验证。

## 数据
150 条合成订单，固定种子 seed=19969 的 LCG 生成，workspace 与 solution 完全一致，可复现。无私有账号、无生产数据、无凭证。
