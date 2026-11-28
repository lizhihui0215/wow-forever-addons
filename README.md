# WoW Forever 自建插件合集

《魔兽世界："无限"》（WoW: Forever 1.60.1，接口 16001）的自制插件与汉化补丁。
全部为自建模块，**不修改任何第三方插件原文件**，主插件更新时不会被覆盖。

## 安装

1. 完全退出游戏客户端。
2. 把本仓库中除 README 外的每个目录，复制到：

```
/Applications/World of Warcraft/_forever_/Interface/AddOns/
```

3. 两个「子插件」按树状结构摆放（客户端只扫 AddOns 一级目录，靠软链加载）：

```bash
cd "/Applications/World of Warcraft/_forever_/Interface/AddOns"
# EA_ShiftTotal 真身放进 EasyAuction 目录，再建一级软链
mv EA_ShiftTotal EasyAuction/EA_ShiftTotal
ln -sfn EasyAuction/EA_ShiftTotal EA_ShiftTotal

# SharpieSpecArrows 真身放进 SharpiesGearJudge 目录，再建一级软链
mv SharpieSpecArrows SharpiesGearJudge/SharpieSpecArrows
ln -sfn SharpiesGearJudge/SharpieSpecArrows SharpieSpecArrows
```

4. 重启客户端（`/reload` 不会重新扫描新增目录），在插件列表中勾选。

## 插件清单

| 目录 | 版本 | 作用 | 命令 | 依赖 |
|---|---|---|---|---|
| `AHProfitExport` | — | 导出 EasyAuction 专业利润表到 `AHProfitExportDB`，需 `/reload` 存盘 | `/ahprofit` | EasyAuction |
| `EA2GIBridge` | 1.0.0 | 把 EasyAuction 单件行情写入 GearInsight 的 scan 价槽位，清背包按真实拍卖价排序 | `/eagib`、`/eagib status` | EasyAuction、GearInsight_Forever |
| `GI_BaganatorCompat` | 1.0.0 | 把 GearInsight 的「清背包 / 卖垃圾」按钮挂到任意皮肤的 Baganator 背包窗口 | `/gibc` | GearInsight_Forever、Baganator |
| `EA_ShiftTotal` | 3.2 | EasyAuction 悬停时在「卖店价」「拍卖价（税后）」右侧括号显示背包总价 | `/eat`、`/eat bug`、`/eat test` | EasyAuction |
| `SharpieSpecArrows` | 1.0.0 | 给 Sharpie's Gear Judge 加三系提升箭头（惩戒绿 / 神圣蓝 / 防护橙），背包角标、roll 框、tooltip | `/sgjarrows` | SharpiesGearJudge |
| `MyCNLocale` | 1.0.0 | 独立汉化框架总控：运行时翻译 UI 文本，不侵入主插件 | — | — |
| `MyCNLocale_BuyEmAll` | 1.0.0 | 汉化「批量购买助手」窗口与二次确认弹窗 | — | MyCNLocale |
| `MyCNLocale_Details` | 1.0.0 | 补全 Details! 中文语言包缺失的 18 条词条 | — | MyCNLocale |
| `MyCNLocale_DetailsPlugins` | 1.0.0 | 汉化 Details 的仇恨 / 首领 / 坦克等英文子模块 | — | MyCNLocale |
| `MyCNLocale_EasyMarks` | 1.0.0 | 汉化 EasyMarks 标记轮盘的按键绑定菜单 | — | MyCNLocale |
| `MyCNLocale_GSE` | 1.0.0 | 补全 GSE 中文语言包零星英文词条 | — | MyCNLocale |
| `MyCNLocale_ItemRack` | 1.0.0 | 汉化 ItemRack 常规设置、自动队列、套装管理与事件换装 | — | MyCNLocale |
| `MyCNLocale_MBB` | 1.0.0 | 汉化 MinimapButtonButton 系统设置 | — | MyCNLocale |
| `MyCNLocale_SGJ` | 1.0.0 | 为 Sharpie's Gear Judge 注入 525 条缺失的中文词条 | — | MyCNLocale |
| `MyCNLocale_SilverDragon` | 1.0.0 | 汉化 SilverDragon 与其地图覆盖模块的全部设置菜单 | — | MyCNLocale |

## 需要自行安装的第三方主插件

本仓库**只包含自建模块**，以下主插件请从 CurseForge 或新手盒子获取：

- **EasyAuction** —— `EA_ShiftTotal`、`EA2GIBridge`、`AHProfitExport` 的必要前置
- **GearInsight_Forever** —— `EA2GIBridge`、`GI_BaganatorCompat` 的必要前置
- **Baganator** —— `GI_BaganatorCompat` 使用
- **SharpiesGearJudge** —— `SharpieSpecArrows` 的必要前置
- 汉化模块对应插件：BuyEmAllForeverFix、Details、EasyMarksForever、GSE、ItemRackForever、MinimapButtonButton、SilverDragon

第三方插件的版权归各原作者所有。本仓库仅存放自建部分，不含任何第三方原文件。

## 说明

- 所有插件代码均为自用脚本，**未在游戏内全量验收**；改动前请先备份 `Interface/AddOns` 与 `WTF`。
- `MyCNLocale` 系列通过运行时替换 `FontString` 文本实现汉化，不写死到主插件文件。
- `EA2GIBridge` 的桶键固定为 `forever-<阵营>`，同阵营所有角色共享同一价格桶。
