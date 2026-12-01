# Heidi · 魔兽世界无限插件整合包

适用于《魔兽世界：无限》1.60.1（接口 16001）。包含 22 个可单独启用的自研插件和简体中文扩展。下文提供 Windows 和 macOS 的安装路径。

## 下载后怎么安装

到 [GitHub 最新发布页](https://github.com/lizhihui0215/wow-heidi/releases/latest) 的 **Assets** 里下载文件。

| 想装什么 | 下载哪个文件 |
|---|---|
| 解压即用，包含金色目标提醒、原生熊爪宏和 HarvestMate | `wow-heidi-…-offline.zip` |
| 安装整合包，包含自研和第三方插件的安装清单 | `wow-forever-pack-…-share.zip` |
| 只手动安装 Heidi 自研模块 | `wow-heidi-…-forever.zip` |

### 安装离线精简版

1. 完全退出游戏，下载 [Heidi 离线精简版](https://github.com/lizhihui0215/wow-heidi/releases/download/v2026.12.01.2/wow-heidi-2026.12.01.2-offline.zip) 并解压。
2. 把解压后的 `AddOns` 放进 `World of Warcraft/_forever_/Interface`。如果已有 `AddOns`，就把里面的三个插件文件夹放进现有目录。
3. 重开游戏，在角色选择界面的「插件」里勾选要用的模块。开启姓名板，再选中一个目标，就能看到金色微闪提醒。德鲁伊可用 `/bearmacro` 设置熊爪宏，采集可用 `/hm`。

整个安装过程只用这一个 ZIP。包内 `README.txt` 有路径示例和更新方法。

### 安装整合包（推荐）

1. 完全退出魔兽世界，再解压 `*-share.zip`。里面有 `WowUp-导入.txt`、`第三方插件来源.md`、`使用说明.txt` 和自研模块 ZIP。
2. 安装 [WowUp with CurseForge](https://wowup.io/download)，在顶部游戏版本里选择 **WoW Forever**。手动指定路径时，选游戏的 `World of Warcraft/_forever_` 目录。
3. 打开 WowUp 的「我的插件 / My Addons」，点工具栏右侧菜单，选择「导入/导出插件 / Import/Export Addons」。打开 `WowUp-导入.txt`，复制全部内容，粘贴后选择「导入 / Import」和「安装 / Install」。清单包含 Heidi 自研模块和 23 个第三方项目。[WowUp 导入指南](https://wowup.io/guide/my-addons/addon-import)
4. 打开 `第三方插件来源.md`。其中 17 个第三方项目通过 [CurseForge 官方客户端](https://www.curseforge.com/download/app) 安装并更新。在客户端同样选 **WoW Forever**。CChatNotifier 无限移植版和 GSE 批量删除工具可从各自维护者处获取，按需安装。
5. 启动游戏，在角色选择界面点「插件」，勾选你要用的模块及其主插件。例如，启用「Questie 任务目标」需要同时启用 **Questie** 和 **QuestieDB**。进游戏后，在 Questie 追踪器里勾选任意任务，即可看到任务目标面板。

### 只装 Heidi 自研模块

- **用 WowUp 安装**时，选中 **WoW Forever**，在「获取插件 / Get Addons」里的「从 URL 安装 / Install from URL」粘贴 `https://github.com/lizhihui0215/wow-heidi`。
- **手动安装**时，完全退出游戏，解压 `wow-heidi-…-forever.zip`，把解压出来的每个插件文件夹放进本机的 `_forever_/Interface/AddOns`。Windows 例如 `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns`，macOS 例如 `/Applications/World of Warcraft/_forever_/Interface/AddOns`。放好后确认目录层级为 `AddOns/QuestieMobFocus/QuestieMobFocus.toc`，再启动游戏。要用某个扩展时，请安装它对应的[第三方主插件](#需要自行安装的第三方主插件)。

### 以后怎么更新

- 通过 **WowUp** 安装的，在 **WoW Forever** 的「我的插件」里刷新列表，找到 `wow-heidi` 并点「更新 / Update」。已导入的第三方项目也在这里更新，首次导入一次即可。
- 通过 **CurseForge** 安装的，在 CurseForge 的 **WoW Forever** 插件列表里更新。每个第三方插件继续使用安装它的管理器更新。
- **手动安装**的，从 [GitHub 最新发布页](https://github.com/lizhihui0215/wow-heidi/releases/latest) 下载新的 `*-forever.zip`，退出游戏后替换对应插件文件夹。角色和插件设置保存在 `WTF`，更新只操作 `AddOns`。

如果角色选择界面找不到 Heidi 模块，先确认文件夹放在 **`_forever_`** 的 `AddOns` 里，再完全退出并重启游戏。若插件列表提示「缺少依赖」，按提示安装并启用对应主插件。

[更新记录](CHANGELOG.md) · [开发与协作约定](AGENTS.md)

## 目录结构

```
WOW/
├── AHProfitExport/            # 拍卖行专业利润导出
├── EA2GIBridge/               # EasyAuction → GearInsight 价格桥
├── GI_BaganatorCompat/        # GI 清背包按钮 · Baganator 兼容层
├── EA_ShiftTotal/             # EasyAuction 括号总价（独立一级插件）
├── SharpieSpecArrows/         # Sharpie 三系箭头（独立一级插件）
├── SharpieOffspecToast/       # 副天赋拾取蓝框提示（独立一级插件）
├── SharpieLevelWeights/       # 练级权重矫正（护甲/敏捷/抗性）
├── QuestieMobFocus/           # Questie 多任务目标与导航
├── NativeBearMacro/          # 原生熊形态按钮宏
├── MyCNLocale/                # 汉化框架总控
├── MyCNLocale_BuyEmAll/       # 汉化 · 批量购买助手
├── MyCNLocale_Details/        # 汉化 · Details 词条补全
├── MyCNLocale_DetailsPlugins/ # 汉化 · Details 扩展模块
├── MyCNLocale_EasyMarks/      # 汉化 · EasyMarks 标记轮盘
├── MyCNLocale_FDJ/            # 汉化 · Forever Dungeon Journal
├── MyCNLocale_GSE/            # 汉化 · GSE 一键宏
├── MyCNLocale_ItemRack/       # 汉化 · ItemRack 一键换装
├── MyCNLocale_LFG/            # 汉化 · 寻求组队增强（LFG - How It Should Be）
├── MyCNLocale_MBB/            # 汉化 · 小地图图标收纳
├── MyCNLocale_SGJ/            # 汉化 · Sharpie 装备评分
├── MyCNLocale_SilverDragon/   # 汉化 · SilverDragon 稀有怪
├── AddonDebugBoard/           # 调试台：小地图按钮 + 错误/输出/状态/报告
├── CHANGELOG.md
└── README.md
```

## 从源码安装（开发用）

### 推荐：用脚本

```bash
cd /Users/lizhihui/Workspace/WOW
./install.sh --dry-run   # 先看会动哪些文件
./install.sh             # 备份同名目录后部署到客户端
```

安装脚本把各模块装为一级目录，跳过一致的目录，并把替换的内容备份到
`~/Documents/WoW插件备份/<时间>-install.<唯一后缀>/`。旧版 EA_ShiftTotal 的目录和软链会分别备份。

常用参数：

```bash
./install.sh --game "/Applications/World of Warcraft/_forever_"   # 指定客户端
./install.sh --uninstall                                          # 从客户端移除（先备份）
./install.sh --no-backup                                          # 不备份（慎用）
```

### 手动安装

1. 完全退出游戏客户端（`/reload` 不会重新扫描新增目录）。
2. 把本仓库内每个插件目录复制到：

```
/Applications/World of Warcraft/_forever_/Interface/AddOns/
```

3. 启动游戏，在插件列表里勾选本次新增的条目。首次进游戏后：
   - `/eagib status` —— 确认 EasyAuction 与 GearInsight 两边就绪
   - `/ahprofit` —— 导出专业利润，之后 `/reload` 存盘
   - `/sgjarrows` —— 查看三系箭头状态
   - `/sot` —— 查看副天赋拾取提示状态（`/sot test` 可弹一张演示卡）
   - `/adb` —— 打开调试台；出问题时点「生成报告」整段复制发我

## 插件清单

| 目录 | 版本 | 作用 | 命令 | 依赖 |
|---|---|---|---|---|
| `AHProfitExport` | — | 导出 EasyAuction 专业利润表到 `AHProfitExportDB`，需 `/reload` 存盘 | `/ahprofit` | EasyAuction |
| `EA2GIBridge` | 1.0.0 | 把 EasyAuction 单件行情写入 GearInsight 的 scan 价槽位，清背包按真实拍卖价排序 | `/eagib`、`/eagib status`、`/eagib bug` | EasyAuction、GearInsight_Forever |
| `GI_BaganatorCompat` | 1.0.0 | 把 GearInsight 的「清背包 / 卖垃圾」按钮挂到任意皮肤的 Baganator 背包窗口 | `/gibc` | GearInsight_Forever、Baganator |
| `EA_ShiftTotal` | 3.2.1 | 悬停 EasyAuction 物品时，在「卖店价」「拍卖价（税后）」右侧括号显示背包总价 | `/eat`、`/eat bug`、`/eat test` | EasyAuction |
| `SharpieSpecArrows` | 1.0.0 | 给 Sharpie's Gear Judge 加三系提升箭头（惩戒绿 / 神圣蓝 / 防护橙），覆盖背包角标、roll 框、tooltip | `/sgjarrows` | SharpiesGearJudge |
| `SharpieOffspecToast` | 1.0.0 | 拾取到对副天赋也是提升的装备时弹蓝框卡提示，只提示不装备；绿卡已弹时不重复 | `/sot`、`/sot on/off`、`/sot threshold 3`、`/sot test` | SharpiesGearJudge |
| `SharpieLevelWeights` | 1.0.0 | 只对 Sharpie 练级档生效：护甲×4、敏捷×0.15、耐力×1.25、智力×0.8、火抗 2 分/点，让「−129 护甲换 +7 智力」被判成降级 | `/sgjw`、`/sgjw on/off`、`/sgjw reset`、`/sgjw armor 4` | SharpiesGearJudge |
| `QuestieMobFocus` | 1.10.3 | 在 Questie 追踪器勾选多个任务，面板按任务名分组显示目标。左键图标选中附近的怪物或 NPC 并尝试打团队标记，右键导航到已知位置。支持对话、护送和交任务，脱战可拖动标题栏并按角色保存位置。点击追踪器上方的「刷新距离」手动显示任务距离。当前选中目标的可见姓名板上方显示轻微闪动的金色菱形。任务组旁的「喊人」左键默认发组队邀请到 1、3、5 频道，右键设置频道、通用喊话或单任务喊话，支持 {任务链接}、{任务名}、{区域}、{进度} | `/qmf` 清除勾选，`/qmf reset` 重置位置，`/qmf 标记 开` 或 `/qmf 标记 关` 切换团队标记 | Questie、QuestieDB |
| `NativeBearMacro` | 1.0.0 | 支持在德鲁伊原生熊形态按钮上使用自定义宏 | `/bearmacro` | — |
| `AddonDebugBoard` | 1.2.0 | 小地图按钮打开调试台：Lua 报错（按来源插件分组、可导 BugSack）、自研模块日志（默认手动记录，调试时 `/adb auto on` 全量采集，错误带 debugstack 堆栈）、加载状态、环境信息，一键生成可复制报告 | `/adb`、`/adb report`、`/adb clear`、`/adb log 文字` | — |
| `MyCNLocale` | 1.0.0 | 汉化框架总控：运行时翻译 UI 文本 | — | — |
| `MyCNLocale_BuyEmAll` | 1.0.0 | 汉化「批量购买助手」窗口与二次确认弹窗 | — | MyCNLocale |
| `MyCNLocale_Details` | 1.0.0 | 补全 Details! 中文语言包缺失的 18 条词条 | — | MyCNLocale |
| `MyCNLocale_DetailsPlugins` | 1.0.0 | 汉化 Details 的仇恨 / 首领 / 坦克等英文子模块 | — | MyCNLocale |
| `MyCNLocale_EasyMarks` | 1.0.0 | 汉化 EasyMarks 标记轮盘的按键绑定菜单 | — | MyCNLocale |
| `MyCNLocale_FDJ` | 1.0.1 | 补全 Forever Dungeon Journal 的副本任务中文内容 | — | MyCNLocale |
| `MyCNLocale_GSE` | 1.0.0 | 补全 GSE 中文语言包零星英文词条 | — | MyCNLocale |
| `MyCNLocale_ItemRack` | 1.0.0 | 汉化 ItemRack 常规设置、自动队列、套装管理与事件换装 | — | MyCNLocale |
| `MyCNLocale_LFG` | 1.0.1 | 运行时汉化 LFG - How It Should Be 的主界面、筛选器、密语收件箱、详情面板与选项窗口 | — | MyCNLocale |
| `MyCNLocale_MBB` | 1.0.0 | 汉化 MinimapButtonButton 系统设置 | — | MyCNLocale |
| `MyCNLocale_SGJ` | 1.0.0 | 为 Sharpie's Gear Judge 注入 525 条缺失的中文词条 | — | MyCNLocale |
| `MyCNLocale_SilverDragon` | 1.0.1 | 汉化 SilverDragon 与其地图覆盖模块的全部设置菜单 | — | MyCNLocale |

## 需要自行安装的第三方主插件

- **EasyAuction** —— `EA_ShiftTotal`、`EA2GIBridge`、`AHProfitExport` 的必要前置
- **GearInsight_Forever** —— `EA2GIBridge`、`GI_BaganatorCompat` 的必要前置
- **Baganator** —— `GI_BaganatorCompat` 使用
- **SharpiesGearJudge** —— `SharpieSpecArrows`、`SharpieOffspecToast` 的必要前置
- **Questie、QuestieDB** —— `QuestieMobFocus` 的任务与坐标数据
- 汉化对应插件：BuyEmAllForeverFix、Details、EasyMarksForever、GSE、ItemRackForever、MinimapButtonButton、SilverDragon、LFG - How It Should Be

以上请从 CurseForge 或新手盒子获取。第三方插件的版权归各原作者所有，本仓库不含任何第三方原文件。

## 改完之后：同步回仓库

每次改完插件（在客户端里调代码，或在仓库里改），跑一次：

```bash
cd /Users/lizhihui/Workspace/WOW
./sync.sh --check   # 检查仓库状态与客户端文件差异
./sync.sh           # 游戏 → 仓库 → commit → push
```

- 在客户端中调试后，`sync.sh` 把 `AddOns` 里的新版本覆盖回仓库，兼容读取 EA_ShiftTotal 的旧版路径
- 无变化会跳过提交；不想推送加 `--no-push`，自定义提交信息加 `-m "..."`
- 反过来在仓库里改完，用 `./install.sh` 部署回客户端
- 两边拉完跑 `./verify-sync.sh` 校验自建模块的内容和 EA_ShiftTotal 的独立目录

## 卸载

```bash
./install.sh --uninstall
```

卸载脚本先备份插件文件。重新安装时可以继续使用游戏里的插件设置。

## 验收状态

本仓库代码为自用脚本，按实际客户端接口编写，**尚未在游戏内全量验收**。涉及界面挂载（Baganator 按钮、背包角标、tooltip 行）的模块，改动后建议先在测试角色上 `/reload` 观察，再上主号使用。改动前请备份 `Interface/AddOns` 与 `WTF`。

## 常见问题

- **`/eagib` 只提示 help** —— 客户端完全重启一次；`/eagib status` 若显示 EasyAuction 未就绪，先到拍卖行扫一次行情。
- **背包箭头跑到格子外面** —— 同格可能同时挂着本模块与 DF 的 `dfbis` 角标，在 `/baganator` 角标自定义里移除 `dfbis` 即可。
- **清背包看不到拍卖价** —— 确认 `EA2GIBridge` 已勾选且桶键为 `forever-<阵营>`，必要时 `/eagib bug` 出诊断报告。
