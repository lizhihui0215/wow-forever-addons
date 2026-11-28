# AGENTS.md

本仓库的协作约定。任何 AI 助手或人改动代码前，先读完本文件。

## 项目定位

- 客户端：<strong>《魔兽世界："无限"》</strong>（WoW: Forever 1.60.1，接口 16001）
- 内容：自建插件与中文汉化补丁，**不含任何第三方原文件**
- **仓库是唯一真源（single source of truth）**；客户端的
  `_forever_/Interface/AddOns` 只是运行副本

## 硬规则

1. **不要直接改第三方插件原文件。** 需要扩展时做成独立子插件/模块；确实无法外挂的改动，
   必须在 `CHANGELOG.md` 记录改了哪几个文件、为什么、怎么回滚。
2. **不碰 `WTF` 存档**，不删任何未备份的目录。
3. 每次改动都要更新 `CHANGELOG.md`（按日期，用 Added / Changed / Fixed / Removed 分类）。
4. 提交信息用中文，写清模块名与做了什么。
5. 子插件默认做成 **`AddOns` 一级独立插件**，用 `## Dependencies:` 声明依赖的第三方主插件 ——
   这样主插件整包升级（覆盖整个目录）不会把我们自己的模块带走：
   - `AddOns/SharpieSpecArrows`（依赖 `SharpiesGearJudge`）
   - `AddOns/SharpieOffspecToast`（依赖 `SharpiesGearJudge`）
   只有确实需要和父插件共用同一目录时才用树状（真身在父目录 + 一级相对软链），
   目前仅 `EasyAuction/EA_ShiftTotal` + `AddOns/EA_ShiftTotal` 一条。

## 双向同步（每次改完必做）

```bash
cd /Users/lizhihui/Workspace/WOW

./install.sh --dry-run   # 1. 先看会动哪些文件
./install.sh             # 2. 仓库 → 客户端（自动备份到 ~/Documents/WoW插件备份/<时间>-install/）
./sync.sh                # 3. 客户端 → 仓库 → commit → push
./verify-sync.sh         # 4. 校验两边一致，输出差异清单
```

- 在**客户端**里改的：以客户端为最新，跑 `sync.sh` 收回来再 push
- 在**仓库**里改的：以仓库为最新，跑 `install.sh` 部署下去
- 两边都有改动：先 `sync.sh` 收回，人工合并，再 `install.sh` 下发，最后 `verify-sync.sh` 校验
- `verify-sync.sh` 返回非 0 表示仍有差异，必须拉平后才算完成

## 文档

- `README.md` —— 安装、清单、命令、FAQ
- `AddonDebugBoard` —— 出问题先 `/adb report` 出报告；该模块只读采集，任何改动都不得 hook 第三方函数
- `README.en.md` —— 英文版
- `CHANGELOG.md` —— 按日期的改动记录

## 第三方插件只读

- **任何第三方插件目录禁止直接编辑**（`SharpiesGearJudge`、`EasyAuction`、`GearInsight_Forever`、`Baganator`、`EasyMarksForever`、`Details`、`GSE`、`SilverDragon`、`ItemRackForever` 等）。
- 需要扩展行为时，新建独立模块并接管；确实无法外挂的，必须先记录到 `CHANGELOG.md` 的「整改」一节并说明回滚方式。
- 升级第三方插件用官方包整体替换（CurseForge / GitHub Releases），不要手工合并文件。
- 核对是否被改：下载同版本官方包后逐文件比对，例如
  `diff -rq <官方包目录> "/Applications/World of Warcraft/_forever_/Interface/AddOns/<插件目录>"`。
- 2026-11-28 已清理 `EasyMarksForever`、`SharpiesGearJudge` 两处历史污染，详见 `CHANGELOG.md`。

## 已知约定

- 汉化统一走 `MyCNLocale` 系列，不要在第三方插件里写中文
- `EA2GIBridge` 的桶键固定为 `forever-<阵营>`，不要改回服务器名
- `SharpieSpecArrows` 兼容两种主插件：有 `MSC.PickArrowTexture` 时主插件自己画 tooltip 箭头，
  它只画背包/roll 角标；没有时（含官方 3.8.1 原版）由它自己接管 tooltip 箭头。回滚主插件不需要
  连带改动它。
- `SharpieOffspecToast` 只读取主插件接口（`WithSpecGroup`/`GetWeightsForGroup`/
  `GetBestOwnedGear`/`EvaluateUpgrade`），不改任何原文件；副天赋基线必须用
  `MSC.GetBestOwnedGear`，不能用身上穿的装备。
- 蓝卡做在独立模块里，绿卡仍在主插件 `LootToast.lua` 原版；两者互斥规则见该模块 README。
- 自建模块在 `pcall` 失败分支里要上报，别静默吞：`if AddonDebugBoardLog then AddonDebugBoardLog("模块名", tostring(err)) end`。调试台靠这个补上被 pcall 吞掉的错误。目前已接：`EA2GIBridge`、`GI_BaganatorCompat`、`EA_ShiftTotal`、`SharpieSpecArrows`、`SharpieOffspecToast`；其余模块出问题时按需补。桥接会自动附 debugstack（从调用行开始），无需自己拼 traceback。

调试台默认**手动**模式（不采 print/聊天，只有报错和显式 `/adb log` 进面板）；要复现动态日志就 `/adb auto on` 开自动调试，完事 `/adb auto off` 关回去——别长期开着自动采集。
