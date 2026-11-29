if GetLocale() ~= "zhCN" then return end

local Hub = _G.MyCNLocale
local MAP = {
    ["SilverDragon"] = "SilverDragon 稀有怪监控",
    ["About"] = "关于",
    ["General"] = "常规",
    ["Loot"] = "掉落",
    ["Notability"] = "重要度标记",
    ["Announcements"] = "警报与通知",
    ["Announce"] = "通告",
    ["Announce to chat"] = "发送到聊天频道",
    ["Chat announcements"] = "聊天频道通告",
    ["Chat"] = "聊天",
    ["Scanning"] = "扫描设置",
    ["Scan interval"] = "扫描间隔",
    ["Recording delay"] = "记录冷却延迟",
    ["Enabled"] = "启用",
    ["All"] = "全部",
    ["Any"] = "任意",
    ["Appearance"] = "外观",
    ["Background color"] = "背景颜色",
    ["Browse rares"] = "浏览稀有怪",
    ["Browser"] = "稀有怪图鉴",
    ["Class"] = "职业",
    ["Class colored border"] = "职业颜色边框",
    ["ClickTarget"] = "点击目标弹窗",
    ["Close after"] = "自动关闭延时",
    ["Color"] = "颜色",
    ["Create Macro"] = "创建选中宏",
    ["Duration"] = "持续时间",
    ["Emphasize notable"] = "高亮重要目标",
    ["Expansion"] = "资料片",
    ["Faction"] = "阵营",
    ["Filters"] = "筛选器",
    ["Flash"] = "屏幕闪烁",
    ["Flash the screen?"] = "发现稀有时闪烁屏幕",
    ["Flash the screen differently when we see a boss rare?"] = "发现首领级稀有时使用不同闪烁",
    ["Flash the screen differently when we see a mob with a mount?"] = "发现掉落坐骑的稀有时使用不同闪烁",
    ["Height"] = "高度",
    ["Width"] = "宽度",
    ["Icon"] = "图标",
    ["Icon Alpha"] = "图标透明度",
    ["Icon Scale"] = "图标缩放",
    ["Icon settings"] = "图标设置",
    ["Intensity"] = "强度",
    ["Level"] = "等级",
    ["Macro"] = "宏",
    ["Map Overlay"] = "地图图标覆盖",
    ["Mark the mob"] = "自动标记稀有怪",
    ["Marker"] = "团队标记",
    ["Messages"] = "提示消息",
    ["Minimap"] = "小地图",
    ["Minimap tracking"] = "小地图追踪扫描",
    ["Mobs"] = "怪物",
    ["Mount"] = "坐骑",
    ["Pet"] = "宠物",
    ["Toy"] = "玩具",
    ["Item"] = "物品",
    ["Recipe"] = "配方",
    ["Achievement"] = "成就",
    ["Currency"] = "货币",
    ["Profession"] = "专业",
    ["Outdoors"] = "仅室外",
    ["Rare Sources"] = "稀有怪来源",
    ["Rares"] = "稀有怪",
    ["Relaxed targeting"] = "宽松目标匹配",
    ["Repeat..."] = "重复提醒...",
    ["Replace an existing waypoint if one is set"] = "已有路径点时自动替换",
    ["Reset hidden nodes"] = "重置已隐藏节点",
    ["Reward"] = "奖励",
    ["Show 3d model"] = "显示 3D 模型",
    ["Show if you need a drop from a mob"] = "提示是否缺少该怪掉落",
    ["Show if you need a rare mob for an achievement"] = "提示是否缺少该怪成就",
    ["Show ignored mobs"] = "显示已忽略怪物",
    ["Show last seen rare"] = "显示上次见到的稀有",
    ["Show loot"] = "显示掉落列表",
    ["Show minimap icon"] = "显示小地图图标",
    ["Show mob ids in tooltips"] = "鼠标提示显示怪物 ID",
    ["Show non-achievement rares"] = "显示非成就稀有怪",
    ["Show non-achievement treasures"] = "显示非成就宝箱",
    ["Show on edge"] = "在小地图边缘显示",
    ["Show on the mount list"] = "在坐骑列表中显示",
    ["Show on the world map"] = "在世界地图显示",
    ["Show other rares in the zone"] = "显示同区域其他稀有",
    ["Show rares"] = "显示稀有怪",
    ["Show source"] = "显示来源",
    ["Show status"] = "显示状态",
    ["Show the click shortcuts in the tooltip"] = "在提示中显示快捷点击说明",
    ["Show the click-target frame for mobs"] = "发现稀有怪时弹出点击框",
    ["Show the click-target frame for treasures"] = "发现宝箱时弹出点击框",
    ["Show the drops while you're in combat"] = "战斗中也显示掉落列表",
    ["Show the map"] = "显示地图",
    ["Show the routes that some mobs take"] = "显示部分稀有怪的巡逻路线",
    ["Show tooltip"] = "显示鼠标提示",
    ["Show treasures"] = "显示宝箱",
    ["Skip completed mobs"] = "跳过已击杀/完成的稀有",
    ["Skip known vignettes"] = "跳过已知小地图星标",
    ["Sound to Play"] = "提示音效",
    ["Sounds"] = "音效",
    ["Source font size"] = "来源字体大小",
    ["Sources"] = "来源",
    ["Sources SilverDragon knows"] = "SilverDragon 识别的来源",
    ["Sources to ignore"] = "要忽略的来源",
    ["Specific"] = "指定选项",
    ["Stack size"] = "堆叠数量",
    ["Status font size"] = "状态字体大小",
    ["Style"] = "样式",
    ["Style options"] = "样式设置",
    ["Sync"] = "同步",
    ["Targets"] = "目标扫描",
    ["Test it!"] = "测试警报！",
    ["Theme"] = "主题",
    ["Title font size"] = "标题字体大小",
    ["Tooltips"] = "鼠标提示",
    ["Treasures"] = "宝箱",
    ["Type"] = "类型",
    ["Types"] = "类别",
    ["Vignette"] = "小地图星标",
    ["Vignettes"] = "小地图星标",
    ["Waypoints"] = "路径点导航",
    ["What to display"] = "显示内容",
    ["Where to make them..."] = "路径点创建方式...",
    ["Which"] = "显示范围",
    ["Which rares"] = "显示哪些稀有怪",
    ["Which rares?"] = "显示哪些稀有怪？",
    ["Which treasures"] = "显示哪些宝箱",
    ["Which treasures?"] = "显示哪些宝箱？",
    ["World Map"] = "世界地图",
    ["Accept syncs from guild members"] = "接收公会成员同步的稀有信息",
    ["Accept syncs from party members"] = "接收小队成员同步的稀有信息",
    ["Accept syncs from raid members"] = "接收团队成员同步的稀有信息",
    ["Don't send rare information to others"] = "不向他人发送稀有信息",
    ["Check mobs that you mouse over."] = "扫描鼠标指向的怪物",
    ["Check the targets of people in your group."] = "扫描队友当前选中的目标",
    ["Check units whose nameplates appear."] = "扫描屏幕上出现姓名板的单位",
    ["Listen for mobs that announce themselves in chat"] = "监听聊天框中喊话出现的稀有怪",
    ["Only look for mobs that are still flagged as rare"] = "仅检测仍带稀有银龙标记的怪物",
    ["Scan by looking at minimap tracking data"] = "通过小地图追踪数据扫描",
    ["Set a raid target marker on a mob once you see it."] = "发现稀有时自动为其打上团队标记",
    ["Immediate announce to..."] = "立即通告到...",
    ["Make a waypoint as soon as something is seen"] = "发现目标后立即创建路径点",
    ["Make a waypoint for loot"] = "为掉落/宝箱创建路径点",
    ["Make a waypoint for mobs"] = "为稀有怪创建路径点",
    ["Make a waypoint for..."] = "路径点创建对象...",
    ["If TomTom is installed, use it"] = "如已安装 TomTom，优先使用 TomTom 箭头",
    ["If DeadlyBossMods is installed, use it"] = "如已安装 DBM，使用 DBM 箭头",
    ["Use the built-in Blizzard waypoints"] = "使用暴雪原生路径点",
    ["Play sounds for regular mobs"] = "普通稀有怪播放提示音",
    ["Play a sound for mobs that drop a mount"] = "掉落坐骑的稀有怪播放提示音",
    ["Play a sound for mobs that require a group"] = "需要组队的稀有怪播放提示音",
    ["Play a sound for notable treasures"] = "重要宝箱播放提示音",
    ["Play sounds even when muted"] = "静音时仍播放提示音",
    ["Play sounds from synced mobs from party/raid members"] = "队友同步稀有怪时播放提示音",
    ["Play sounds from synced mobs from guild members not in group"] = "非同队公会成员同步时播放提示音",
    ["Count uncaught pets as notable loot"] = "将未收集宠物视为重要掉落",
    ["Count unlearned toys as notable loot"] = "将未学习玩具视为重要掉落",
    ["Count unearned achievement-progress as notable"] = "将未完成成就进度视为重要目标",
    ["...even when you're dead"] = "...即使处于死亡状态",
    ["But not if you're in a group!"] = "但在队伍中时不触发！",
    ["...and looted ones"] = "...包含已拾取过的",
    ["...and finished ones"] = "...包含已完成的",
    ["...and unknown ones"] = "...包含未知的",
    ["...and unsure ones"] = "...包含不确定的",
    ["...and emptied ones"] = "...包含已清空的",
    ["These settings control the look and feel of the icon."] = "控制地图图标的外观与透明度。",
}

local function TranslateOptionsTable(tbl, visited)
    if type(tbl) ~= "table" then return end
    visited = visited or {}
    if visited[tbl] then return end
    visited[tbl] = true
    if type(tbl.name) == "string" and MAP[tbl.name] then
        tbl.name = MAP[tbl.name]
    end
    if type(tbl.desc) == "string" and MAP[tbl.desc] then
        tbl.desc = MAP[tbl.desc]
    end
    if type(tbl.args) == "table" then
        for _, child in pairs(tbl.args) do
            TranslateOptionsTable(child, visited)
        end
    end
end

local wrappedGetter
local translationError
local function TryTranslateOptions(options)
    local ok, err = pcall(TranslateOptionsTable, options)
    if not ok and not translationError then
        translationError = true
        if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog("MyCNLocale_SilverDragon", tostring(err)) end
    end
end

local function HookSilverDragon()
    if not LibStub then return end
    local ACR = LibStub("AceConfigRegistry-3.0", true)
    if not ACR or not ACR.GetOptionsTable or not ACR.RegisterOptionsTable then return end
    local getter = ACR:GetOptionsTable("SilverDragon")
    if type(getter) == "function" and getter ~= wrappedGetter then
        ACR:RegisterOptionsTable("SilverDragon", function(uiType, uiName)
            local options = getter(uiType, uiName)
            TryTranslateOptions(options)
            return options
        end)
        wrappedGetter = ACR:GetOptionsTable("SilverDragon")
    elseif type(getter) == "table" then
        TryTranslateOptions(getter)
    end
end

local HISTORY_EXACT = { ["None seen"] = "暂无发现" }
local HISTORY_PREFIX = { { "^(%d+) seen$", "已发现 %1 个" } }
local watchedHistory, watchedHistoryFrame

local function TranslateHistoryTitle(frame)
    Hub.TranslateFrame(frame.title, HISTORY_EXACT, HISTORY_PREFIX)
end

local function WatchHistoryFrame()
    local frame = _G.SilverDragonHistoryFrame
    if not frame or frame == watchedHistoryFrame or type(frame.RefreshForContents) ~= "function" then return end
    watchedHistoryFrame = frame
    hooksecurefunc(frame, "RefreshForContents", TranslateHistoryTitle)
    TranslateHistoryTitle(frame)
end

local function WatchHistory()
    local ace = LibStub and LibStub("AceAddon-3.0", true)
    local core = ace and ace:GetAddon("SilverDragon", true)
    local history = core and core:GetModule("History", true)
    if history and history ~= watchedHistory and type(history.CreateWindow) == "function" then
        watchedHistory = history
        hooksecurefunc(history, "CreateWindow", WatchHistoryFrame)
    end
    WatchHistoryFrame()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" or name == "SilverDragon_History" then WatchHistory() end
    if event == "ADDON_LOADED" and name ~= "SilverDragon" and name ~= "SilverDragon_Overlay" then return end
    C_Timer.After(0.5, HookSilverDragon)
    if event == "PLAYER_LOGIN" then self:UnregisterEvent(event) end
end)
