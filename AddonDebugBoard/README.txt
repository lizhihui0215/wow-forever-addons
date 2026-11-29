AddonDebugBoard —— 自建插件调试台
==================================

做什么
------
屏幕右侧固定一个「统一入口」小按钮（深蓝圆 + 黄色感叹号，右上角红点=有新错误）——所有自研插件共用这一个，
点一下弹出统一调试面板，分 5 页：

  1. 错误    —— 所有插件运行时报错（走 seterrorhandler，不需要开 scriptErrors）
  2. 输出    —— 自建模块 print 与 /adb log 记下的调试信息（自动调试模式下才收 print）
  3. 模块    —— 17 个自建模块是否加载、版本号、依赖的第三方是否就绪
  4. 环境    —— 客户端版本、角色/职业/等级/天赋组/专精、缩放、插件数量、Lua 内存
  5. 报告    —— 把上面 1~4 合成一份纯文本报告，一键全选复制，整段发给开发排查

怎么用
------
  * 统一入口按钮：屏幕右侧中部，TOOLTIP 层，不会被动条/团队框/统计条盖住；左键打开/关闭面板
  * 按住左键拖动可换位置，位置存 SV 的 DB.launcherPoint，下次登录还在原处
  * 找不到按钮时：输 /adb btn，重置回屏幕右侧中部并回报坐标
  * 图标右上角出现红点 = 有新的未看错误，打开面板后清零
  * 面板内：点「复制」= 全选当前页文本，按 Cmd+C（Windows Ctrl+C）复制
  * 「生成报告」= 直接跳到报告页并全选
  * 「清空本页」只清当前页（错误页或输出页）
  * 「暂停/继续」暂停记录，方便在稳定状态下继续观察
  * 「自动捕获」切换自动调试模式（开=print 与聊天全量记录，关=手动）

两种模式（默认手动）
--------------------
  * 手动（默认，安静）：不采集 print、不采集聊天，面板平时不增长。
    值得记的信息用 /adb log 手动记一条，报错仍会自动进「错误」页。
  * 自动调试（/adb auto on 或点「自动捕获」）：临时把 print 与聊天全量记录，
    复现一次问题就能看到动态刷出来的日志，随后 /adb report 复制；
    复现完 /adb auto off 回到手动，避免长期堆积。

命令
----
  /adb                 打开面板
  /adb open            打开面板（不切换）
  /adb report          生成报告并全选
  /adb clear           清空错误与输出
  /adb auto on|off     自动调试模式（全量采集），不带参数则切换
  /adb chat on|off     只切聊天采集（细粒度，等同自动调试的一部分）
  /adb print on|off    只切 print 采集
  /adb log 文字        手动记一条到输出页（附调用点堆栈）
  /adb audit           当前会话异常、插件状态、耗时和改进项汇总到本机 BugSack
  /adb btn             强制重建小地图按钮（默认放右下 300°，也可 /adb btn 200 指定角度）
  /dbgboard            等价于 /adb

实现要点
--------
  * 零第三方改动：不 hook 任何第三方文件，只做全局 seterrorhandler 与
    DEFAULT_CHAT_FRAME.AddMessage 的包装（原函数照常调用，不影响游戏输出）
  * 环形缓冲：错误最多 60 条、输出最多 120 条，单条长度分别截断到 2600/320 字符
  * 面板刷新做 0.25 秒节流，报错风暴时不会卡
  * 所有新式 API 都做了 pcall + 旧 API 兜底（C_AddOns.* / 经典全局）
  * 面板本身报错会自动进错误页；采集逻辑自身全部 pcall 包裹，不会递归炸

文件
----
  AddonDebugBoard.toc      ## SavedVariables: AddonDebugBoardDB
  AddonDebugBoard.lua      全部逻辑（单文件）
  README.txt               本说明

存档
----
  AddonDebugBoardDB = {
      errors = { {t="12:03:01", text="..."}, ... },
      output = { {t="12:03:05", text="[副天赋提示] ..."}, ... },
      paused = false,
      captureAllChat = false,
      newErrors = 0,          -- 红点计数
      minimapAngle = 300,     -- 小地图按钮角度（300°=右下，左下 200° 会被动作条/团队框盖住）
  }

分组与补充能力（2026-11-28 加强）
--------------------------------
  * 错误页按「来源插件」分组：从报错堆栈里的 Interface/AddOns/<名字>/ 自动认出是哪个插件，
    条数多的组排前面，组内最新在上；认不出来的归到 Unknown
  * 输出页按「模块标记」分组（第一个方括号内容），另有「会话」组记录每次登录/重载的分隔行
  * 「导入BugSack」：若装了 BugSack / !BugGrabber，尽力把它的历史错误拉进来
    （结构不识别时提示 0 条，不会报错）
  * 额外监听 ADDON_LOAD_FAILED：插件加载失败也会进错误页

给其它自建模块用的桥接（重点）
------------------------------
  被自家代码 pcall 吞掉的错误调试台看不到。在怀疑出错的分支里加一行即可上报：

      if AddonDebugBoardLog then AddonDebugBoardLog("EA2GIBridge", tostring(err)) end

  约定见仓库 AGENTS.md「已知约定」。

明确收不到的（Lua 层固有限制，别指望它全包）
------------------------------------------
  * 被 pcall / xpcall 吞掉、又没有走上面桥接的错误
  * 客户端 C 层崩溃、掉线、显卡/输入法异常、taint 报错
  * 本插件自己的 Lua 文件加载阶段（ADDON_LOADED 之前）发生的错误
  * 若别的插件也 seterrorhandler 并覆盖了我们，之后的错误会被它抢走（可用 BugSack 导入补）

自研模块的接入现状（2026-11-28）
------------------------------
  输出层：调试台包装了全局 print，所有自研模块的 print 都会被收进「输出」页，
          不再依赖方括号标记（不想要时 /adb print off）
  诊断层：以下模块的「诊断/报告」出口已转发到调试台（它们原本写给 BugSack）：
          EA2GIBridge   /eagib bug  ·  DeliverReport
          GI_BaganatorCompat  /gibc bug  ·  Deliver
          EA_ShiftTotal  /eat bug  ·  Deliver
          SharpieSpecArrows  /sgjarrows copy  ·  ShowDump
          SharpieOffspecToast  拾取判定 pcall 失败
          AHProfitExport  走 print
          MyCNLocale × 10  纯词表，无运行期输出，无上报需求
  错误层：各模块里大量 pcall 的「静默 return 分支」仍看不到（全仓 127 处）。
          这部分只能按模块逐步埋，出问题时就近补那一个模块，不做批量改。

堆栈（debugstack）
------------------
  * 错误页：每条报错在原文后面自动追加 debugstack（最多 20 帧、截断 1000 字符），
    形如 Interface/AddOns/EA2GIBridge/EA2GIBridge.lua:123: in function <...>，
    直接对应到文件和行号。原文已含 stack traceback 时不重复追加。
  * 桥接 AddonDebugBoardLog：不传第三个参数时自动从「模块里调用它的那一行」开始抓堆栈；
    也可以自己传 trace（比如 xpcall 里已经拿到的 traceback）。
  * /adb log 文字：也会附上调用点堆栈。
  * 单条上限：错误/桥接 2600 字符，其中堆栈最多 1000 字符（保留最靠近现场的帧）。
  * 为了不让 EditBox 卡顿，页面显示条数有上限：错误页最近 10 条、输出页最近 30 条；
    报告里错误 8 条、输出 15 条，更早的会提示「…更早有 N 条没列出来」。
    想完整复现就先「清空本页」再操作一次。

【设置页】
  游戏内「界面 → 插件」列表里会出现「自建插件调试台」，点进去可以：
    显示小地图按钮（关掉=收进 MBB 图标盒）
    锁定按钮位置
    错误推送到 BugSack（开：报错以「【自建插件】…」进 BugSack 窗口）
    全量捕获（自动调试）
    按钮角度（-15° / +15° / 重置 300°）
    立即打开调试面板
