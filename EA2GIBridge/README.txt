EA2GIBridge · EasyAuction → GearInsight 价格桥
================================================

作用
----
只读 EasyAuctionAPI 的单件行情（优先 market 行情估计，退回 price 最近报价），
写入 GearInsight 的 scan（拍卖行扫描价）槽位。
这样 GearInsight 清背包 / 拍卖比标签 / 路线取价时，“拍卖价”一档才有数据。

收集范围（ID 去重后统一写入 scan 桶）
------------------------------------
1. 当前背包（0 ~ NUM_BAG_SLOTS）
2. 银行（银行主体 + 已开银行格，银行打开时才读得到）
3. 已学专业配方：成品 + 材料
   - 现代 C_TradeSkillUI 优先；退回旧版 TradeSkill / Craft 接口
   - 专业数据未就绪（窗口未打开 / 接口不可用）时该来源静默留空

边界
----
- 独立子插件，不修改 EasyAuction / GearInsight 任何原文件。
- 两边任一未就绪时静默退出，不报错。
- 无报价 / 空簿的物品跳过，不写 0、不删除已有记录。
- 不写本地存档（无状态）。
- 桶名兜底：本服 GetRealmName() 可能返回空串，导致 GI 的价格桶键为空、读写全被跳过；
  本桥在运行时包一层 Prices.Bucket，官方服务器名接口取不到时回退归一化名，再取不到用
  固定 "forever"，保证同阵营所有角色共享同一桶（不用角色全名后缀，避免各存一桶）。
  仅在内存里包函数，不改 GI 存档与原文件。

触发时机
--------
- 登录进入世界 3 秒后
- 背包变动（BAG_UPDATE_DELAYED，5 秒节流）
- 银行打开后 2 秒（BANKFRAME_OPENED）
- 专业窗口打开后 2 秒（TRADE_SKILL_SHOW；本服无 CRAFT_SHOW 事件）
- 拍卖行关门后 2 秒（AUCTION_HOUSE_CLOSED）
- 每 60 秒兜底重刷一次

首次启用
--------
新放进 AddOns 的文件夹需要完全重启客户端（或退回角色选择界面刷新插件列表）才会被发现；
单纯 /rl 不会重新扫描目录。重启后在角色选择界面的插件列表里确认 EA2GI Bridge 已勾选。

命令
----
/eagib          立即同步并打印：总数 / 背包 / 银行 / 配方材料 / 写入 / 跳过
/eagib status   查看两边就绪状态与上次同步统计（按来源拆分）
/eagib bug      生成完整诊断并写入 BugSack 面板（/eagib report 同义）；
                BugSack 不可用时弹自带可复制窗口（Ctrl+A / Ctrl+C 全选复制）。
                报告含：插件加载态、GI 价格桶条数、EA API 就绪与行情计数、
                桥自身统计、背包最多 20 件物品的商人价 / EA 报价 / GI scan·manual / 兼容层 AHPrice 逐项对比。

价格口径
--------
- 单价，单位：铜
- 取值顺序：market 行情估计 → price 最近报价 → rivalMin 对手最低挂单 → min 全场最低挂单；不取自己的挂单 ownMin
- 样本数：record.scans，缺省 bookQuantity，再缺省记 1
- 时间戳：updated → seen → bookUpdated（缺省记当前时间）
- 银行格编号按 NUM_BAG_SLOTS + i（经典口径）；银行主体容器常读，银行格仅在银行打开时可读

安装
----
把本文件夹整体放进 Interface/AddOns，重载界面即可；无需勾选额外依赖。
生效前提：先到拍卖行用 EasyAuction 跑过扫描；没扫到价的物品仍回退商人价/估算。
