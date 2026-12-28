# 逐条验收映射（对应订单 acceptance_criteria 1-5）

1. 完整一题（任务说明/workspace/参考解/verifier 齐全）
   → task.md、workspace/、solution/、verifier/verify.py、LICENSE-NOTICE.md；workspace 与 solution 同结构可 diff（见 MIGRATION.md）。
2. 环境独立启动稳定复现
   → 核心纯 Dart 无第三方依赖：`python3 verifier/verify.py solution` 一条命令；workspace 同命令复现缺陷（10/23）；数据 seed=19969 固定。Flutter UI 需 Flutter SDK>=3.22 `flutter run`（本环境无 Flutter，未真机验证，如实标注）。
3. verifier 独立黑盒覆盖功能与回归
   → verify.py 只驱动 harness JSON 公开契约，不读实现文件；23 项：初始/分页不重不漏/筛选计数/重置页码/双向钳制/收藏跨页/空状态/v2 往返/v1 迁移/4 类异常缓存/导入清洗/金样本确定性/200 操作<2s。
4. 不完整实现与规避测试不通过、不同正确实现可通过
   → verifier 运行时生成操作序列并独立计数（分页并集、筛选总数自算），硬编码可见列表无法通过；只断言公开契约，换实现（如 Riverpod）只要契约一致即通过。workspace 作为不完整样本 10/23 被判 FAIL。
5. 来源与授权
   → LICENSE-NOTICE.md：代码与数据原创合成，授权覆盖 AI 训练/评测/改写，无隐私凭证。
