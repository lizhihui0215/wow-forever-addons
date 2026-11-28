AddonDebugBoard —— 自建插件调试台
==================================

做什么
------
小地图上多一个便签图标的小按钮，点一下弹出一个调试面板，分 5 页：

  1. 错误    —— 所有插件运行时报错（走 seterrorhandler，不需要开 scriptErrors）
  2. 输出    —— 自建模块 print 出来的调试信息（只收带 [副天赋提示]/[Sharpie…/[MyCN…/
               [EA…/[AH…/[GI…/[SGJ… 标记的行，以及含 AddOns/ 堆栈的行）
  3. 模块    —— 16 个自建模块是否加载、版本号、依赖的第三方是否就绪
  4. 环境    —— 客户端版本、角色/职业/等级/天赋组/专精、缩放、插件数量、Lua 内存
  5. 报告    —— 把上面 1~4 合成一份纯文本报告，一键全选复制，整段发给开发排查

怎么用
------
  * 小地图图标：左键打开/关闭面板；按住左键拖动可换位置（存到 SV，下次登录还在）
  * 图标右上角出现红点 = 有新的未看错误，打开面板后清零
  * 面板内：点「复制」= 全选当前页文本，按 Cmd+C（Windows Ctrl+C）复制
  * 「生成报告」= 直接跳到报告页并全选
  * 「清空本页」只清当前页（错误页或输出页）
  * 「暂停/继续」暂停记录，方便在稳定状态下继续观察
  * 「全量聊天」切换是否把普通聊天也一起记录（默认只收自建模块的输出）

命令
----
  /adb                 打开面板
  /adb open            打开面板（不切换）
  /adb report          生成报告并全选
  /adb clear           清空错误与输出
  /adb chat on|off     全量聊天采集开关
  /adb log 文字        手动记一条到输出页
  /dbgboard            等价于 /adb

实现要点
--------
  * 零第三方改动：不 hook 任何第三方文件，只做全局 seterrorhandler 与
    DEFAULT_CHAT_FRAME.AddMessage 的包装（原函数照常调用，不影响游戏输出）
  * 环形缓冲：错误最多 60 条、输出最多 120 条，单条长度分别截断到 900/320 字符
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
      minimapAngle = 200,     -- 小地图按钮角度
  }
