if GetLocale() ~= "zhCN" then return end

local Hub = _G.MyCNLocale

local EXACT = {
    -- Title & Minimap tooltip
    ["ItemRack"] = "ItemRack 一键换装",
    ["ItemRack Forever report - Ctrl+A, Ctrl+C to copy"] = "ItemRack 一键换装诊断报告 - 按 Ctrl+A 全选、Ctrl+C（Mac 为 Cmd+C）复制",
    ["Left-click: sets\nRight-click: options\nShift+click: unequip current set\nAlt+right-click: toggle events\nDrag: move freely (/irf icon reset puts it back on the minimap)\n\nAlt+click a slot on the character sheet to put it on screen as a button, Alt+click the model for the set button."] =
        "左键：打开套装菜单\n右键：打开设置窗口\nShift+左键：卸下当前套装\nAlt+右键：开关事件自动换装\n拖动：自由移动（输入 /irf icon reset 可重置回小地图）\n\n在角色面板 Alt+点击装备槽位可添加到屏幕，Alt+点击人物模型可添加套装按钮。",

    -- Tabs & Headers
    ["Options"] = "常规设置",
    ["Auto Queue"] = "自动队列",
    ["Sets"] = "套装管理",
    ["Events"] = "事件换装",
    ["General"] = "常规",
    ["Size and layout"] = "尺寸与布局",
    ["Buttons"] = "按钮设置",
    ["Menus"] = "菜单设置",
    ["Tooltips"] = "鼠标提示",
    ["Cooldowns"] = "冷却显示",
    ["Notifications"] = "冷却提醒",
    ["Trinkets"] = "饰品设置",
    ["Minimap"] = "小地图",
    ["ItemRack key bindings"] = "ItemRack 按键绑定",
    ["Choose icon"] = "选择图标",
    ["Event"] = "事件详情",
    ["Edit event"] = "编辑事件",
    ["Select an event"] = "请选择一个事件",

    -- Options labels
    ["Lock Buttons"] = "锁定按钮",
    ["Menus on Shift only"] = "按住 Shift 才展开菜单",
    ["Menus on right-click"] = "右键展开菜单",
    ["Hide out of combat"] = "脱战隐藏按钮",
    ["Notify when ready"] = "冷却完毕提醒",
    ["Notify at 30 sec"] = "冷却剩余 30 秒提醒",
    ["Notify in chat too"] = "同时发送到聊天框",
    ["Show tooltips"] = "显示鼠标提示",
    ["Tooltips bottom right"] = "提示固定在右下角",
    ["Cooldown numbers"] = "显示冷却数字",
    ["Large numbers"] = "大号居中数字",
    ["Seconds up to 90"] = "90 秒内按秒显示",
    ["Allow empty slot"] = "允许卸下（空槽位）",
    ["Keep menu open"] = "选完保持菜单打开",
    ["Swap stops queue"] = "手动换装停止队列",
    ["Tiny tooltips"] = "精简鼠标提示",
    ["Set menu columns"] = "自定义菜单列数",
    ["Hide tradables"] = "隐藏未绑定装备",
    ["Allow hidden items"] = "允许隐藏装备",
    ["Lock hidden"] = "锁定隐藏列表",
    ["TrinketMenu mode"] = "双饰品共用菜单",
    ["Anchor to bottom trinket"] = "锚定到下方饰品",
    ["Show key bindings"] = "显示快捷键文字",
    ["Character sheet menus"] = "角色面板悬停换装",
    ["Disable Alt+click"] = "禁用 Alt+点击开关队列",
    ["Auto queues"] = "启用自动换装队列",
    ["Equip toggles set"] = "点击已穿套装卸下",
    ["Minimap button"] = "显示小地图按钮",
    ["Lock minimap"] = "锁定小地图按钮",
    ["Dark skin"] = "暗色皮肤",

    -- Numbers & layout
    ["Alpha"] = "透明度",
    ["Button scale"] = "按钮缩放",
    ["Menu scale"] = "菜单缩放",
    ["Button spacing"] = "按钮间距",
    ["Minimap menu opens"] = "小地图菜单展开方向",
    ["Item menus open"] = "装备菜单排列方向",
    ["below"] = "下方", ["above"] = "上方", ["left"] = "左侧", ["right"] = "右侧",
    ["vertical"] = "纵向", ["horizontal"] = "横向",
    ["Bind keys"] = "按键绑定",
    ["Done"] = "完成",
    ["Stop queue here"] = "队列到此停止",
    ["Stop Queue Here"] = "队列到此停止",
    ["Delay"] = "延迟",
    ["sec"] = "秒",
    ["Priority"] = "优先穿戴",
    ["Pause Queue"] = "暂停队列",
    ["Swap Delay"] = "换装延迟",
    ["Move to the top"] = "移到顶部",
    ["Move up"] = "上移",
    ["Move down"] = "下移",
    ["Move to the bottom"] = "移到底部",

    -- Sets & Events buttons/labels
    ["Name"] = "名称",
    ["New"] = "新建",
    ["New set"] = "新建套装",
    ["Save"] = "保存",
    ["Rename"] = "重命名",
    ["Equip"] = "穿戴",
    ["Delete"] = "删除",
    ["Reset"] = "重置",
    ["Edit"] = "编辑",
    ["Cancel"] = "取消",
    ["Remove"] = "移除按钮",
    ["Set key"] = "绑定按键",
    ["Key for this set"] = "套装快捷键",
    ["Key bindings"] = "按键绑定",
    ["Menu columns"] = "菜单列数",
    ["Press a key ..."] = "请按下快捷键...",
    ["Set"] = "套装",
    ["Worn"] = "当前",
    ["Change icon"] = "更换图标",
    ["Hide in menu"] = "在菜单中隐藏",
    ["Enable events"] = "启用事件自动换装",
    ["Unequip when it ends"] = "条件结束时卸下套装",
    ["Not in battlegrounds/arenas"] = "战场/竞技场中不触发",
    ["Any mount"] = "任意坐骑",
    ["Add current zone"] = "添加当前区域",
    ["Dungeon"] = "地下城",
    ["Raid"] = "团队副本",
    ["Battleground"] = "战场",
    ["Resting (city / inn)"] = "休息区（主城/旅馆）",
    ["Buff name"] = "增益（Buff）名称",
    ["Stance (number or name)"] = "姿态/形态（编号或名称）",
    ["Zones (one per line)"] = "区域名称（每行一个）",
    ["Trigger (WoW event)"] = "触发器（WoW 事件）",
    ["Script (event, arg1..arg8 are available)"] = "自定义脚本（可用 event, arg1..arg8）",
    ["Click a slot to leave it out of the set."] = "点击装备槽位可将其从套装中排除或重新加入。",
    ["Sets are Blizzard equipment sets and also show up in the equipment manager. Double-click a set in the list to equip it."] = "套装与暴雪原生装备方案同步。双击列表中的套装即可一键穿戴。",
    ["Check = event enabled. Choose the set with < >. Double-click to edit. Alt+click the set button to toggle all events."] = "勾选即启用该事件；用 < > 切换对应套装；双击可编辑；Alt+点击套装按钮可开关全部事件。",
    ["Hover an ItemRack button and press a key.\nEsc on a button removes its key, Esc anywhere else ends."] = "将鼠标悬停在 ItemRack 按钮上并按下按键即可绑定。\n在按钮上按 Esc 清除绑定，在其他位置按 Esc 退出。",
    ["|cff888888Hover a button ...|r"] = "|cff888888请将鼠标悬停在按钮上...|r",
    ["|cff888888(script)|r"] = "|cff888888(脚本)|r",
    ["|cff888888no set|r"] = "|cff888888未指定套装|r",
    ["|cff888888No ItemRack buttons on screen yet.|r"] = "|cff888888屏幕上还没有添加任何 ItemRack 按钮。|r",

    -- Option & Control Tooltips
    ["Prevents buttons and menus from being moved."] = "锁定后无法拖动换装按钮和菜单。",
    ["Menus only open while Shift is held."] = "仅在按住 Shift 键时弹出装备菜单。",
    ["Menus only open on right-click of the button."] = "仅在右键点击按钮时弹出装备菜单。",
    ["Hides the buttons while out of combat."] = "非战斗状态下自动隐藏换装按钮。",
    ["Notifies you when a used item comes off cooldown."] = "饰品或装备冷却结束时提示你。",
    ["Also notifies you when a used item is 30 seconds from ready."] = "装备冷却还剩 30 秒时提前提醒。",
    ["Sends the notifications to chat as well."] = "将冷却提醒同步输出到聊天窗口。",
    ["Shows tooltips for buttons and menus."] = "悬停在按钮和菜单上时显示装备提示。",
    ["Item tooltips of the buttons and menus show where the game shows its tooltips (usually bottom right) instead of next to the button."] = "按钮和菜单的装备提示固定显示在系统默认位置（通常为右下角），而非按钮旁边。",
    ["Shows the remaining cooldown as a number on the buttons."] = "在按钮上以数字显示剩余冷却时间。",
    ["Shows cooldown numbers large and centered."] = "冷却倒计时数字放大并居中显示。",
    ["Counts cooldowns in seconds up to 90 instead of 60."] = "冷却时间在 90 秒以内时精确到秒显示。",
    ["Offers an empty slot as a choice in menus."] = "在装备菜单中提供空槽位选项，用于直接脱下装备。",
    ["A menu stays open after you pick an item (it closes when the mouse leaves it)."] = "选择装备后保持菜单展开，直到鼠标移开才关闭。",
    ["Picking an item by hand stops the auto queue of that slot."] = "手动更换装备时自动暂停该槽位的自动队列。",
    ["Item tooltips of the buttons and menus show only name, charges and cooldown."] = "装备提示仅保留名称、使用次数和冷却时间。",
    ["Define how many items before the menu will wrap to the next row.\n\nUncheck to let ItemRack choose how to wrap the menu."] = "自定义菜单每行/每列显示多少件装备后换行。\n\n取消勾选则由插件自动决定换行。",
    ["Only shows soulbound items in menus."] = "菜单中只显示已灵魂绑定的装备。",
    ["Alt+click an item in a menu to hide it. Hold Alt to see hidden items."] = "在菜单中按住 Alt+点击装备可将其隐藏；按住 Alt 键可临时查看已隐藏的装备。",
    ["Once your hidden items and sets are set: Alt+click in a menu no longer hides or shows anything and swaps like a normal click, so holding Alt for other key bindings can't hide an item by accident. Hidden items stay hidden."] = "锁定隐藏列表后，菜单中的 Alt+点击不再隐藏或显示装备，而是正常换装，防止误触。已隐藏的装备保持隐藏。",
    ["Both trinket buttons share one menu: left-click equips to the top trinket, right-click to the bottom."] = "两个饰品按钮共用同一个菜单：左键装到饰品1，右键装到饰品2。",
    ["The shared trinket menu docks to the bottom trinket button instead of the top one."] = "共用饰品菜单锚定在饰品2按钮旁，而不是饰品1。",
    ["Shows key bindings on the buttons (/irf bind)."] = "在换装按钮上显示绑定的快捷键（可用 /irf bind 绑定）。",
    ["Opens menus when hovering the slots on the character sheet.\n\nIn combat a weapon picked there waits until combat ends. The weapon buttons of ItemRack put it on right away, also in combat (a weapon looted in combat: right-click it in your bags)."] = "鼠标悬停在角色面板的装备槽位时弹出换装菜单。\n\n战斗中通过角色面板切换武器会等待脱战；屏幕上的 ItemRack 武器按钮可在战斗中立即切换（战斗中新拾取的武器请直接在背包右键穿戴）。",
    ["Alt+click on a button uses the item (self cast) instead of toggling its auto queue."] = "Alt+点击按钮改为使用装备（自我施法），不再开关该槽位的自动队列。",
    ["Turns all auto queues on or off."] = "总开关：开启或关闭所有槽位的自动换装队列。",
    ["Clicking an equipped set unequips it (otherwise only with Shift+click)."] = "再次点击已穿戴的套装会自动卸下并换回原装备（未勾选时需 Shift+点击）。",
    ["Shows the minimap button."] = "在小地图旁显示 ItemRack 图标。",
    ["The minimap button can't be dragged."] = "禁止拖动小地图图标。",
    ["Grey windows like TrinketMenu instead of the classic brown and gold."] = "使用类似 TrinketMenu 的灰黑渐变界面，替代经典棕金风格。",
    ["Toggle locked state to prevent buttons/menus from moving and to hide borders and control buttons.\n\nHold ALT while you open a menu to access these control buttons while locked."] = "切换锁定状态：防止按钮和菜单被拖动，并隐藏边框与控制按钮。\n\n锁定后可按住 Alt 打开菜单来临时显示这些控制按钮。",
    ["Set up the auto queue for this slot.\n\nAlt+click the slot this menu opened from to toggle its auto queue on/off."] = "配置此槽位的自动换装队列。\n\nAlt+点击对应的屏幕按钮可快速开关自动队列。",
    ["Open the options window."] = "打开设置窗口。",
    ["Remove the slot this menu opened from."] = "从屏幕上移除该槽位按钮。",
    ["How many items before the menu wraps to the next row (used while \"Set menu columns\" is on)."] = "勾选“自定义菜单列数”后，菜单每行显示的装备数量。",
    ["Vertical or horizontal, for all button groups.\n\nA single group can still be switched: unlock the buttons (or hold Alt while opening a menu) and right-click the menu's border."] = "统一设置所有按钮组的菜单展开方向（纵向或横向）。\n\n单个按钮组仍可单独切换：解锁按钮（或按住 Alt 打开菜单）后右键点击菜单边框。",
    ["Hover an ItemRack button and press a key to bind it, Esc on a button removes its key.\n\nAlso in the game's key bindings (Esc menu), section ItemRack Forever. Keys for sets are set in the Sets tab."] = "鼠标悬停在 ItemRack 按钮上并按下快捷键即可绑定，按 Esc 清除绑定。\n\n也可在游戏 Esc 菜单的“按键设置 -> ItemRack Forever”中修改；套装快捷键请在“套装管理”页设置。",
    ["Check this to enable the auto queue for this slot: when the item goes on cooldown, it swaps for one higher on the list that's off cooldown."] = "勾选后启用该槽位自动队列：当前装备进入冷却时，会自动换成列表中优先级更高且未冷却的装备。",
    ["Remove this item from the list. Items in your bags come back at the end of the list."] = "将此装备从列表移除（仍在背包里的装备会重新出现在列表末尾）。",
    ["Marks an explicit end to the order, e.g. to use the passive effect of a trinket if no better trinkets are off cooldown."] = "标记队列终点：排在此项之后的装备不会自动换上（适合保留常驻被动饰品）。",
    ["Auto equip this item when it comes off cooldown, even if the equipped item is off cooldown and waiting to be used."] = "该装备冷却完毕后立即优先换上，即使当前装备也处于可用状态。",
    ["Suspend the auto queue for this slot while this item is equipped."] = "穿戴此装备期间暂停该槽位的自动队列。",
    ["Seconds after use before the item is swapped out, e.g. 20 to get the full 20 second buff."] = "使用后等待多少秒再换下（例如设 20 秒以吃满 20 秒增益）。",
    ["Shows the items of the selected set."] = "显示所选套装包含的装备。",
    ["Shows what you wear right now. Save puts it into the selected set."] = "显示你当前穿戴的装备；点击“保存”会将其写入所选套装。",
    ["Creates a new set from your current gear (name above, selected slots)."] = "以你当前的装备（上方输入的名称和已选槽位）创建新套装。",
    ["Overwrites the selected set with your current gear (selected slots) and the icon."] = "用当前装备（已选槽位）和图标覆盖所选套装。",
    ["Gives the selected set the name from the field above and the chosen icon."] = "将所选套装修改为上方输入的名称和当前图标。",
    ["Click, then press a key (with Shift/Ctrl/Alt if you like) to equip this set with it. Esc removes the key, a second click cancels.\n\nThe keys are also in the game's key bindings (Esc menu), section ItemRack Forever."] = "点击后按下快捷键（支持 Shift/Ctrl/Alt 组合）即可一键穿戴该套装；按 Esc 清除，再点一次取消。\n\n也可在游戏按键设置的 ItemRack Forever 分类中修改。",
}

local PREFIX = {
    { "^ItemRack Forever ", "ItemRack 一键换装 " },
    { "^Set: ", "套装：" },
    { "^Key: ", "按键：" },
    { "^Type: Buff$", "类型：增益（Buff）" },
    { "^Type: Stance/Form$", "类型：姿态/形态" },
    { "^Type: Zone$", "类型：区域" },
    { "^Type: Place$", "类型：场景" },
    { "^Type: Script$", "类型：自定义脚本" },
    { "^Type: ", "类型：" },
    { " Auto Queue$", " 自动队列" },
    { "^(%d+) of (%d+) slots in set$", "已包含 %1 / %2 个部位" },
    { "  |cff33ff33%(equipped%)|r$", "  |cff33ff33(已穿戴)|r" },
    { "  |cff888888%(hidden%)|r$", "  |cff888888(已隐藏)|r" },
}

local SLOT_MAP = {
    Ammo = "弹药", Head = "头部", Neck = "颈部", Shoulder = "肩部",
    Shirt = "衬衣", Chest = "胸部", Waist = "腰部", Legs = "腿部",
    Feet = "脚部", Wrist = "手腕", Hands = "手部",
    ["Top Finger"] = "戒指1", ["Bottom Finger"] = "戒指2",
    ["Top Trinket"] = "饰品1", ["Bottom Trinket"] = "饰品2",
    Cloak = "背部", ["Main Hand"] = "主手", ["Off Hand"] = "副手",
    Ranged = "远程/圣物", Tabard = "战袍", Sets = "套装",
}

local function translateText(text)
    if issecretvalue and issecretvalue(text) then return text end
    if type(text) ~= "string" then return text end
    if EXACT[text] then return EXACT[text] end
    local out = text
    for _, rule in ipairs(PREFIX) do
        local replaced, n = string.gsub(out, rule[1], rule[2])
        if n and n > 0 then out = replaced end
    end
    return out
end

local hookedOpt, hookedBind, hookedPicker = false, false, false
local function HookOptionsFrame()
    local f = _G.IRFOptionsFrame
    if f and not hookedOpt then
        hookedOpt = true
        Hub.TranslateFrame(f, EXACT, PREFIX)
        f:HookScript("OnShow", function(self)
            C_Timer.After(0, function() Hub.TranslateFrame(self, EXACT, PREFIX) end)
        end)
    end
end

local function TranslateAuxFrames()
    local bf = _G.IRFBindFrame
    if bf then
        if not hookedBind then
            hookedBind = true
            bf:HookScript("OnShow", function(self)
                C_Timer.After(0, function() Hub.TranslateFrame(self, EXACT, PREFIX) end)
            end)
        end
        if bf:IsShown() then Hub.TranslateFrame(bf, EXACT, PREFIX) end
    end
    local pf = _G.IRFIconPicker
    if pf then
        if not hookedPicker then
            hookedPicker = true
            pf:HookScript("OnShow", function(self)
                C_Timer.After(0, function() Hub.TranslateFrame(self, EXACT, PREFIX) end)
            end)
        end
        if pf:IsShown() then Hub.TranslateFrame(pf, EXACT, PREFIX) end
    end
end

local function ApplyItemRackLocale()
    local IRF = _G.ItemRackForever
    if type(IRF) ~= "table" then return end

    -- Translate SlotInfo display names
    if type(IRF.SlotInfo) == "table" then
        for _, info in pairs(IRF.SlotInfo) do
            if type(info) == "table" and SLOT_MAP[info.real] then
                info.real = SLOT_MAP[info.real]
            end
        end
    end

    -- Wrap IRF.OnTooltip to translate minimap & option tooltips dynamically
    if type(IRF.OnTooltip) == "function" and not IRF._cnHookedTooltip then
        local orig = IRF.OnTooltip
        IRF.OnTooltip = function(self, title, body, ...)
            return orig(self, translateText(title), translateText(body), ...)
        end
        IRF._cnHookedTooltip = true
    end

    -- Hook ToggleOptions & tab refreshes
    if type(IRF.ToggleOptions) == "function" and not IRF._cnHookedToggle then
        hooksecurefunc(IRF, "ToggleOptions", function()
            HookOptionsFrame()
            if _G.IRFOptionsFrame then
                C_Timer.After(0, function() Hub.TranslateFrame(_G.IRFOptionsFrame, EXACT, PREFIX) end)
            end
        end)
        IRF._cnHookedToggle = true
    end

    for _, fnName in ipairs({ "RefreshOptions", "RefreshQueueTab", "RefreshSetsTab", "RefreshEventsTab" }) do
        local flag = "_cnHooked_" .. fnName
        if type(IRF[fnName]) == "function" and not IRF[flag] then
            hooksecurefunc(IRF, fnName, function()
                if _G.IRFOptionsFrame and _G.IRFOptionsFrame:IsShown() then
                    Hub.TranslateFrame(_G.IRFOptionsFrame, EXACT, PREFIX)
                end
            end)
            IRF[flag] = true
        end
    end

    for _, fnName in ipairs({ "ToggleBindMode", "ToggleIconPicker" }) do
        local flag = "_cnHooked_" .. fnName
        if type(IRF[fnName]) == "function" and not IRF[flag] then
            hooksecurefunc(IRF, fnName, function()
                C_Timer.After(0, TranslateAuxFrames)
            end)
            IRF[flag] = true
        end
    end

    HookOptionsFrame()
    TranslateAuxFrames()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
    ApplyItemRackLocale()
    self:UnregisterAllEvents()
end)
