# 更新日志

本文件记录本仓库各模块的改动。日期为实际操作日期，模块版本取自对应 `.toc`。

## 2026-12-01

### 新增

- **MyCNLocale_idTip 1.0.0** —— 把 idTip 的英文 `SpellID` 标签换成中文「法术ID」。做法是把 idTip 的 `spellEnabled` 关掉（只写它的 SavedVariables），再由本模块在 tooltip 上补一行中文；idTip 原文件一个字节不动，它更新覆盖也不会丢。法术书里悬停任意法术即可看到「法术ID 779」。

- **离线精简版** —— 加入可独立使用的金色目标提醒、原生熊爪宏和 HarvestMate，解压到无限版客户端即可安装。

- **整合包** —— 加入自研插件的发布打包、第三方来源清单和 WowUp 导入码生成。玩家可通过插件管理器按各自来源安装和更新。

### 修复与优化

- **整合包** —— 在 README 补充整包导入、自研模块手动安装及后续更新步骤。

- **整合包** —— GitHub 仓库改名为 `wow-heidi`，更新后续安装包的 WowUp 来源、下载说明和文件名。

- **QuestieMobFocus 1.10.3** —— 提亮当前目标的金色菱形，加入缓慢明暗变化的光晕。标记隐藏时停止动画。

- **QuestieMobFocus 1.10.2** —— 当前选中的目标使用金色菱形和红色细边，保留深色外缘。

- **QuestieMobFocus 1.10.1** —— 抬高当前目标的菱形，为姓名板上方的光环图标留出空间。菱形改为亮蓝色，增加白色细边和深色外边，提高在明亮背景上的对比度。

## 2026-11-30

### 修复与优化

- **QuestieMobFocus 1.9.2** —— 「喊人」默认使用 1、3、5 频道，保留已有的自定义编号。修改按角色保存，留空可停用。

- **QuestieMobFocus 1.9.1** —— 简中任务简报优先用客户端可读的中文目标名，缺失时标明资料未收录。补充「新季节的种子」的采花路线与交付对象，过滤泛泛的故事文字。

- **QuestieMobFocus 1.8.1** —— 任务目标图标的悬停提示改为任务简报。按需显示区域、目标、任务进度及可确认的注意事项，交付阶段直接标明交付对象。

- **QuestieMobFocus 1.8.0** —— 合并当前目标与任务目标的姓名板更新，缓存目标肖像。右键优先导航到同世界最近点或可用副本入口。团队标记按目标分配，可按角色开关。对话和交付只复查相关已勾选任务；手动测距复用 Questie 排序结果。将面板拖动改为独立预览，避免修改带安全按钮的面板时受到战斗锁定。

- **QuestieMobFocus 1.7.1** —— 目标按钮每次点击按完整名字重新寻找。找不到目标或选到尸体时尝试恢复原目标。合并一次点击触发的清除目标、重新选中和团队标记通知，减少图标重绘。

### 新增

- **QuestieMobFocus 1.10.0** —— 喊人设置增加通用喊话和按任务覆盖的模板，支持任务链接、任务名、区域与进度变量。按角色保存，留空可恢复继承。发送前检查展开后的长度。

- **QuestieMobFocus 1.9.0** —— 任务组标题旁新增「喊人」，右键填写一个或多个频道编号，左键向仍加入的对应频道发送该任务的组队邀请。频道配置按角色保存。

- **QuestieMobFocus 1.7.0** —— 当前目标菱形在野外、主城和副本均可使用。选中任意可见姓名板即可显示，不再按副本类型或敌友关系筛选。

- **QuestieMobFocus 1.7.0** —— 点击「刷新距离」时，任务目标面板按最近目标或交任务地点的直线距离从近到远重新排列，并回到第一页。未知距离排在末尾，相同距离保持原顺序；走动和普通重绘不重新排序。

- **QuestieMobFocus 1.6.0** —— 在小队及团队副本内，当前存活的敌对目标姓名板上方显示蓝绿色菱形。跟随目标切换及姓名板显示状态，本地绘制，不设置游戏团队标记。按事件刷新，不逐帧扫描。

- **QuestieMobFocus 1.5.0** —— 任务目标面板按勾选任务分组，每组显示任务名、目标图标或暂无目标状态。相同目标可在各自任务下操作。组过多时沿用翻页，普通重绘继续使用任务目标缓存。

- **QuestieMobFocus 1.4.0** —— 任务标题左侧的小方框可以独立勾选。面板显示所选任务的目标，合并相同 NPC 或怪物，悬停图标可查看对应的任务。只重新提取发生变化的任务目标，普通重绘沿用缓存。

- **QuestieMobFocus 1.3.0** —— Questie 追踪器上方新增「刷新距离」。点击时用 Questie 的位置数据计算已展开分组内各任务到最近目标或交付点的直线距离，并在标题旁显示码数。没有坐标或目标在其他世界地图时省略标注。平时只沿用上次点击的结果，新增距离功能不设定时器。

- **NativeBearMacro 1.0.0** —— 德鲁伊原生熊爪支持宏。左键和现有熊形态快捷键默认进入熊形态，重复按键保持形态，右键直接切换。可从游戏宏窗口拖入自定义宏。普通动作条和熊形态翻页由游戏管理。脱战后应用配置，`/bearmacro 原生` 可恢复原来的按钮操作。

- **QuestieMobFocus 1.2.0** —— 任务目标面板支持对话、护送及交任务 NPC。左键按目标在游戏中的敌友状态选用团队标记，右键导航到 Questie 记录的已知位置。事件没有直接 NPC 引用时，从任务及其前置任务的关联 NPC 和明确的目标文字中识别。点击交任务后随任务移除关闭面板。

## 2026-11-29

### 修复与优化

- **EA_ShiftTotal 3.2.1** —— 物品提示和 Shift 刷新共用物品链接检查，跳过未提供读取接口或链接不可读的提示，避免反复报错。
- **MyCNLocale_FDJ 1.0.1** —— 补上黑石深渊「从此以后」的目标、接交地点和岩台路线，优先采用主插件已提供的简中任务字段。副本标题中的等级改用中文格式。
- **MyCNLocale_LFG 1.0.1** —— 组队浏览面板打开时翻译，职责、玩法和语言筛选菜单在生成条目时翻译。悬停提示写入时翻译标题和正文，补齐职责组合、自动匹配和搜索语言的提示。
- **MyCNLocale_SilverDragon 1.0.1** —— 汉化稀有发现历史窗口的计数标题，随列表刷新同步更新。
- **QuestieMobFocus 1.1.0** —— 将找怪卡改为紧凑的可拖动图标条。左键选中附近怪物并尝试打上原生团队标记，右键导航到已知刷新点。使用骷髅、红叉和蓝方，受游戏组队标记权限限制。目标多时可翻页，脱战后拖动标题栏会按角色保存位置，`/qmf reset` 恢复默认位置。
- **AHProfitExport** —— 已核验的 EasyAuction 20261126.1 改为分帧分析指定专业，遍历市场时同步保留配方产物的最新报价，复用相同市场记录和历史数据。其他版本继续调用 EasyAuction 原排名。市场切换或数据更新时取消本次导出，保留上次结果；`/adb audit` 可查看导出路径和单帧峰值。
- **MyCNLocale_LFG** —— 仅在组队窗口或邀请弹窗可见且脱战时运行活跃刷新，关闭界面后以低频检查延迟创建的窗口。

- **EA_ShiftTotal** —— 迁为 `AddOns` 一级独立插件并显式声明 EasyAuction 依赖。安装脚本先落盘独立模块，再备份旧软链和旧子目录。回滚旧布局时，将备份 `EasyAuction__EA_ShiftTotal` 放回 EasyAuction 下并恢复原一级相对软链。
- **第三方兼容性** —— 调试台手动模式跳过聊天和 `print` 挂接，自动模式改用安全后置挂接；`/adb audit` 附上主插件版本和关键接口状态。组队汉化只处理自己的菜单和提示框，SilverDragon 汉化失败时仍将原设置表交回给 AceConfig。三系箭头用安全后置挂接补 tooltip，Baganator 未启用三系角标时保留 Sharpie 原角标。Questie 找怪遇到缺失接口或变更的数据形状时跳过相应功能。

- **AddonDebugBoard / QuestieMobFocus** —— `/adb audit` 将本次会话的模块版本、异常、性能快照和代码审查意见合并写入 BugSack，验证写入和显示结果，失败时打开调试台供复制。Questie 找怪提供只读状态与刷新耗时；归因按堆栈中的自建模块顺序，支持带空格等字符的插件名。
- **SharpieSpecArrows** —— 掷骰箭头接管改用安全后置回调，关闭接管时可恢复主插件绘制。背包关闭接管时调用原角标回调，修复升级筛选读到 `false` 时的报错。

- **GI_BaganatorCompat** —— 通过 Baganator 的皮肤接口发现背包帧，支持切换皮肤后创建的新视图。旧版按正确的帧名前缀补扫。战斗中或关闭按钮时延后挂载，按实际成功数统计。
- **EA_ShiftTotal / EA2GIBridge** —— 提示框价格行迟到时仅补查一次，支持 EasyAuction 的表式物品键并修正旧版卖店价返回位置。价格桥沿用同阵营行情桶，按 GearInsight 批处理接口合并通知，战斗期间待处理的同步会在脱战后补跑。
- **AHProfitExport** —— 市场和配方明细同时按数量和耗时分批处理，同一物品的行情历史只读取一次。市场切换或接口报错时保留上次结果，并允许重试。
- **AddonDebugBoard** —— 使用 BugGrabber 的报错通知合并刷新，按记录对象和次数追踪报错，修复缓冲区滚动、重复报错和清空后新报错的计数问题。默认会话范围过滤到本次登录或重载，调试模式跳过受保护聊天文本。
- **SharpieSpecArrows / SharpieOffspecToast / SharpieLevelWeights** —— ItemRack 候选评分分批处理，评分权重修改后清理相关缓存；拾取提示修正使用等级判定、合并重复待判定，并在关闭后停止处理；练级权重拒绝无效参数，关闭时还原原始字段。
- **MyCNLocale / MyCNLocale_LFG** —— 汉化缓存识别词表和原文，允许重复设置英文时立即复用译文；组队面板使用低频定时器合并更新，并跳过隐藏面板与战斗状态。
- **部署和同步脚本** —— 安装跳过已一致的目录，先复制再备份替换，同秒重装各自保留备份。校验检查文件读取错误和树状插件的一级入口，`sync.sh --check` 显示实际文件差异。

### 新增

- **QuestieMobFocus 1.0.0** —— Questie 任务标题左侧新增单选方框。选中后显示可点击的找怪卡，支持切换未完成的怪物、标记当前目标在附近的姓名板，以及为 Questie 的刷新点设置地图导航。任务完成、移除或取消追踪时收起卡片。模块单独安装，并纳入调试台和部署校验。

- **MyCNLocale_FDJ 1.0.0** —— 地下城手册（ForeverDungeonJournal）独立简体中文汉化子模块，不修改主插件原文件：完整汉化全部 31 个地下城名称/地点/简介、200 条任务备注（含 `Optional introductory quest:`）、17 条任务警告、306 条起止地名/子区域/特殊触发说明（含坐标保护）、硬编码红字提示（`Full Items Data TBD` / `Full Quests TBD`），并内置客户端 NPC 名称自动学习覆盖 `ARROW_NPC_IDS` 全部 250+ 任务 NPC。

### 变更

- **AddonDebugBoard 1.2.0** —— 围绕「管理并跟踪全部 20 个自建插件问题」深度优化：
  - **精准归因与噪声过滤**：新增 `ClassifyError()` 扫描整段报错与完整调用堆栈，优先归因到我们自己的 20 个模块（避免调用 `AceConfig`/`EasyAuction` 内部报错被误归给第三方）；新增报错去重合并（`×N` 计数）；默认开启 **「仅自建 20 模块」** 与 **「仅本次会话」** 过滤，自动屏蔽 `Cell`/`OpenMap`/`Questie` 等第三方刷屏报错与历史旧错（面板底部 `范围:仅自建` 可一键切回全部）。
  - **小地图按钮升级为实时健康仪表盘**：悬停直接显示 20 个自建模块加载健康度、本次会话自建报错总数及出错模块排行，并支持 `LibDBIcon10_AddonDebugBoard` 红点徽章；交互升级为 **左键打开（有自建报错时直达报错页）**、**右键一键发精简自建报告到 BugSack**、**中键立即全量自检**、**Shift+右键打开设置**。
  - **模块管理增强**：`模块管理` 页直接标注每个自建模块的当次报错次数（`[!报错×N]`）与快捷命令；新增 `重载 UI` 按钮与 `/adb enableall` 一键启用全部 20 个自建模块。
  - **界面排版与字体修复**：下移标签栏彻底消除与副标题的重叠；面板加宽至 `740×560` 并将底部操作按钮改为两行宽敞布局，避免按钮文字贴边溢出；替换魔兽中文字体缺失的 `✓`/`✗`/`⚠`/`★` 符号为 `[OK]`/`[缺]`/`[正常]`/`自建`，消除方块乱码。
- **AddonDebugBoard 1.1.0** —— 升级为全部 20 个自建插件的统一中控台（`自建插件中控台 (AddonDebugBoard)`）：
  - 覆盖全部 20 个自建模块（8 个功能/桥接/调试模块 + 12 个独立汉化子模块）及 15 个关联第三方主插件状态监控；新增 `全量自检` 按钮（`/adb check`）一键巡检所有自建模块与 SGJ/FDJ/EasyAuction/GearInsight 实时就绪状态。
  - 新增 `发到BugSack` 按钮与 `/adb send`（别名 `/adb push`、`/adb bugsack`），自动同步 `!BugGrabber`、执行全量自检、生成完整中控台日志报告并推送到 `BugSack` 且自动弹出窗口，方便直接全选复制；推送带防回环标记，避免重复抓取自身报告。
  - 小地图图标（深蓝圆底 + 亮黄 `!`，支持 `LibDBIcon-1.0` 并自动归入 MBB 图标盒）升级快捷交互：**左键**开关中控台，**右键**直接把完整日志发送到 `BugSack` 并弹出窗口，**Shift+右键**打开设置面板。
  - 为日志文本框补充 `UIPanelScrollFrameTemplate` 滚动条；修复 `SyncBugGrabber` 前向声明缺失导致 `Refresh()` 内同步未执行的缺陷。
  - 修复 `SetupLDBIcon()` 误判 `type(LibStub) ~= "function"`（`LibStub` 实为带 `__call` 元表的 `table`）导致 `LibDBIcon-1.0` 按钮始终跳过注册、MBB 无法收录的缺陷，同时修复 `ADDON_LOADED` 后未重绑定 `DB = AddonDebugBoardDB` 导致配置未落盘的问题。
  - 修复 `ev:RegisterEvent("ADDON_LOAD_FAILED")` 在本服 1.60.1 客户端因未知事件直接抛错中断脚本、导致事件监听、小地图图标与 `AddonDebugBoardLog` 均未执行的致命问题；所有事件注册改为 `pcall` 保护。
- **MyCNLocale** —— 在 `TranslateText` 中增加 `issecretvalue` 防护修复 1.60.1 `secret string` 报错；并深度优化 `TranslateFrame` 性能：增加 `lastSeen` O(1) 未变更跳过缓存、纯中文/无字母文本早退、将 `GetRegions`/`GetChildren` 从 `O(N²)` 改为零分配 `O(N)` 变参遍历，并将同帧 `SetText` 钩子改为按需开启。
- **GI_BaganatorCompat** —— 消除每 3 秒全量扫描 `_G`（4 万+全局键逐表 `pcall(GetName)`）的隐蔽卡顿源：改为先按变量名前缀过滤，且成功挂载背包帧后自动关闭 `OnUpdate` 轮询（后续由开包事件按需触发）。
- **全量自建模块性能优化（保功能不卡顿）**：
  - **AHProfitExport**：移除每次登录/重载 4 秒后自动遍历全量拍卖行物品的同步重循环（此前曾导致登录卡顿和 `script ran too long` 报错），改为仅在手动输入 `/ahprofit` 时分帧异步导出（每帧 120 物品 / 60 配方）。
  - **EA2GIBridge**：同步任务增加防抖（`syncPending`），战斗中（`InCombatLockdown`）完全跳过后台同步，兜底轮询从 60 秒降频至 180 秒。
  - **SharpieSpecArrows**：修复 `GET_ITEM_INFO_RECEIVED` 在登录/开包/扫拍卖行期间无节流创建数百个 `C_Timer.After` 的定时器风暴，改为仅在有 Roll 点框显示时防抖刷新。
  - **AddonDebugBoard**：修复 `DEFAULT_CHAT_FRAME.AddMessage` 在常规手动模式下每条聊天消息都创建 `pcall` 闭包的问题，改为零分配快路径透传。
  - **MyCNLocale_LFG**：后台兜底轮询在战斗中直接跳过。
- **MyCNLocale_ItemRack** —— 补齐导出框标题并增加 `issecretvalue` 防护。
- **MyCNLocale_SilverDragon** —— 修复重新注册 `AceConfigRegistry` 选项表时透传第 3 个字符串参数 `appName` 被当作数字 `errlvl` 参与运算导致打开 SilverDragon 设置面板抛错的问题。
- **MyCNLocale_LFG** —— 覆盖 `InvitePopup` 组队邀请弹窗（挂在 `StaticPopup1..4` 的 `PARTY_INVITE` 与 `LFGInvitePopup`）以及教程气泡 `LFGHowItShouldBeTutorialBubble`：补全邀请弹窗、设置页说明、手柄设置、列表悬停提示与全部新手引导文案及按钮（`Tutorial — some actions disabled`、`Back`/`Next`/`Finish`）；并通过 `hooksecurefunc(LFGEnhanced.Tutorial, "NotifyUIChanged", ...)` 同帧翻译彻底消除「选择你的职责」中英文交替闪烁问题。
- **MyCNLocale_FDJ** —— 补齐界面剩余 3 处硬编码英文标签（`Shared Loot, low %` → `共享掉落，低概率`、`Dungeon Journal` → `地下城手册` 及调试导出提示）。
- **MyCNLocale_SGJ** —— 适配 SharpiesGearJudge 3.9.3-Forever（移除自带 `zhCN.lua`），补全全部 2,157 条简体中文界面、设置面板、标签页与属性词条（跳过属性解析正则），并在加载/登录时动态刷新 `MSC.ShortNames`、`MSC.StatShortNames`、`MSC.PrettyNames`、`MSC.RegisteredTabs`、`StaticPopupDialogs` 及饰品备注缓存表；同步润色 23 处繁转简用语为国服习惯表达。

### 修复

- **AddonDebugBoard：真正的根因（toc 引用不存在的库，插件整个加载失败）** —— 客户端那份 `.toc` 里列了 `Libs\LibStub\LibStub.lua`、`Libs\CallbackHandler-1.0\...`、`Libs\LibDataBroker-1.1\...`、`Libs\LibDBIcon-1.0\...` 四行，但目录里从来没有 `Libs`。toc 里列的文件缺一个，整个 addon 加载失败：一行 lua 都不执行，所以存档落成 `AddonDebugBoardDB = nil`、`/adb` 是未知命令、小地图没有按钮，而且 BugGrabber 也抓不到（加载期失败不进错误钩子）。现已补齐这 4 个库（从 PallyPower 内置版复制，40 KB）并真正用起来。
- **AddonDebugBoard：小地图按钮改为标准 LibDBIcon 按钮** —— 不再自绘：注册 LibDataBroker 数据源（`AddonDebugBoard`，icon 指向自带 TGA），用 `LibDBIcon-1.0` 注册到小地图，与 PallyPower / SilverDragon / Details 那套完全一致（同款圆环边框、位置与收纳状态存 `DB.minimap`）。MBB 会把它当同类收进图标盒。`/adb btn` 改为刷新 LibDBIcon 按钮并可指定角度；自绘按钮保留为 LibDBIcon 不可用时的兜底。
- **AddonDebugBoard：小地图按钮不出现、插件静默不初始化** —— 根因是初始化只挂在 `ADDON_LOADED` 且判 `arg == ADDON`。本服客户端启动时若没把插件名按目录名传入（另有运行中新增目录 `/reload` 根本不重新扫描），`InitDB`、`InstallHooks`、`CreateMinimapButton` 三处会一起跳过，表现为 SavedVariables 落成 `AddonDebugBoardDB = nil`、`/adb` 打不开面板、小地图没有按钮。改为：文件顶层直接 `InitDB()`（SV 在 lua 执行前已就绪，不依赖事件名）；`ADDON_LOADED`、`PLAYER_LOGIN`、`PLAYER_ENTERING_WORLD` 三处都补 `InstallHooks()`（自带 `hooksInstalled` 幂等）；按钮在 `PLAYER_LOGIN` 与 `PLAYER_ENTERING_WORLD` 各建一次，并用 `C_Timer.After(0.3)` 兜底重试。
- **AddonDebugBoard：按钮定位与可观测性** —— `PlaceMinimapButton` 在 `DB` 为 nil 时读 `DB.minimapAngle` 会报错，改为 `InitDB()` 兜底 + `(DB and DB.minimapAngle) or 200`；拖动回调同理。新增 `/adb btn` 强制重建，回报角度与左下角坐标；按钮创建成功时向输出页写一条 `[按钮] 已创建 角度/位置/图标`，`/adb report` 里能直接核对是否建起来。
- **AddonDebugBoard：图标辨识度** —— 原 64×64 TGA 实测只有一块纯黄，三条日志线与右上红点在缩放后完全看不出。重画为深蓝圆底 + 亮黄感叹号 + 右上红点（`Media/icon.tga`，32bit RGBA TGA），在小地图黄边里也能一眼认出。

## 2026-11-28

### 变更

- **AddonDebugBoard 与 !BugGrabber 的钩子冲突** —— BugGrabber 在 `real_seterrorhandler(grabError)` 之后直接把全局 `seterrorhandler` 换成空函数，调试台先前的挂载会落空、错误页收不到东西。改为在 `Refresh()` 前读 `BugGrabberDB.errors` 做**增量同步**（按 `DB.bgSynced` 索引推进，清空记录时自动从头开始），每条带 `[BugGrabber]` 前缀并沿用其 stack；不再抢钩子。
- **部署结构** —— `SharpieSpecArrows`、`SharpieOffspecToast` 从树状子插件改为 `AddOns` 一级独立插件（`.toc` 里 `## Dependencies: SharpiesGearJudge` 声明依赖）。起因：15:50 重装 SharpiesGearJudge 整目录时，把放在父目录内的真身一起删掉，只剩一级软链指向空路径，游戏内两个模块静默失效。改后主插件整包升级不会再带走我们的模块；`EA_ShiftTotal` 仍为树状（它需要在 EasyAuction 目录内）。`install.sh`/`sync.sh`/`verify-sync.sh` 的 `SIMPLE_ADDONS` 增加这两项，`NESTED_ADDONS` 只留 `EasyAuction:EA_ShiftTotal`。

### 新增

- **SharpieLevelWeights 1.0.0** —— 练级权重矫正模块（依赖 `SharpiesGearJudge`，零改动原文件）：主插件练级档来自满级站桩 DPS 曲线，护甲仅 0.032/点、敏捷 2.02/点、抗性 0 分，导致「−129 护甲 +7 智力」被算成 +0.1% 提升。运行时改 `MSC.CurrentClass.LevelingWeights`：护甲×4（0.128）、敏捷×0.15（0.303）、耐力×1.25、智力×0.8、火抗 2 分/点，力量不动；同一件护腕当场变成 −44 分降级。命令 `/sgjw`、`on/off`、`reset`、`armor/agi/stam/intel/fire <值>`，`off` 即时还原主插件原权重。
- **MyCNLocale_LFG 1.0.0** —— 汉化子模块：运行时翻译 LFG - How It Should Be 的主界面、Class Filter / Level range / Filter Role 等筛选控件、下拉菜单、密语收件箱（Whispers）、详情面板与选项窗口；EXACT 词条 + 模式替换两层，主插件升级不覆盖。依赖 `MyCNLocale`，`OptionalDeps` 声明 LFG - How It Should Be。
- **AddonDebugBoard 1.0.0** —— 小地图便签图标按钮打开的自建插件调试台，5 个分页：错误（`seterrorhandler` 全局捕获，非插件自身报错也能收）、输出（包装 `DEFAULT_CHAT_FRAME.AddMessage`，按自建模块标记白名单采集，可切全量聊天）、模块（17 个模块加载状态/版本/第三方依赖就绪）、环境（版本、角色、天赋组、专精、缩放、插件数、Lua 内存）、报告（合成纯文本一键全选复制）。环形缓冲 60/120 条，单条截断 900/320 字符，刷新 0.25 秒节流，新错误在小地图按钮上显示红点。命令 `/adb`、`/adb report`、`/adb clear`、`/adb chat on|off`、`/adb log 文字`。零第三方改动。加强：错误按来源插件（从 `Interface/AddOns/<名>/` 解析）分组、输出按模块标记分组、每次登录/重载插入会话分隔行、监听 `ADDON_LOAD_FAILED`、支持从 BugSack/!BugGrabber 尽力导入历史错误，并对外暴露 `AddonDebugBoardLog(tag, msg)` 供其它模块上报被 pcall 吞掉的错误。另：调试台包装全局 `print`（`/adb print on|off`），自研模块的 print 不再依赖标记即可采集；`EA2GIBridge`/`GI_BaganatorCompat`/`EA_ShiftTotal`/`SharpieSpecArrows` 的诊断出口与 `SharpieOffspecToast` 的判定异常已转发进调试台。再加强：错误与本模块桥接日志统一附 `debugstack`（20 帧、截断 1000 字符，直接给出 `文件:行号`），桥接默认从调用那一行起抓、支持自传 trace；错误页列最近 10 条、输出页 30 条、报告 8/15 条，避免 EditBox 卡顿。采集改为默认手动：不采 print/聊天，只有报错与 `/adb log` 进面板；`/adb auto on|off`（或面板「自动捕获」）临时切自动调试做全量采集，复现完关回手动。
- **SharpieOffspecToast 1.0.0** —— 把此前被回滚的「副天赋升级件」蓝框提示做成独立子插件：拾取/收到/制造的可装备物品，若对**另一套天赋**（双天赋）也是提升（默认 ≥3%），弹一张蓝框卡（`SetBackdropBorderColor(0.25,0.62,1,0.9)`），百分比后跟天赋名；卡片只提示，左键/右键都只关闭，绝不自动装备。评分全部走主插件现有接口（`HasDualSpec`/`WithSpecGroup`/`GetWeightsForGroup`/`GetComparisonSlot`/`EvaluateUpgrade`），副天赋基线用 `MSC.GetBestOwnedGear`（不是身上穿的），与主插件 tooltip 的「副天赋」行口径一致。当前天赋也是提升时让位给原版绿卡；`SGJ_Settings.ShowLootToast = false` 时自动接管避免盲区。命令 `/sot`（`on/off`、`threshold N`、`test`、`debug`）。零改动第三方文件，树状部署为 `SharpiesGearJudge/SharpieOffspecToast` + 一级软链。
- **AGENTS.md / verify-sync.sh** —— 仓库协作约定文件（硬规则、树状结构、双向同步流程）与一致性校验脚本：对 17 个模块逐个 `diff -r`，过滤 `.DS_Store`，有差异返回 1 并列出明细。
- **install.sh / sync.sh** —— 一键部署与反向同步脚本。`install.sh` 备份同名目录后把仓库部署到 `AddOns`，自动处理 `EA_ShiftTotal`、`SharpieSpecArrows` 的树状软链，支持 `--dry-run`、`--game`、`--uninstall`、`--no-backup`；`sync.sh` 把客户端最新文件覆盖回仓库并自动 commit + push，支持 `--check`、`--no-push`、`-m`。
- **GI_BaganatorCompat 1.0.0** —— 独立兼容层，把 GearInsight 的「清背包 / 卖垃圾」按钮挂到任意皮肤的 Baganator 背包窗口。按帧名通配匹配 `Baganator_(Single|Category)ViewBackpackViewFrame*`，复用 `BagButtons.Attach`，事件触发 + 3 秒兜底补扫，命令 `/gibc`。未改动 GearInsight 与 Baganator 原文件。
- **MyCNLocale_DetailsPlugins、MyCNLocale_SGJ、MyCNLocale_SilverDragon** —— 汉化子模块补齐：Details 扩展模块、Sharpie 的 525 条中文词条、SilverDragon 全菜单。

### 修复

- **EA2GIBridge**
  - `/eagib` 只提示 help：根因是本服没有 `CRAFT_SHOW` 事件，原代码直接 `RegisterEvent` 抛错，文件在注册斜杠命令前中断。已删除该事件，所有事件注册改 `pcall` 兜底。
  - 桶键为空导致价格写不进 GearInsight：本服 `GetRealmName()` 返回空串，`Prices.Bucket()` 返回 nil。改为在桥接内包一层 `Bucket` 做兜底，写入计数改读 `SetScan` 真实返回值。
  - 小号各存一桶：`UnitFullName` 第二段是本服的角色后缀，不能当服务器名。兜底改为固定令牌 `forever`，桶键统一为 `forever-<阵营>`，同阵营共享。
  - 新增 `/eagib bug`（别名 `/eagib report`）诊断报告，写 BugSack，失败回退自带可复制窗口。
- **EA_ShiftTotal 3.2**
  - 悬停 EasyAuction 时反复 `HookScript` bad argument（累计 86 次）：主通道改为 `TooltipDataProcessor.AddTooltipPostCall`，`HookScript` 回退加 `HasScript` 探活 + `pcall`，失败帧记入 `failedFrames` 不再重试。
  - 总价从独立一行改为挂在「卖店价」「拍卖价（税后）」两行右侧括号内；追加前先剥离本插件旧括号段，防止重复叠加；主插件价格行晚写入时延迟一帧补标；Shift 按下/松开都重建 tooltip。
- **SharpieSpecArrows**
  - 背包格箭头贴出格子：单系/降级 18→17，两系组合 36→32，三系组合 44→40，`bag` 角标 `onInit` 加 `tex.padding = 1.8` 向内收。
  - 同格与 DF 的 `dfbis` 角标重叠，可在 `/baganator` 角标自定义里移除 `dfbis`。

### 移除

- **SharpieTargetWatch**（目标描边 + ToT 面板 + 标记轮盘）—— 标记统一交给 EasyMarksForever。插件本体与存档已从客户端移除，备份见 `~/Documents/WoW插件备份/2026-11-28-移除SharpieTargetWatch/`。
- **GI_TrashCompact**（清背包面板紧凑化）—— 按需求撤回，目录已删除，GearInsight 原文件未受影响。

### 整改（第三方污染清理）

- **EasyMarksForever** —— 恢复英文原版 `.toc` 与 `.lua`（此前有 51 行中文直接写在原文件里）。汉化改由 `MyCNLocale_EasyMarks` 在运行时接管，标题与三个按键绑定名照旧中文，界面无变化。现状备份在 `~/Documents/WoW插件备份/2026-11-28-113649-回滚EasyMarks/`，恢复后与原版逐文件一致。
- **SharpiesGearJudge** —— 从 GitHub 官方 Release `v3.8.1` 取原包，恢复三个被改文件：`Interface.lua`（4963 → 4550 行，去掉自加的 `MSC.PickArrowTexture` 与 `/sgjbag`）、`Judge.lua`（1582 → 1573 行，去掉 tooltip 双箭头/百分比）、`LootToast.lua`（231 → 193 行，去掉副天赋拾取卡）。其余文件与官方包逐字节一致，自建模块 `SharpieSpecArrows` 及一级软链原样保留。替换前备份整包在 `~/Documents/WoW插件备份/2026-11-28-114114-回滚Sharpie/`。
- **功能影响**：回滚后 `SharpieSpecArrows` 检测不到 `MSC.PickArrowTexture`，会自动接管背包角标、roll 框与 tooltip 的三系提升行；拾取时的「副天赋升级件」蓝框卡已由独立模块 `SharpieOffspecToast` 接管（见上）。
- **遗留**：`SharpieSpecArrows` 仍保留在主插件目录内（树状结构），官方整包升级时先把该目录移出，升级后再放回。

## 2026-11-27

### 新增

- **子插件树状布局** —— `EA_ShiftTotal` 真身移入 `EasyAuction/`，`SharpieSpecArrows` 真身移入 `SharpiesGearJudge/`，AddOns 一级各建相对软链（客户端只扫一级目录）。父插件 toc 未改。附恢复脚本 `恢复子插件.sh`，父插件整目录升级后可补回真身并重建软链。
- **SharpieTargetWatch 1.1** —— 默认给目标姓名板描金边，`/stw icon` 改打骷髅，顶部面板显示「目标 → 它的目标（血%）」。v1.3 时移除环形菜单与自动标记，仅保留描边与 ToT 面板（最终于 11-28 整体移除）。
- **EA2GIBridge 初版** —— 把 EasyAuction 单件行情写入 GearInsight 的 scan 价槽位，触发登录 3 秒、背包变动、银行打开、专业窗口、AH 关门与 60 秒兜底。
- **MyCNLocale 框架及 6 个子模块** —— BuyEmAll、EasyMarks、ItemRack、MBB、SGJ、SilverDragon 上线，运行时替换 UI 文本，不写入主插件文件。

### 变更

- **SharpieSpecArrows 配色 v1.5** —— 惩戒 `#46EB5F`、神圣 `#56C8FF`、防护 `#FF8A1E`，备份在 `~/Documents/WoW插件备份/2026-11-27-箭头配色/`。

## 2026-11-26

### 新增

- **SharpieSpecArrows 独立子插件** —— `Dependencies: SharpiesGearJudge`，自包含判定（假天赋按 `BuildMatch` 截点，48 级 39 点）、多箭头贴图组合、按 link 缓存；Baganator 侧静默主插件 `sharpies_gear_judge` 的 `onUpdate`，自注册 `sharpie_spec_arrows`；接管 roll 框与 tooltip 追加行；命令 `/sgjarrows`。
- **EasyMarks 汉化** —— 原插件 `.toc` 标题与 `.lua` 内 51 行绑定名、聊天提示改为中文（此改动直接落在原文件，与 `MyCNLocale_EasyMarks` 功能重叠）。

### 修复

- **Sharpie 背包三色箭头** —— 贴图由 60/120/180 宽改为 2 的幂（64×64、128×64、256×64），三箭头画布铺满 256 宽、显示 44×11；判定结果缓存加计数器，超过 800 条自动清空；修复 `FastBagArrows=false` 时误返回 nil。

## 2026-11-24

### 新增

- **AHProfitExport** —— 读 EasyAuction 专业经济引擎的排名数据（炼金 171、铭文 2937），把配方与市场物品写入 `AHProfitExportDB`，命令 `/ahprofit`，需 `/reload` 存盘。
- **插件体检报告** —— 扫描 75 个插件目录（963 MB）、77 条启用记录、7 条真实报错，逐个核对 TOC 的 Interface、语言与依赖，输出 `魔兽插件体检报告.md`。
- **MaxDps 中文版** —— 基于英文原版的汉化版本（后续已从客户端移除，备份在 `~/Documents/WoW插件备份/2026-11-24-MaxDps中文版/`）。

## 版本一览

| 模块 | 当前版本 | 状态 |
|---|---|---|
| EA_ShiftTotal | 3.2 | 服役 |
| SharpieSpecArrows | 1.0.0（配色 v1.5） | 服役 |
| EA2GIBridge | 1.0.0 | 服役 |
| GI_BaganatorCompat | 1.0.0 | 服役 |
| AHProfitExport | —（未写 Version） | 服役 |
| MyCNLocale 及 9 个子模块 | 1.0.0 | 服役 |
| SharpieTargetWatch | 1.3 | 已移除（11-28） |
| GI_TrashCompact | — | 已删除（11-28） |
| MaxDps 中文版 | — | 已移除 |
