SharpieOffspecToast —— 副天赋拾取提示（独立子插件）
=====================================================

作用
----
拾取/收到/制造出一件可装备的物品时，除了 SharpiesGearJudge 原版对“当前天赋”
弹的绿框卡（点一下可装备），本插件会再用副天赋（双天赋的另一套）的权重重算一遍：

  * 如果这件装备对副天赋也是提升（相对提升 ≥ 阈值，默认 3%），弹一张蓝框卡；
  * 蓝色卡片只提示，点左键也只是关掉，绝不自动装备；
  * 如果当前天赋也是提升，绿卡已经会弹，本插件不重复弹；
  * 主插件把绿卡关掉时（SGJ_Settings.ShowLootToast = false），本插件自动接管，
    避免出现“两边都不提示”的盲区。

为什么单独做成插件
------------------
较早的一个版本是直接改 SharpiesGearJudge 的 LootToast.lua 实现的，副作用是：
主插件一更新就被覆盖、改动也不在 git 里、无法分辨作者版与自改版。
现在原版文件保持只读，功能全部由这个独立子插件接管，升级主插件不受影响。

依赖
----
必须启用 SharpiesGearJudge（.toc 里是硬依赖）。本插件只读取它的接口：
  HasDualSpec / WithSpecGroup / GetWeightsForGroup / GetActiveSpecGroup
  GetComparisonSlot / EvaluateUpgrade / GetBestOwnedGear / IsItemUsable
  SpecGroupName / PrettyNames / VERDICT_EPS

安装（树状 + 一级软链，客户端只扫 AddOns 一级目录）
--------------------------------------------------
  Interface/AddOns/SharpiesGearJudge/SharpieOffspecToast/   ← 真身
  Interface/AddOns/SharpieOffspecToast -> SharpiesGearJudge/SharpieOffspecToast

在仓库根目录执行 ./install.sh 即按上面结构部署（会先备份同名目录）。

命令
----
  /sot              查看状态与当前阈值
  /sot on | off     开关本插件
  /sot threshold 3  设阈值（百分比，0 = 只要有一点点提升就弹）
  /sot test         拿已装备的头盔演示一张蓝卡
  /sot debug        打开/关闭调试输出（判定失败时打印原因）
  /offspec          等价于 /sot

设置保存在 SavedVariables/SharpieOffspecToast.lua：
  Enabled / Threshold / ShowSeconds / MaxShown / Verbose

注意
----
* 只有开了双天赋（两套天赋组）才会工作；单天赋时静默不动作。
* 副天赋的对比基线不是“身上穿的”（那是主天赋的装备），而是该天赋自己
  “目前拥有/可用的最好装备” (MSC.GetBestOwnedGear)，与主插件 tooltip 的
  “副天赋”那一行口径一致。
* 蓝卡显示在当前屏幕上方，绿卡堆叠的下方（起点 y = -280），避免两张卡重叠。
* 新增目录后需要完全退出客户端再启动，/reload 不会加载新插件。
