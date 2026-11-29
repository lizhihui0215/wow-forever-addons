local ADDON = ...

-- =============================================================
-- 自建插件中控台 & 统一调试面板 (AddonDebugBoard 1.1.0)
-- 小地图按钮：左键打开中控台 · 右键一键发送报告到 BugSack · Shift+右键打开设置
-- 只读采集，不改动任何第三方原文件
-- =============================================================

local MAX_ERRORS, MAX_OUTPUT = 60, 120
local MAX_ERR_LEN, MAX_OUT_LEN = 2600, 320
local TRACE_LEN = 1000

local DB
local panel, scrollFrame, editBox, statusText, tabButtons, controlBar
local currentTab = 1
local pendingRefresh

local UpdateBadge, Refresh, UpdateTabs, scheduleRefresh, SyncBugGrabber, SendReportToBugSack, RunFullSelfCheck

-- -------------------------------------------------------------
-- 小工具
-- -------------------------------------------------------------
local function Trunc(s, n)
    s = tostring(s or "")
    s = s:gsub("\r", "")
    if #s > n then s = s:sub(1, n) .. " …(已截断)" end
    return s
end

local function Now()
    local ok, v = pcall(date, "%H:%M:%S")
    return ok and v or "?"
end

local function Trace(start, count)
    count = count or 20
    if debugstack then
        local ok, tb = pcall(debugstack, start or 2, count, 6)
        if ok and type(tb) == "string" and tb ~= "" then return tb end
    end
    if debug and debug.traceback then
        local ok, tb = pcall(debug.traceback, "", start or 2)
        if ok and type(tb) == "string" and tb ~= "" then return tb end
    end
    return nil
end

local function WithTrace(text, start, maxLen)
    text = tostring(text or "")
    if text:find("stack traceback", 1, true) then return text end
    local tb = Trace(start or 2)
    if tb then
        if maxLen then tb = tb:sub(1, maxLen) end
        text = text .. "\n" .. tb
    end
    return text
end

local function InitDB()
    if type(AddonDebugBoardDB) ~= "table" then AddonDebugBoardDB = {} end
    DB = AddonDebugBoardDB
    if type(DB.errors) ~= "table" then DB.errors = {} end
    if type(DB.output) ~= "table" then DB.output = {} end
    if DB.paused == nil then DB.paused = false end
    if DB.captureAllChat == nil then DB.captureAllChat = false end
    if DB.capturePrint == nil then DB.capturePrint = false end
    if DB.autoMode == nil then DB.autoMode = false end
    if DB.bgSynced == nil then DB.bgSynced = 0 end
    if DB.newErrors == nil then DB.newErrors = 0 end
    if DB.minimapAngle == nil then DB.minimapAngle = 300 end
    if DB.toBugSack == nil then DB.toBugSack = true end
    if type(DB.minimap) ~= "table" then
        DB.minimap = { hide = false, minimapPos = DB.minimapAngle, lock = false }
    end
end

InitDB()

-- -------------------------------------------------------------
-- 日志缓冲与 BugSack 推送
-- -------------------------------------------------------------
local function SourceOf(text)
    local m = text:match("AddOns/([%w_%-%.]+)/")
    if m then return (m:gsub("/$", "")) end
    m = text:match("AddOns/([%w_%-%.]+)%.lua")
    if m then return m end
    return "Unknown"
end

local function TagOf(text)
    if text:find("-----", 1, true) == 1 then return "会话" end
    local m = text:match("%[([^%]]+)%]")
    if m and #m <= 32 then return m end
    return "(无标记)"
end

local function PushToBugGrabber(payload, prefix)
    if not _G.BugGrabber then return false end
    local h = geterrorhandler and geterrorhandler()
    if type(h) ~= "function" then return false end
    local header = prefix or "【自建插件】"
    local ok = pcall(h, header .. tostring(payload), true)
    return ok == true
end

local function ToBugSack(text)
    if not (DB and DB.toBugSack) then return end
    PushToBugGrabber(text, "【自建插件】")
end

local function Push(key, cap, text, maxLen, skipBugSack)
    if not DB or DB.paused then return end
    local list = DB[key]
    if type(list) ~= "table" then list = {}; DB[key] = list end
    local entry = { t = Now(), text = Trunc(text, maxLen) }
    if key == "errors" then
        entry.src = SourceOf(entry.text)
    else
        entry.tag = TagOf(entry.text)
    end
    list[#list + 1] = entry
    while #list > cap do table.remove(list, 1) end
    if key == "errors" then
        DB.newErrors = (DB.newErrors or 0) + 1
        if not skipBugSack then ToBugSack(entry.text) end
        if UpdateBadge then UpdateBadge() end
    end
    if scheduleRefresh then scheduleRefresh() end
end

-- -------------------------------------------------------------
-- 采集：Lua 报错 + 自建模块的聊天输出
-- -------------------------------------------------------------
local CAPTURE_TAGS = {
    "副天赋提示", "Sharpie", "MyCN", "EA_ShiftTotal", "EA2GIBridge",
    "AHProfit", "GI_Baganator", "SGJ", "DebugBoard", "[adb", "FDJ",
}

local function ShouldCapture(msg)
    if not (DB and (DB.autoMode or DB.captureAllChat)) then return false end
    for i = 1, #CAPTURE_TAGS do
        if msg:find(CAPTURE_TAGS[i], 1, true) then return true end
    end
    if msg:find("AddOns/", 1, true) or msg:find("attempt to", 1, true)
       or msg:find("stack traceback", 1, true) then
        return true
    end
    return false
end

local function InstallPrintHook()
    local orig = _G.print
    if type(orig) ~= "function" then return end
    _G.print = function(...)
        if DB and (DB.autoMode or DB.capturePrint) then
            local okCol, text = pcall(function(...)
                local n = select("#", ...)
                local parts = {}
                for i = 1, n do
                    local v = select(i, ...)
                    if v ~= nil then parts[#parts + 1] = tostring(v) end
                end
                return table.concat(parts, " ")
            end, ...)
            if okCol and text and text ~= "" and not text:find("[DebugBoard]", 1, true) then
                pcall(Push, "output", MAX_OUTPUT, text, MAX_OUT_LEN)
            end
        end
        return orig(...)
    end
end

local hooksInstalled = false
local function InstallHooks()
    if hooksInstalled then return end
    hooksInstalled = true

    local ok, old = pcall(geterrorhandler)
    if ok and type(old) == "function" then
        pcall(seterrorhandler, function(err)
            pcall(function()
                local s = tostring(err)
                -- 跳过我们自己主动推送到 BugSack 的中控台报告，避免回环
                if not s:find("【自建插件", 1, true) then
                    local msg = WithTrace(s, 2, TRACE_LEN)
                    Push("errors", MAX_ERRORS, msg, MAX_ERR_LEN, true)
                end
            end)
            return old(err)
        end)
    end

    local frame = _G.DEFAULT_CHAT_FRAME
    if frame and type(frame.AddMessage) == "function" then
        local orig = frame.AddMessage
        frame.AddMessage = function(self, msg, ...)
            if DB and msg then
                pcall(function()
                    if type(msg) == "string" and ShouldCapture(msg) then
                        Push("output", MAX_OUTPUT, msg, MAX_OUT_LEN)
                    end
                end)
            end
            return orig(self, msg, ...)
        end
    end

    InstallPrintHook()
end

-- -------------------------------------------------------------
-- 插件查询（新旧 API 都兼容）
-- -------------------------------------------------------------
local function AddonLoaded(name)
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    if not fn then return false end
    local ok, v = pcall(fn, name)
    return ok and v == true
end

local function AddonExists(name)
    local fn = C_AddOns and C_AddOns.DoesAddOnExist
    if fn then
        local ok, v = pcall(fn, name)
        if ok then return v == true end
    end
    local info = (C_AddOns and C_AddOns.GetAddOnInfo) or _G.GetAddOnInfo
    if info then
        local ok, v = pcall(info, name)
        if ok and v ~= nil then return true end
    end
    return false
end

local function AddonVersion(name)
    local fn = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
    if not fn then return nil end
    local ok, v = pcall(fn, name, "Version")
    if ok and v and v ~= "" then return tostring(v) end
    return nil
end

-- -------------------------------------------------------------
-- 全部 20 个自建模块 + 第三方基座清单
-- -------------------------------------------------------------
local FEATURE_MODULES = {
    "AddonDebugBoard",
    "SharpieSpecArrows",
    "SharpieOffspecToast",
    "SharpieLevelWeights",
    "EA_ShiftTotal",
    "EA2GIBridge",
    "GI_BaganatorCompat",
    "AHProfitExport",
}

local LOCALE_MODULES = {
    "MyCNLocale",
    "MyCNLocale_SGJ",
    "MyCNLocale_FDJ",
    "MyCNLocale_LFG",
    "MyCNLocale_ItemRack",
    "MyCNLocale_BuyEmAll",
    "MyCNLocale_MBB",
    "MyCNLocale_EasyMarks",
    "MyCNLocale_SilverDragon",
    "MyCNLocale_Details",
    "MyCNLocale_DetailsPlugins",
    "MyCNLocale_GSE",
}

local DEPS = {
    ["AHProfitExport"]      = { "EasyAuction" },
    ["EA2GIBridge"]         = { "EasyAuction", "GearInsight_Forever" },
    ["GI_BaganatorCompat"]  = { "GearInsight_Forever", "Baganator" },
    ["EA_ShiftTotal"]       = { "EasyAuction" },
    ["SharpieSpecArrows"]   = { "SharpiesGearJudge" },
    ["SharpieOffspecToast"] = { "SharpiesGearJudge" },
    ["SharpieLevelWeights"] = { "SharpiesGearJudge" },
    ["MyCNLocale_SGJ"]      = { "MyCNLocale", "SharpiesGearJudge" },
    ["MyCNLocale_FDJ"]      = { "MyCNLocale", "ForeverDungeonJournal" },
    ["MyCNLocale_LFG"]      = { "MyCNLocale", "LFG - How It Should Be" },
}

local THIRD_PARTY = {
    "SharpiesGearJudge", "ForeverDungeonJournal", "LFG - How It Should Be",
    "EasyAuction", "GearInsight_Forever", "Baganator",
    "Details", "GSE", "ItemRackForever", "MinimapButtonButton",
    "SilverDragon", "EasyMarksForever", "BuyEmAllForeverFix",
    "!BugGrabber", "BugSack",
}

local function DepText(name)
    local deps = DEPS[name]
    if not deps then return "" end
    local parts = {}
    for i = 1, #deps do
        local d = deps[i]
        parts[#parts + 1] = d .. (AddonLoaded(d) and "✓" or "✗")
    end
    return "   依赖 " .. table.concat(parts, "、")
end

local function AppendModuleGroup(L, title, list)
    L[#L + 1] = title
    for i = 1, #list do
        local name = list[i]
        local loaded = AddonLoaded(name)
        local exists = loaded or AddonExists(name)
        local mark = loaded and "✓" or (exists and "·" or "✗")
        local state = loaded and "" or (exists and "（未加载）" or "（缺失）")
        local ver = AddonVersion(name)
        L[#L + 1] = string.format("  %s %s %s%s%s", mark, name, ver or "-", state, DepText(name))
    end
end

local function ModuleLines()
    local L = {}
    AppendModuleGroup(L, "【功能增强与桥接（8）】", FEATURE_MODULES)
    L[#L + 1] = ""
    AppendModuleGroup(L, "【独立汉化套件（12）】", LOCALE_MODULES)
    L[#L + 1] = ""
    L[#L + 1] = "【第三方基座与报错组件】"
    for i = 1, #THIRD_PARTY do
        local name = THIRD_PARTY[i]
        local loaded = AddonLoaded(name)
        local exists = loaded or AddonExists(name)
        local mark = loaded and "✓" or (exists and "·" or "✗")
        L[#L + 1] = string.format("  %s %s %s", mark, name, AddonVersion(name) or "-")
    end
    return L
end

local function EnvLines()
    local L = {}
    local ok, version, build, _, toc = pcall(GetBuildInfo)
    L[#L + 1] = string.format("BugSack 推送：%s（/adb bs on|off 切换；/adb send 立即发送完整报告）",
        (DB and DB.toBugSack) and "开（自建报错自动进 BugSack）" or "关")
    L[#L + 1] = string.format("BugSack / !BugGrabber：%s / %s",
        AddonLoaded("BugSack") and "已加载" or "未加载",
        AddonLoaded("!BugGrabber") and "已加载" or "未加载")
    L[#L + 1] = string.format("客户端：%s（build %s，接口 %s，语言 %s）",
        tostring(ok and version or "?"), tostring(build or "?"), tostring(toc or "?"),
        tostring(GetLocale and GetLocale() or "?"))

    local name = UnitName("player") or "?"
    local classLoc, classTok = UnitClass("player")
    local level = UnitLevel("player")
    local realm = (GetRealmName and GetRealmName()) or ""
    if realm == "" then realm = "forever（本服 RealmName 返回空）" end
    L[#L + 1] = string.format("角色：%s · %s（%s）· %s 级 · %s · %s",
        name, tostring(classLoc or "?"), tostring(classTok or "?"), tostring(level or "?"),
        tostring((UnitFactionGroup and UnitFactionGroup("player")) or "?"), realm)

    local groupText = "?"
    if MSC and MSC.GetNumSpecGroups then
        local okG, groups = pcall(MSC.GetNumSpecGroups)
        local active = (MSC.GetActiveSpecGroup and MSC.GetActiveSpecGroup()) or 1
        if okG then groupText = string.format("%s 组（当前第 %s 组）", tostring(groups), tostring(active)) end
    elseif GetNumTalentGroups then
        local okG, groups = pcall(GetNumTalentGroups)
        if okG then groupText = string.format("%s 组", tostring(groups)) end
    end
    L[#L + 1] = "天赋组：" .. groupText

    if GetSpecialization and GetSpecializationInfo then
        local okS, spec = pcall(GetSpecialization)
        if okS and spec then
            local okI, _, specName = pcall(GetSpecializationInfo, spec)
            L[#L + 1] = string.format("当前专精：%s（index %s）", tostring(okI and specName or "?"), tostring(spec))
        end
    end

    local scale = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    L[#L + 1] = string.format("界面缩放：%.2f · 分辨率：%s x %s",
        scale, tostring((UIParent and UIParent.GetWidth and math.floor(UIParent:GetWidth())) or "?"),
        tostring((UIParent and UIParent.GetHeight and math.floor(UIParent:GetHeight())) or "?"))

    local total, loaded = 0, 0
    local numFn = C_AddOns and C_AddOns.GetNumAddOns
    local infoFn = C_AddOns and C_AddOns.GetAddOnInfo
    if numFn and infoFn then
        local okN, n = pcall(numFn)
        if okN and n then
            total = n
            for i = 1, n do
                local okI, addonName = pcall(infoFn, i)
                if okI and addonName and AddonLoaded(addonName) then loaded = loaded + 1 end
            end
        end
    end
    L[#L + 1] = string.format("插件：已加载 %d / 共 %d", loaded, total)

    if getgcinfo then
        local okM, kb = pcall(getgcinfo)
        if okM and kb then
            L[#L + 1] = string.format("Lua 内存：%.1f MB", kb / 1024)
        end
    end

    L[#L + 1] = "统计时间：" .. (date and date("%Y-%m-%d %H:%M:%S") or "?")
    L[#L + 1] = string.format("采集模式：%s · 记录状态：%s",
        (DB and DB.autoMode) and "自动调试（print+聊天全量）" or "手动（只记错误和 /adb log）",
        DB and DB.paused and "已暂停" or "记录中")
    return L
end

-- -------------------------------------------------------------
-- 分组与渲染
-- -------------------------------------------------------------
local function GroupBy(list, field)
    local groups, order = {}, {}
    for i = #list, 1, -1 do
        local e = list[i]
        local key = e[field] or "其他"
        local g = groups[key]
        if not g then
            g = {}
            groups[key] = g
            order[#order + 1] = key
        end
        g[#g + 1] = e
    end
    table.sort(order, function(a, b)
        local na, nb = #groups[a], #groups[b]
        if na ~= nb then return na > nb end
        return a < b
    end)
    return groups, order
end

local function RecentSlice(list, limit)
    local out = {}
    local n = #list
    local start = math.max(1, n - limit + 1)
    for i = start, n do out[#out + 1] = list[i] end
    return out, start - 1
end

local function RenderRecentGrouped(list, field, limit, what, cap, fieldName, emptyText, emptyTips)
    local L = {}
    local total = list and #list or 0
    local slice, hidden = RecentSlice(list or {}, math.max(limit, 1))
    L[#L + 1] = string.format("%s %d 条（最多保留 %d，%s分组；下面列最近 %d 条）",
        what, total, cap, fieldName, #slice)
    L[#L + 1] = string.rep("-", 56)
    if total == 0 then
        L[#L + 1] = emptyText
        if emptyTips then
            L[#L + 1] = ""
            for i = 1, #emptyTips do L[#L + 1] = emptyTips[i] end
        end
        return table.concat(L, "\n")
    end
    local groups, order = GroupBy(slice, field)
    for _, key in ipairs(order) do
        local g = groups[key]
        L[#L + 1] = string.format("【%s】%d 条", key, #g)
        for i = #g, 1, -1 do
            L[#L + 1] = string.format("  [%s] %s", tostring(g[i].t or "?"), tostring(g[i].text or ""))
        end
        L[#L + 1] = ""
    end
    if hidden > 0 then
        L[#L + 1] = string.format("…更早有 %d 条没列出来（缓冲上限 %d，可先「清空本页」再复现）", hidden, cap)
    end
    return table.concat(L, "\n")
end

local function RenderErrors()
    return RenderRecentGrouped(DB and DB.errors, "src", 12, "错误", MAX_ERRORS, "按来源插件",
        "暂无错误记录。",
        {
            "所有 Lua 报错（含 !BugGrabber 同步）都会汇总到这里，带完整堆栈。",
            "遇到问题时点下方「发到BugSack」或「生成报告」，整段复制发给开发即可。",
        })
end

local function RenderOutputs()
    return RenderRecentGrouped(DB and DB.output, "tag", 30, "输出", MAX_OUTPUT, "按模块标记",
        "暂无记录。",
        {
            "自建模块通过 AddonDebugBoardLog 上报的诊断会自动进入这里。",
            "如需抓取偶发问题，点击「自动捕获」临时开启 print + 聊天全量采集，复现后再关闭。",
        })
end

local function RenderModules()
    local L = {}
    L[#L + 1] = "✓ 已加载   · 存在但未加载   ✗ 缺失（共监控 20 个自建模块）"
    L[#L + 1] = string.rep("-", 56)
    local lines = ModuleLines()
    for i = 1, #lines do L[#L + 1] = lines[i] end
    return table.concat(L, "\n")
end

local function RenderEnv()
    local lines = EnvLines()
    return table.concat(lines, "\n")
end

local function RenderReport()
    local L = {}
    L[#L + 1] = "=== WoW Forever 自建插件中控台调试报告 ==="
    L[#L + 1] = ""
    L[#L + 1] = "【环境】"
    local env = EnvLines()
    for i = 1, #env do L[#L + 1] = env[i] end
    L[#L + 1] = ""
    L[#L + 1] = "【自建模块（20）与基座】"
    local mods = ModuleLines()
    for i = 1, #mods do L[#L + 1] = mods[i] end
    L[#L + 1] = ""
    L[#L + 1] = RenderRecentGrouped(DB and DB.errors, "src", 10, "错误", MAX_ERRORS, "按来源插件", "（无）")
    L[#L + 1] = ""
    L[#L + 1] = RenderRecentGrouped(DB and DB.output, "tag", 20, "输出", MAX_OUTPUT, "按模块标记", "（无）")
    L[#L + 1] = ""
    L[#L + 1] = "=== 报告结束，整段复制发给开发即可 ==="
    return table.concat(L, "\n")
end

local RENDERERS = { RenderErrors, RenderOutputs, RenderModules, RenderEnv, RenderReport }
local TAB_NAMES = { "错误", "输出", "模块", "环境", "报告" }

-- -------------------------------------------------------------
-- BugGrabber 增量同步 + 一键发送完整报告到 BugSack
-- -------------------------------------------------------------
SyncBugGrabber = function()
    local sv = _G.BugGrabberDB
    if type(sv) ~= "table" or type(sv.errors) ~= "table" or not DB then return 0 end
    local list = sv.errors
    local n = #list
    local last = DB.bgSynced or 0
    if n < last then last = 0 end
    local added = 0
    for i = last + 1, n do
        local e = list[i]
        if type(e) == "table" then
            local msg = e.message or e.err or e.text
            if type(msg) == "string" and msg ~= "" and not msg:find("【自建插件", 1, true) then
                local body = msg
                if type(e.stack) == "string" and e.stack ~= ""
                   and not body:find("stack traceback", 1, true) then
                    body = body .. "\n" .. e.stack
                end
                Push("errors", MAX_ERRORS, "[BugGrabber] " .. body, MAX_ERR_LEN, true)
                added = added + 1
            end
        end
    end
    DB.bgSynced = n
    return added
end

-- 一键自检：把全部自建模块与关键注入状态做一次全面体检写入输出页
RunFullSelfCheck = function()
    pcall(SyncBugGrabber)
    local loadedF, loadedL = 0, 0
    local missing = {}
    for _, name in ipairs(FEATURE_MODULES) do
        if AddonLoaded(name) then loadedF = loadedF + 1 else missing[#missing + 1] = name end
    end
    for _, name in ipairs(LOCALE_MODULES) do
        if AddonLoaded(name) then loadedL = loadedL + 1 else missing[#missing + 1] = name end
    end

    local sgjOk = _G.SharpiesGearJudge and type(_G.SharpiesGearJudge.L) == "table" and _G.SharpiesGearJudge.L["Crit"] or "未就绪"
    local fdjOk = _G.ForeverDungeonJournal_NS and _G.ForeverDungeonJournal_NS.ContentLocales and _G.ForeverDungeonJournal_NS.ContentLocales.zhCN and "已注入" or "未就绪"
    local eaOk = (_G.EasyAuctionAPI and _G.EasyAuctionAPI.IsReady and select(2, pcall(_G.EasyAuctionAPI.IsReady))) and "就绪" or "未就绪"
    local giOk = (_G.GearInsightForever and _G.GearInsightForever.Prices) and "就绪" or "未就绪"

    local summary = string.format(
        "[中控自检] 功能模块 %d/%d · 汉化模块 %d/%d | SGJ(Crit=%s) · FDJ(%s) · EA(%s) · GI(%s)%s",
        loadedF, #FEATURE_MODULES, loadedL, #LOCALE_MODULES,
        tostring(sgjOk), tostring(fdjOk), tostring(eaOk), tostring(giOk),
        #missing > 0 and (" | 未加载: " .. table.concat(missing, ", ")) or " | 全部已加载"
    )
    Push("output", MAX_OUTPUT, summary, MAX_ERR_LEN)
    return summary
end

-- 一键发送完整诊断报告到 BugSack（持久化进 BugGrabber 并直接弹出 BugSack 窗口方便复制）
SendReportToBugSack = function(openWindow)
    if not DB then InitDB() end
    pcall(SyncBugGrabber)
    RunFullSelfCheck()
    local report = RenderReport()

    local pushed = PushToBugGrabber("\n" .. report, "【自建插件中控台】")
    local bs = _G.BugSack
    local opened = false
    if openWindow ~= false and bs and type(bs.OpenSack) == "function" then
        opened = pcall(bs.OpenSack, bs)
        -- 若 BugSack 滚动框存在，稍后确保完整显示最新报告
        if opened and _G.BugSackScrollText and C_Timer and C_Timer.After then
            C_Timer.After(0.12, function()
                local box = _G.BugSackScrollText
                if box and box.SetText then
                    pcall(box.SetText, box, report)
                    if box.SetCursorPosition then pcall(box.SetCursorPosition, box, 0) end
                end
            end)
        end
    end

    if pushed or opened then
        print("|cff33ff99[中控台]|r 完整调试日志已发送到 BugSack，直接全选复制粘贴即可。")
        if statusText then statusText:SetText("已发送到 BugSack：在 BugSack 窗口 Cmd+A / Cmd+C 复制即可") end
        return true
    end

    -- BugSack 不可用时，直接切到本面板「报告」页并全选
    if panel then
        currentTab = #TAB_NAMES
        Refresh()
        if editBox then
            editBox:SetFocus()
            if editBox.HighlightText then editBox:HighlightText() end
        end
        if statusText then statusText:SetText("未检测到 BugSack，已切到报告页并全选（Cmd+C 复制）") end
    end
    print("|cff33ff99[中控台]|r 未检测到 BugSack，已在调试台「报告」页全选日志。")
    return false
end

-- -------------------------------------------------------------
-- 面板
-- -------------------------------------------------------------
local function MakeButton(parent, label, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    return b
end

function Refresh()
    if not panel or not editBox then return end
    if not DB then InitDB() end
    pcall(SyncBugGrabber)
    local fn = RENDERERS[currentTab]
    local text = fn and fn() or ""
    editBox:SetText(text)
    if editBox.SetCursorPosition then pcall(editBox.SetCursorPosition, editBox, 0) end
    if scrollFrame and scrollFrame.UpdateScrollChildRect then
        pcall(scrollFrame.UpdateScrollChildRect, scrollFrame)
    end
    if not statusText then return end
    local extra = DB.autoMode and " · 自动调试中" or " · 手动模式"
    if DB.paused then extra = extra .. " · 记录已暂停" end
    if DB.toBugSack then extra = extra .. " · 自动推BugSack" end
    statusText:SetText(string.format("错误 %d · 输出 %d%s", #DB.errors, #DB.output, extra))
    if UpdateTabs then UpdateTabs() end
end

scheduleRefresh = function()
    if pendingRefresh then return end
    pendingRefresh = true
    C_Timer.After(0.25, function()
        pendingRefresh = false
        if panel and panel:IsShown() then Refresh() end
    end)
end

local function SelectTab(i)
    currentTab = i
    Refresh()
end

function UpdateTabs()
    if not tabButtons then return end
    for i = 1, #tabButtons do
        local b = tabButtons[i]
        if i == currentTab then
            b.text:SetTextColor(1, 0.85, 0.25)
            b.bg:SetColorTexture(0.18, 0.30, 0.45, 0.9)
        else
            b.text:SetTextColor(0.62, 0.66, 0.72)
            b.bg:SetColorTexture(0.10, 0.12, 0.16, 0.8)
        end
    end
end

local OpenOptionsPanel

local function CreatePanel()
    if panel then return end

    panel = CreateFrame("Frame", "AddonDebugBoardFrame", UIParent, "BackdropTemplate")
    panel:SetSize(660, 520)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    panel:SetBackdropColor(0.04, 0.05, 0.07, 0.96)
    panel:SetBackdropBorderColor(0.25, 0.60, 0.90, 0.9)

    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    panel.title:SetPoint("TOPLEFT", 14, -10)
    panel.title:SetText("自建插件中控台 · AddonDebugBoard")

    panel.sub = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.sub:SetPoint("TOPLEFT", panel.title, "BOTTOMLEFT", 1, -2)
    panel.sub:SetText("小地图图标：左键打开 · 右键一键发日志到 BugSack · /adb")

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -3)

    tabButtons = {}
    for i = 1, #TAB_NAMES do
        local b = CreateFrame("Button", nil, panel)
        b:SetSize(120, 24)
        b:SetPoint("TOPLEFT", 14 + (i - 1) * 126, -38)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(0.10, 0.12, 0.16, 0.8)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.text:SetPoint("CENTER", 0, 0)
        b.text:SetText(TAB_NAMES[i])
        b:SetScript("OnClick", function() SelectTab(i) end)
        tabButtons[i] = b
    end

    local bg = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    bg:SetPoint("TOPLEFT", 14, -66)
    bg:SetPoint("BOTTOMRIGHT", -14, 72)
    bg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    bg:SetBackdropColor(0.015, 0.018, 0.025, 0.92)
    bg:SetBackdropBorderColor(0.18, 0.24, 0.32, 0.9)

    scrollFrame = CreateFrame("ScrollFrame", "AddonDebugBoardScroll", bg, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 8, -8)
    scrollFrame:SetPoint("BOTTOMRIGHT", -28, 8)

    editBox = CreateFrame("EditBox", "AddonDebugBoardEditBox", scrollFrame)
    editBox:SetWidth(590)
    editBox:SetMultiLine(true)
    editBox:SetFontObject(ChatFontNormal)
    editBox:SetAutoFocus(false)
    editBox:SetMaxLetters(0)
    editBox:SetTextInsets(2, 2, 2, 2)
    editBox:SetScript("OnChar", function() end)
    editBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    editBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    editBox:SetScript("OnMouseDown", function(self) self:SetFocus() end)
    editBox:SetScript("OnTextChanged", function(self)
        if scrollFrame and scrollFrame.UpdateScrollChildRect then
            pcall(scrollFrame.UpdateScrollChildRect, scrollFrame)
        end
    end)
    scrollFrame:SetScrollChild(editBox)

    -- 底部操作栏（两行清晰布局）
    local y1 = -460
    local bx = 14
    local function addBtn1(label, w, fn)
        local b = MakeButton(panel, label, w, fn)
        b:SetPoint("TOPLEFT", panel, "TOPLEFT", bx, y1)
        bx = bx + w + 6
        return b
    end

    addBtn1("发到BugSack", 104, function() SendReportToBugSack(true) end)
    addBtn1("全量自检", 80, function()
        RunFullSelfCheck()
        SelectTab(2)
        statusText:SetText("自检完成：结果已写入「输出」页，可点「发到BugSack」复制")
    end)
    addBtn1("复制本页", 76, function()
        editBox:SetFocus()
        if editBox.HighlightText then editBox:HighlightText() end
        statusText:SetText("已全选：按 Cmd+C（Windows 为 Ctrl+C）复制")
    end)
    addBtn1("自动捕获", 76, function()
        local on = AutoMode()
        Refresh()
        statusText:SetText(on and "自动调试已开：print+聊天全量记录" or "已回手动模式")
    end)
    addBtn1("清空本页", 76, function()
        if currentTab == 1 then
            DB.errors = {}
            DB.newErrors = 0
            if UpdateBadge then UpdateBadge() end
        elseif currentTab == 2 then
            DB.output = {}
        end
        Refresh()
    end)
    addBtn1("暂停/继续", 76, function()
        DB.paused = not DB.paused
        Refresh()
    end)
    addBtn1("设置", 56, function() OpenOptionsPanel() end)
    addBtn1("刷新", 56, Refresh)

    statusText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    statusText:SetPoint("BOTTOMLEFT", 14, 14)
    statusText:SetPoint("BOTTOMRIGHT", -14, 14)
    statusText:SetJustifyH("LEFT")

    if UISpecialFrames and table.insert then
        table.insert(UISpecialFrames, "AddonDebugBoardFrame")
    end

    Refresh()
end

local function TogglePanel()
    if not DB then InitDB() end
    CreatePanel()
    if panel:IsShown() then
        panel:Hide()
    else
        panel:Show()
        DB.newErrors = 0
        if UpdateBadge then UpdateBadge() end
        Refresh()
    end
end

-- -------------------------------------------------------------
-- 小地图按钮（LibDBIcon 标准注册 + 兜底自绘）
-- -------------------------------------------------------------
local minimapBtn

function UpdateBadge()
    if not minimapBtn or not minimapBtn.badge then return end
    if DB and (DB.newErrors or 0) > 0 then
        minimapBtn.badge:Show()
    else
        minimapBtn.badge:Hide()
    end
end

local function Atan2(y, x)
    if math.atan2 then return math.atan2(y, x) end
    if x > 0 then return math.atan(y / x) end
    if x < 0 then return math.atan(y / x) + (y >= 0 and math.pi or -math.pi) end
    if y > 0 then return math.pi / 2 end
    if y < 0 then return -math.pi / 2 end
    return 0
end

local DEFAULT_ANGLE = 300

local function PlaceMinimapButton()
    if not minimapBtn or not _G.Minimap then return end
    if not DB then InitDB() end
    local angle = math.rad((DB and DB.minimapAngle) or DEFAULT_ANGLE)
    local radius = ((Minimap.GetWidth and Minimap:GetWidth()) or 140) * 0.55
    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
    minimapBtn:SetShown(Minimap:IsShown())
end

local function HandleIconClick(button)
    if button == "RightButton" then
        if IsShiftKeyDown and IsShiftKeyDown() then
            OpenOptionsPanel()
        else
            SendReportToBugSack(true)
        end
    else
        TogglePanel()
    end
end

local function CreateMinimapButton()
    if minimapBtn or not _G.Minimap then return end
    local b = CreateFrame("Button", "AddonDebugBoardMinimapButton", Minimap)
    b:SetSize(32, 32)
    b:SetFrameStrata("MEDIUM")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetMovable(true)
    b:RegisterForDrag("LeftButton")
    b:SetClampedToScreen(true)

    local border = b:CreateTexture(nil, "BACKGROUND")
    border:SetSize(54, 54)
    border:SetPoint("CENTER", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture("Interface\\AddOns\\AddonDebugBoard\\Media\\icon")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    b.badge = b:CreateTexture(nil, "OVERLAY")
    b.badge:SetSize(8, 8)
    b.badge:SetPoint("TOPRIGHT", 4, -2)
    b.badge:SetColorTexture(1, 0.25, 0.2, 1)
    b.badge:Hide()

    b:SetScript("OnClick", function(_, button) HandleIconClick(button) end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("自建插件中控台 (AddonDebugBoard)", 0.2, 1, 0.6)
        GameTooltip:AddLine("左键：打开调试中控台", 1, 1, 1)
        GameTooltip:AddLine("右键：一键发送完整日志到 BugSack", 1, 0.85, 0.2)
        GameTooltip:AddLine("Shift + 右键：打开设置", 0.75, 0.75, 0.75)
        if DB and (DB.newErrors or 0) > 0 then
            GameTooltip:AddLine(string.format("有 %d 条新错误待查看", DB.newErrors), 1, 0.4, 0.4)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function(self)
            local mx, my = Minimap:GetCenter()
            local scale = Minimap:GetEffectiveScale()
            local cx, cy = GetCursorPosition()
            cx, cy = cx / scale, cy / scale
            local angle = math.deg(Atan2(cy - my, cx - mx))
            if DB then DB.minimapAngle = angle end
            PlaceMinimapButton()
        end)
    end)
    b:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        PlaceMinimapButton()
    end)

    if Minimap.HookScript then
        Minimap:HookScript("OnShow", function() PlaceMinimapButton() end)
        Minimap:HookScript("OnHide", function() PlaceMinimapButton() end)
    end

    minimapBtn = b
    PlaceMinimapButton()
    UpdateBadge()
end

local ldbIconObj
local function SetupLDBIcon()
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    if type(LibStub) ~= "table" and type(LibStub) ~= "function" then return false end
    local ldb = LibStub("LibDataBroker-1.1", true)
    local ldbicon = LibStub("LibDBIcon-1.0", true)
    if not (ldb and ldbicon) then return false end
    if type(DB.minimap) ~= "table" then DB.minimap = { hide = false, minimapPos = DEFAULT_ANGLE, lock = false } end
    if DB.minimap.hide == nil then DB.minimap.hide = false end
    if not ldbIconObj then
        local existing = ldb.GetDataObjectByName and ldb:GetDataObjectByName("AddonDebugBoard")
        if existing then
            ldbIconObj = existing
        else
            local ok, o = pcall(function()
                return ldb:NewDataObject("AddonDebugBoard", {
                    type = "launcher",
                    label = "自建插件中控台",
                    icon = "Interface\\AddOns\\AddonDebugBoard\\Media\\icon",
                    OnClick = function(_, button) HandleIconClick(button) end,
                    OnTooltipShow = function(tt)
                        if not tt then return end
                        tt:AddLine("自建插件中控台 (AddonDebugBoard)", 0.2, 1, 0.6)
                        tt:AddLine("左键：打开调试中控台", 1, 1, 1)
                        tt:AddLine("右键：一键发送完整日志到 BugSack", 1, 0.85, 0.2)
                        tt:AddLine("Shift + 右键：打开设置", 0.75, 0.75, 0.75)
                        if DB and (DB.newErrors or 0) > 0 then
                            tt:AddLine(string.format("有 %d 条新错误待查看", DB.newErrors), 1, 0.4, 0.4)
                        end
                    end,
                })
            end)
            if not (ok and o) then return false end
            ldbIconObj = o
        end
    end
    if ldbicon.IsRegistered and ldbicon:IsRegistered("AddonDebugBoard") then
        if not DB.minimap.hide and ldbicon.Show then pcall(ldbicon.Show, ldbicon, "AddonDebugBoard") end
        if ldbicon.Refresh then pcall(ldbicon.Refresh, ldbicon, "AddonDebugBoard", DB.minimap) end
    else
        pcall(ldbicon.Register, ldbicon, "AddonDebugBoard", ldbIconObj, DB.minimap)
        if not DB.minimap.hide and ldbicon.Show then pcall(ldbicon.Show, ldbicon, "AddonDebugBoard") end
    end
    return true
end

local function EnsureButton()
    if SetupLDBIcon() then
        if minimapBtn then minimapBtn:Hide() end
        return true
    end
    CreateMinimapButton()
    return minimapBtn ~= nil
end

-- -------------------------------------------------------------
-- 设置页
-- -------------------------------------------------------------
local optionsPanel

local function RefreshLDBIcon()
    local lib = LibStub and LibStub("LibDBIcon-1.0", true)
    if lib and ldbIconObj then pcall(lib.Refresh, lib, "AddonDebugBoard", DB.minimap) end
end

local function SetupOptionsPanel()
    if optionsPanel then return end
    local p = CreateFrame("Frame", "AddonDebugBoardOptionsPanel")
    p.name = "自建插件中控台"
    p:Hide()

    local bg = p:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.05, 0.07, 0.92)

    local borderT = p:CreateTexture(nil, "BORDER")
    borderT:SetPoint("TOPLEFT", -4, 4)
    borderT:SetPoint("BOTTOMRIGHT", 4, -4)
    borderT:SetColorTexture(0.6, 0.5, 0.25, 0.9)

    local title = p:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("自建插件中控台 · 设置")

    local sub = p:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    sub:SetWidth(540)
    sub:SetWordWrap(true)
    sub:SetJustifyH("LEFT")
    sub:SetText("小地图按钮 + 统一调试中控台。开关修改即时生效并保存。")

    local y = -74
    local refreshers = {}

    local function mkCheck(label, getter, setter, tip)
        local cb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
        cb:SetSize(26, 26)
        cb:SetPoint("TOPLEFT", 16, y)
        local t = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        t:SetPoint("LEFT", cb, "RIGHT", 6, 0)
        t:SetText(label)
        if tip then
            local h = p:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
            h:SetPoint("TOPLEFT", cb, "BOTTOMLEFT", 30, 2)
            h:SetWidth(500)
            h:SetWordWrap(true)
            h:SetJustifyH("LEFT")
            h:SetText(tip)
            y = y - 52
        else
            y = y - 34
        end
        cb:SetScript("OnClick", function(self)
            setter(self:GetChecked() and true or false)
            cb:SetChecked(getter())
        end)
        refreshers[#refreshers + 1] = function() cb:SetChecked(getter()) end
        return cb
    end

    mkCheck("显示小地图按钮", function()
        return not (DB.minimap and DB.minimap.hide)
    end, function(v)
        DB.minimap.hide = not v
        RefreshLDBIcon()
    end, "开启后在小地图或 MBB 图标盒内显示黄色感叹号图标。")

    mkCheck("锁定按钮位置", function()
        return DB.minimap and DB.minimap.lock
    end, function(v)
        DB.minimap.lock = v
        RefreshLDBIcon()
    end, "锁定后无法拖动小地图按钮位置。")

    mkCheck("自建插件报错自动推送到 BugSack", function()
        return DB.toBugSack
    end, function(v)
        DB.toBugSack = v
    end, "开启后自建模块的报错和诊断会同步写入 BugSack 窗口，方便直接复制。")

    mkCheck("全量捕获（自动调试模式）", function()
        return DB.autoMode
    end, function(v)
        AutoMode(v)
    end, "开启后 print、聊天和 Lua 报错全部进入中控台，排查完建议关闭。")

    local angTitle = p:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    angTitle:SetPoint("TOPLEFT", 16, y)
    angTitle:SetText("按钮角度")

    local angValue = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")

    local function setAngle(deg)
        deg = math.floor(deg)
        if deg < 0 then deg = deg + 360 end
        if deg >= 360 then deg = deg - 360 end
        DB.minimapAngle = deg
        if type(DB.minimap) ~= "table" then DB.minimap = { hide = false, minimapPos = deg, lock = false } end
        DB.minimap.minimapPos = deg
        RefreshLDBIcon()
        angValue:SetText(string.format("%d°", deg))
    end

    local bx = 16
    local function place(b, w)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", bx, y - 22)
        bx = bx + w + 6
    end
    local bMinus = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    bMinus:SetSize(30, 22); bMinus:SetText("-"); place(bMinus, 30)
    bMinus:SetScript("OnClick", function() setAngle((DB.minimapAngle or 300) - 15) end)

    local bPlus = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    bPlus:SetSize(30, 22); bPlus:SetText("+"); place(bPlus, 30)
    bPlus:SetScript("OnClick", function() setAngle((DB.minimapAngle or 300) + 15) end)

    local bReset = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    bReset:SetSize(76, 22); bReset:SetText("重置 300°"); place(bReset, 76)
    bReset:SetScript("OnClick", function() setAngle(300) end)

    angValue:SetPoint("LEFT", bReset, "RIGHT", 10, 0)
    y = y - 60

    local openBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    openBtn:SetSize(140, 24)
    openBtn:SetPoint("TOPLEFT", 16, y)
    openBtn:SetText("打开调试中控台")
    openBtn:SetScript("OnClick", function() TogglePanel() end)

    local sendBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    sendBtn:SetSize(160, 24)
    sendBtn:SetPoint("LEFT", openBtn, "RIGHT", 10, 0)
    sendBtn:SetText("发送完整日志到BugSack")
    sendBtn:SetScript("OnClick", function() SendReportToBugSack(true) end)
    y = y - 40

    local note = p:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 16, y)
    note:SetWidth(540)
    note:SetWordWrap(true)
    note:SetJustifyH("LEFT")
    note:SetText("命令：/adb 打开 · /adb send 发日志到 BugSack · /adb check 全量自检 · /adb bs on|off · /adb auto on|off")

    if type(UISpecialFrames) == "table" then
        local found = false
        for i = 1, #UISpecialFrames do
            if UISpecialFrames[i] == "AddonDebugBoardOptionsPanel" then found = true break end
        end
        if not found then table.insert(UISpecialFrames, "AddonDebugBoardOptionsPanel") end
    end

    local closeBtn = CreateFrame("Button", nil, p, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -6, -6)

    local function RefreshOptions()
        for i = 1, #refreshers do refreshers[i]() end
        angValue:SetText(string.format("%d°", math.floor(DB.minimapAngle or 300)))
    end
    p.refresh = RefreshOptions
    p:SetScript("OnShow", RefreshOptions)

    local registered = false
    if type(InterfaceOptions_AddCategory) == "function" then
        local ok = pcall(InterfaceOptions_AddCategory, p)
        if ok then registered = true end
    end
    if not registered and Settings and Settings.RegisterCanvasLayoutCategory then
        local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, p, "自建插件中控台")
        if ok and cat then
            pcall(Settings.RegisterAddOnCategory, cat)
            registered = true
        end
    end

    optionsPanel = p
    p.isRegistered = registered
    if registered then pcall(RefreshOptions) end
end

OpenOptionsPanel = function()
    if not optionsPanel then SetupOptionsPanel() end
    if not optionsPanel then return false end
    optionsPanel:SetParent(UIParent)
    optionsPanel:ClearAllPoints()
    optionsPanel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    optionsPanel:SetSize(600, 460)
    optionsPanel:SetFrameStrata("DIALOG")
    optionsPanel:Show()
    if optionsPanel.refresh then optionsPanel.refresh() end
    return true
end

-- -------------------------------------------------------------
-- 命令
-- -------------------------------------------------------------
SLASH_ADDONDEBUGBOARD1 = "/adb"
SLASH_ADDONDEBUGBOARD2 = "/dbgboard"

function AutoMode(v)
    if not DB then InitDB() end
    if v == nil then v = not DB.autoMode end
    DB.autoMode = v and true or false
    DB.capturePrint = DB.autoMode
    DB.captureAllChat = DB.autoMode
    if DB.autoMode then DB.paused = false end
    if panel and panel:IsShown() then Refresh() end
    return DB.autoMode
end

SlashCmdList["ADDONDEBUGBOARD"] = function(msg)
    if not DB then InitDB() end
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()

    if cmd == "" then
        TogglePanel()
    elseif cmd == "send" or cmd == "push" or cmd == "bugsack" then
        SendReportToBugSack(true)
    elseif cmd == "check" or cmd == "status" then
        local summary = RunFullSelfCheck()
        print("|cff33ff99[中控台]|r " .. summary)
        if panel and panel:IsShown() then Refresh() end
    elseif cmd == "btn" then
        local deg = tonumber(rest)
        if deg then
            DB.minimapAngle = deg
            if type(DB.minimap) == "table" then DB.minimap.minimapPos = deg; DB.minimap.hide = false end
        end
        ldbIconObj = nil
        if minimapBtn then minimapBtn:Hide(); minimapBtn = nil end
        if EnsureButton() then
            local where = ldbIconObj and "小地图 / MBB 图标盒" or "小地图圆周"
            print(string.format("|cff33ff99[中控台]|r 图标已就绪（%s，角度 %s°）",
                where, tostring(math.floor(DB.minimapAngle or 300))))
        else
            print("|cff33ff99[中控台]|r 图标创建失败，请 /reload 后再试")
        end
    elseif cmd == "open" then
        CreatePanel()
        panel:Show()
        Refresh()
    elseif cmd == "clear" then
        DB.errors, DB.output, DB.newErrors = {}, {}, 0
        if UpdateBadge then UpdateBadge() end
        if panel and panel:IsShown() then Refresh() end
        print("|cff33ff99[中控台]|r 日志已清空")
    elseif cmd == "auto" then
        local v = (rest or ""):lower()
        local on
        if v == "on" then on = true
        elseif v == "off" then on = false
        else on = not DB.autoMode end
        AutoMode(on)
        print("|cff33ff99[中控台]|r " .. (on
            and "自动调试已开：print 与聊天全量记录，复现完记得 /adb auto off"
            or "已回手动模式：只记错误和 /adb log"))
    elseif cmd == "chat" then
        local v = (rest or ""):lower()
        if v == "on" then DB.captureAllChat = true
        elseif v == "off" then DB.captureAllChat = false
        else DB.captureAllChat = not DB.captureAllChat end
        print("|cff33ff99[中控台]|r 全量聊天采集：" .. (DB.captureAllChat and "开" or "关"))
        if panel and panel:IsShown() then Refresh() end
    elseif cmd == "print" then
        local v = (rest or ""):lower()
        if v == "on" then DB.capturePrint = true
        elseif v == "off" then DB.capturePrint = false
        else DB.capturePrint = not DB.capturePrint end
        print("|cff33ff99[中控台]|r print 采集：" .. (DB.capturePrint and "开" or "关"))
    elseif cmd == "log" then
        if rest and rest ~= "" then
            Push("output", MAX_OUTPUT, WithTrace("[手动] " .. rest, 3, TRACE_LEN), MAX_ERR_LEN)
            print("|cff33ff99[中控台]|r 已记录")
        else
            print("用法：/adb log 要记录的文字")
        end
    elseif cmd == "cfg" then
        OpenOptionsPanel()
    elseif cmd == "bs" then
        if rest == "on" then DB.toBugSack = true
        elseif rest == "off" then DB.toBugSack = false
        else DB.toBugSack = not DB.toBugSack end
        print("|cff33ff99[中控台]|r 自建插件 → BugSack 自动推送：" .. (DB.toBugSack and "开" or "关"))
    elseif cmd == "report" then
        CreatePanel()
        panel:Show()
        SelectTab(#TAB_NAMES)
        editBox:SetFocus()
        if editBox.HighlightText then editBox:HighlightText() end
        print("|cff33ff99[中控台]|r 报告已生成并全选，Cmd+C 复制；或直接 /adb send 发到 BugSack")
    else
        print("|cff33ff99[中控台]|r /adb 打开 · /adb send 发完整日志到 BugSack · /adb check 全量自检 · /adb auto on|off · /adb bs on|off · /adb cfg 设置 · /adb clear 清空")
    end
end

-- -------------------------------------------------------------
-- 启动
-- -------------------------------------------------------------
local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "ADDON_LOADED")
pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
pcall(ev.RegisterEvent, ev, "ADDON_LOAD_FAILED")
ev:SetScript("OnEvent", function(_, event, arg, arg2)
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    if event == "ADDON_LOADED" then
        if arg == ADDON then
            InitDB()
            InstallHooks()
            EnsureButton()
            SetupOptionsPanel()
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        InitDB()
        InstallHooks()
        local kind = arg and "登录" or (arg2 and "重载" or "切换区域")
        Push("output", MAX_OUTPUT, string.format("----- 会话开始（%s）-----", kind), MAX_OUT_LEN)
        EnsureButton()
        SetupOptionsPanel()
        if C_Timer and C_Timer.After then C_Timer.After(0.3, EnsureButton) end
        if panel and panel:IsShown() then Refresh() end
    elseif event == "ADDON_LOAD_FAILED" then
        Push("errors", MAX_ERRORS, string.format("ADDON_LOAD_FAILED：%s —— %s", tostring(arg), tostring(arg2)), MAX_ERR_LEN)
    elseif event == "PLAYER_LOGIN" then
        InitDB()
        InstallHooks()
        EnsureButton()
        SetupOptionsPanel()
        if C_Timer and C_Timer.After then C_Timer.After(0.3, EnsureButton) end
        if panel and panel:IsShown() then Refresh() end
    end
end)

-- 供其它自建模块在 pcall 失败时上报：AddonDebugBoardLog("模块名", err)
_G.AddonDebugBoardLog = function(tag, msg, trace)
    if not DB then pcall(InitDB) end
    if not DB then return end
    local text = string.format("[%s] %s", tostring(tag or "Log"), tostring(msg))
    if not text:find("stack traceback", 1, true) then
        local tb = trace and tostring(trace) or Trace(3)
        if tb and tb ~= "" then text = text .. "\n" .. tb:sub(1, TRACE_LEN) end
    end
    pcall(Push, "output", MAX_OUTPUT, text, MAX_ERR_LEN)
    if DB.toBugSack then pcall(ToBugSack, text) end
end
