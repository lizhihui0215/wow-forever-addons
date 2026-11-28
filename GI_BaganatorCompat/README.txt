GI Baganator Buttons Compat · 清背包按钮 Baganator 兼容层
============================================================

作用
----
GearInsight 自带的「清背包 / 卖垃圾」按钮，原本按精确帧名 + 皮肤后缀去匹配 Baganator 窗口，
名单里漏了 blizzard_black 等皮肤，导致按钮贴不到 Baganator 边上。

本独立子插件按帧名通配扫描 Baganator 背包帧（Single / Category 两种视图，
排除银行、公会、角色选择、货币面板），复用 GearInsight 自己的 Attach 与摆放逻辑挂上按钮。

边界
----
- 独立子插件，不修改 GearInsight / Baganator 任何原文件。
- 只读 _G.GearInsightForever.BagButtons 暴露的 HOSTS / byHost / Attach。
- 找不到 GI 自带的 baganator 摆放定义时，用同款侧边摆放兜底，不报错。
- 清背包 / 卖垃圾面板本身是按需加载：第一次打开过对应页面后，按钮才会带上功能；
  没加载前补扫会自动跳过，后续开包 / 开商人时再补挂。

触发时机
--------
- 登录进入世界、背包变动、商人开/关、脱战后 0.5 秒补扫一次
- hook 了 ToggleAllBags / OpenAllBags / ToggleBackpack / OpenBackpack / ToggleBag，
  Baganator 帧第一次开包才建也能补挂上

命令
----
/gibc          手动补扫一次，并打印累计挂载的背包帧数量
/gibc status   聊天框状态诊断：GI / BagButtons 就绪态、HasTrash / HasSell、按钮开关、
               匹配到的 Baganator 背包帧（含是否显示 / 是否已挂）、挂载报错
/gibc bug      生成详细诊断并写入 BugSack 面板（/gibc report 同义）；
               BugSack 不可用时弹自带可复制窗口（Ctrl+A / Ctrl+C 全选复制）。
               报告含：插件加载态与版本、GI 命名空间字段、HOSTS 定义、
               全部 Baganator_* 帧清单（背包/银行/公会/角色选择/货币，含显示、可见、
               尺寸、父帧、是否已挂）、已挂载按钮组、挂载计数与报错。

预载说明
--------
清背包 / 卖垃圾面板是按需加载（LOD）。兼容模块在补扫前会主动调 GI 的 BagLoad 预载一次，
绕过「子模块没加载就不挂按钮」的早退判断；预载失败不影响后续重试。

首次启用
--------
新放进 AddOns 的文件夹需要完全重启客户端（或退回角色选择界面刷新插件列表）才会被发现；
单纯 /rl 不会重新扫描目录。重启后在角色选择界面插件列表里确认本插件已勾选。

排查顺序
--------
1. 输 /gibc，若命令不认 → 本插件没被客户端发现，完全退出重进。
2. 输 /gibc bug，把 BugSack（或自带窗口）里整段诊断贴回：
   - GI 全局 / BagButtons 是否存在、各 ns 字段在不在；
   - 匹配到几个 Baganator 背包帧、帧名、显示/可见/尺寸/父帧、是否已挂；
   - 已挂载按钮组状态与挂载报错。
