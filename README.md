# WoW Forever 自建插件合集

《魔兽世界："无限"》（WoW: Forever 1.60.1，接口 16001）的自制插件与汉化补丁合集。
全部为独立模块，**不修改任何第三方插件原文件**，主插件升级时不会被覆盖。

- 平台：macOS（Windows 客户端路径同理，把 `_forever_` 换成本机安装目录）
- 依赖基座：EasyAuction、GearInsight_Forever、Baganator、SharpiesGearJudge（需自行安装）
- 更新记录：[CHANGELOG.md](CHANGELOG.md)
- 协作约定：[AGENTS.md](AGENTS.md)（改代码前先读）

## 目录结构

```
WOW/
├── AHProfitExport/            # 拍卖行专业利润导出
├── EA2GIBridge/               # EasyAuction → GearInsight 价格桥
├── GI_BaganatorCompat/        # GI 清背包按钮 · Baganator 兼容层
├── EA_ShiftTotal/             # EasyAuction 括号总价（真身，实际放 EasyAuction/ 下）
├── SharpieSpecArrows/         # Sharpie 三系箭头（独立一级插件）
├── SharpieOffspecToast/       # 副天赋拾取蓝框提示（独立一级插件）
├── SharpieLevelWeights/       # 练级权重矫正（护甲/敏捷/抗性）
├── QuestieMobFocus/           # Questie 任务单选找怪与刷新点导航
├── MyCNLocale/                # 汉化框架总控
├── MyCNLocale_BuyEmAll/       # 汉化 · 批量购买助手
├── MyCNLocale_Details/        # 汉化 · Details 词条补全
├── MyCNLocale_DetailsPlugins/ # 汉化 · Details 扩展模块
├── MyCNLocale_EasyMarks/      # 汉化 · EasyMarks 标记轮盘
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

## 安装

### 推荐：用脚本

```bash
cd /Users/lizhihui/Workspace/WOW
./install.sh --dry-run   # 先看会动哪些文件
./install.sh             # 备份同名目录后部署到客户端
```

脚本会跳过内容已一致的目录，处理 EA_ShiftTotal 的一级软链，并把被替换的目录备份到
`~/Documents/WoW插件备份/<时间>-install.<唯一后缀>/`。旧目录和软链的备份使用不同名称。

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

3. 三个子插件的摆放：

```bash
cd "/Applications/World of Warcraft/_forever_/Interface/AddOns"

# SharpieSpecArrows / SharpieOffspecToast：直接放一级目录
# （toc 里 ## Dependencies: SharpiesGearJudge）。主插件整包升级不会删掉它们。

# EA_ShiftTotal：仍需树状，真身放进 EasyAuction，再建一级软链
mv EA_ShiftTotal EasyAuction/EA_ShiftTotal
ln -sfn EasyAuction/EA_ShiftTotal EA_ShiftTotal
```

4. 启动游戏，在插件列表里勾选本次新增的条目。首次进游戏后：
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
| `EA_ShiftTotal` | 3.2 | 悬停 EasyAuction 物品时，在「卖店价」「拍卖价（税后）」右侧括号显示背包总价 | `/eat`、`/eat bug`、`/eat test` | EasyAuction |
| `SharpieSpecArrows` | 1.0.0 | 给 Sharpie's Gear Judge 加三系提升箭头（惩戒绿 / 神圣蓝 / 防护橙），覆盖背包角标、roll 框、tooltip | `/sgjarrows` | SharpiesGearJudge |
| `SharpieOffspecToast` | 1.0.0 | 拾取到对副天赋也是提升的装备时弹蓝框卡提示，只提示不装备；绿卡已弹时不重复 | `/sot`、`/sot on/off`、`/sot threshold 3`、`/sot test` | SharpiesGearJudge |
| `SharpieLevelWeights` | 1.0.0 | 只对 Sharpie 练级档生效：护甲×4、敏捷×0.15、耐力×1.25、智力×0.8、火抗 2 分/点，让「−129 护甲换 +7 智力」被判成降级 | `/sgjw`、`/sgjw on/off`、`/sgjw reset`、`/sgjw armor 4` | SharpiesGearJudge |
| `QuestieMobFocus` | 1.0.0 | 在 Questie 追踪器单选任务，点卡片选中附近怪物，点「地图」标记刷新点 | `/qmf` 取消找怪 | Questie |
| `AddonDebugBoard` | 1.0.0 | 小地图按钮打开调试台：Lua 报错（按来源插件分组、可导 BugSack）、自研模块日志（默认手动记录，调试时 `/adb auto on` 全量采集，错误带 debugstack 堆栈）、加载状态、环境信息，一键生成可复制报告 | `/adb`、`/adb report`、`/adb clear`、`/adb log 文字` | — |
| `MyCNLocale` | 1.0.0 | 汉化框架总控：运行时翻译 UI 文本 | — | — |
| `MyCNLocale_BuyEmAll` | 1.0.0 | 汉化「批量购买助手」窗口与二次确认弹窗 | — | MyCNLocale |
| `MyCNLocale_Details` | 1.0.0 | 补全 Details! 中文语言包缺失的 18 条词条 | — | MyCNLocale |
| `MyCNLocale_DetailsPlugins` | 1.0.0 | 汉化 Details 的仇恨 / 首领 / 坦克等英文子模块 | — | MyCNLocale |
| `MyCNLocale_EasyMarks` | 1.0.0 | 汉化 EasyMarks 标记轮盘的按键绑定菜单 | — | MyCNLocale |
| `MyCNLocale_GSE` | 1.0.0 | 补全 GSE 中文语言包零星英文词条 | — | MyCNLocale |
| `MyCNLocale_ItemRack` | 1.0.0 | 汉化 ItemRack 常规设置、自动队列、套装管理与事件换装 | — | MyCNLocale |
| `MyCNLocale_LFG` | 1.0.0 | 运行时汉化 LFG - How It Should Be 的主界面、筛选器、密语收件箱、详情面板与选项窗口 | — | MyCNLocale |
| `MyCNLocale_MBB` | 1.0.0 | 汉化 MinimapButtonButton 系统设置 | — | MyCNLocale |
| `MyCNLocale_SGJ` | 1.0.0 | 为 Sharpie's Gear Judge 注入 525 条缺失的中文词条 | — | MyCNLocale |
| `MyCNLocale_SilverDragon` | 1.0.0 | 汉化 SilverDragon 与其地图覆盖模块的全部设置菜单 | — | MyCNLocale |

## 需要自行安装的第三方主插件

- **EasyAuction** —— `EA_ShiftTotal`、`EA2GIBridge`、`AHProfitExport` 的必要前置
- **GearInsight_Forever** —— `EA2GIBridge`、`GI_BaganatorCompat` 的必要前置
- **Baganator** —— `GI_BaganatorCompat` 使用
- **SharpiesGearJudge** —— `SharpieSpecArrows`、`SharpieOffspecToast` 的必要前置
- 汉化对应插件：BuyEmAllForeverFix、Details、EasyMarksForever、GSE、ItemRackForever、MinimapButtonButton、SilverDragon、LFG - How It Should Be

以上请从 CurseForge 或新手盒子获取。第三方插件的版权归各原作者所有，本仓库不含任何第三方原文件。

## 改完之后：同步回仓库

每次改完插件（在客户端里调代码，或在仓库里改），跑一次：

```bash
cd /Users/lizhihui/Workspace/WOW
./sync.sh --check   # 检查仓库状态、客户端文件差异和一级软链
./sync.sh           # 游戏 → 仓库 → commit → push
```

- 在客户端中调试后，`sync.sh` 把 `AddOns` 里的新版本覆盖回仓库，自动识别 EA_ShiftTotal 的树状路径
- 无变化会跳过提交；不想推送加 `--no-push`，自定义提交信息加 `-m "..."`
- 反过来在仓库里改完，用 `./install.sh` 部署回客户端
- 两边拉完跑 `./verify-sync.sh` 校验自建模块的内容和 EA_ShiftTotal 的一级软链

## 卸载

```bash
cd "/Applications/World of Warcraft/_forever_/Interface/AddOns"
rm -rf AHProfitExport EA2GIBridge GI_BaganatorCompat MyCNLocale MyCNLocale_* \
       EA_ShiftTotal SharpieSpecArrows SharpieOffspecToast AddonDebugBoard \
       EasyAuction/EA_ShiftTotal \
       SharpiesGearJudge/SharpieSpecArrows SharpiesGearJudge/SharpieOffspecToast
```

删掉软链与真身后，游戏内不会再加载这些模块；对应的 `WTF/Account/<账号>/SavedVariables/` 存档可保留，重新安装即恢复配置。

## 验收状态

本仓库代码为自用脚本，按实际客户端接口编写，**尚未在游戏内全量验收**。涉及界面挂载（Baganator 按钮、背包角标、tooltip 行）的模块，改动后建议先在测试角色上 `/reload` 观察，再上主号使用。改动前请备份 `Interface/AddOns` 与 `WTF`。

## 常见问题

- **`/eagib` 只提示 help** —— 客户端完全重启一次；`/eagib status` 若显示 EasyAuction 未就绪，先到拍卖行扫一次行情。
- **背包箭头跑到格子外面** —— 同格可能同时挂着本模块与 DF 的 `dfbis` 角标，在 `/baganator` 角标自定义里移除 `dfbis` 即可。
- **清背包看不到拍卖价** —— 确认 `EA2GIBridge` 已勾选且桶键为 `forever-<阵营>`，必要时 `/eagib bug` 出诊断报告。
