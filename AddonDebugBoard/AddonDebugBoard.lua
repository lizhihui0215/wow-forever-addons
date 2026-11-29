local ADDON = ...

-- =============================================================
-- 自建插件中控台 & 问题追踪面板 (AddonDebugBoard 1.2.0)
-- 专注管理与跟踪自建插件的运行状态、报错堆栈与诊断输出
-- 小地图按钮：左键打开 · 右键一键发自建报告到 BugSack · 中键全量自检 · Shift+右键设置
-- 只读采集，不改动任何第三方原文件
-- =============================================================

local MAX_ERRORS, MAX_OUTPUT = 80, 120
local MAX_ERR_LEN, MAX_OUT_LEN = 2600, 360
local TRACE_LEN = 1100

local DB, sessionDB
local panel, scrollFrame, editBox, statusText, tabButtons, filterBtn
local currentTab = 1
local pendingRefresh
local minimapBtn, ldbIconObj, ldbBadge

local UpdateBadge, Refresh, UpdateTabs, scheduleRefresh, SyncBugGrabber, SendReportToBugSack, RunFullSelfCheck
local CreatePanel, AutoMode, reportOverride

-- -------------------------------------------------------------
-- 自建模块、快捷命令与依赖清单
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
    "QuestieMobFocus",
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

local ALL_OWN = {}
local OWN_SET = {}
for _, n in ipairs(FEATURE_MODULES) do ALL_OWN[#ALL_OWN + 1] = n; OWN_SET[n] = true end
for _, n in ipairs(LOCALE_MODULES)  do ALL_OWN[#ALL_OWN + 1] = n; OWN_SET[n] = true end

local MODULE_CMDS = {
    ["AddonDebugBoard"]     = "/adb",
    ["SharpieSpecArrows"]   = "/sgjarrows",
    ["SharpieOffspecToast"] = "/sot",
    ["SharpieLevelWeights"] = "/sgjw",
    ["EA2GIBridge"]         = "/eagib",
    ["GI_BaganatorCompat"]  = "/gibc",
    ["AHProfitExport"]      = "/ahprofit",
    ["QuestieMobFocus"]     = "/qmf",
}

local DEPS = {
    ["AHProfitExport"]      = { "EasyAuction" },
    ["QuestieMobFocus"]     = { "Questie" },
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
    "Questie", "!BugGrabber", "BugSack",
}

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
    if sessionDB ~= DB then
        sessionDB = DB
        DB.session = (tonumber(DB.session) or 0) + 1
        DB.newErrors = 0
    end
    if type(DB.errors) ~= "table" then DB.errors = {} end
    if type(DB.output) ~= "table" then DB.output = {} end
    if DB.paused == nil then DB.paused = false end
    if DB.captureAllChat == nil then DB.captureAllChat = false end
    if DB.capturePrint == nil then DB.capturePrint = false end
    if DB.autoMode == nil then DB.autoMode = false end
    if DB.newErrors == nil then DB.newErrors = 0 end
    if DB.minimapAngle == nil then DB.minimapAngle = 300 end
    if DB.toBugSack == nil then DB.toBugSack = true end
    if DB.onlyOwnErrors == nil then DB.onlyOwnErrors = true end
    if DB.currentSessionOnly == nil then DB.currentSessionOnly = true end
    if type(DB.minimap) ~= "table" then
        DB.minimap = { hide = false, minimapPos = DB.minimapAngle, lock = false }
    end
    if DB.minimap.hide == nil then DB.minimap.hide = false end
end

InitDB()

-- -------------------------------------------------------------
-- 归属识别（优先扫描整段报错与堆栈，精准归因到自建模块）
-- -------------------------------------------------------------
local function ClassifyError(text)
    local s = tostring(text or ""):gsub("\\", "/")
    local firstAddon
    for name in s:gmatch('AddOns/([^/\n\r%]"<>]+)/') do
        if OWN_SET[name] then return name, true end
        firstAddon = firstAddon or name
    end
    for name in s:gmatch("AddOns/([%w_%.!%-]+)%.lua") do
        if OWN_SET[name] then return name, true end
        firstAddon = firstAddon or name
    end
    for _, name in ipairs(ALL_OWN) do
        if s:find("[" .. name .. "]", 1, true) or s:find("'" .. name .. "'", 1, true) then return name, true end
    end
    return firstAddon or "Unknown", false
end

local function TagOf(text)
    if text:find("-----", 1, true) == 1 then return "会话" end
    local m = text:match("%[([^%]]+)%]")
    if m and #m <= 32 then return m end
    return "(无标记)"
end

local function ErrorSignature(src, text)
    local firstLine = tostring(text or ""):match("^([^\n]+)") or ""
    firstLine = firstLine:gsub("^%[BugGrabber%]%s*", "")
    return tostring(src) .. "|" .. firstLine:sub(1, 160)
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

local function GetOwnErrorStats(includeHistory)
    local ownTotal, thirdTotal = 0, 0
    local byMod = {}
    local list = (DB and DB.errors) or {}
    for i = 1, #list do
        local e = list[i]
        if includeHistory or e.session == DB.session then
            local cnt = e.count or 1
            local src, isOwn = e.src, e.isOwn
            if isOwn == nil then
                src, isOwn = ClassifyError(e.text)
                e.src, e.isOwn = src, isOwn
            end
            if isOwn then
                ownTotal = ownTotal + cnt
                byMod[src] = (byMod[src] or 0) + cnt
            else
                thirdTotal = thirdTotal + cnt
            end
        end
    end
    return ownTotal, thirdTotal, byMod
end

local function Push(key, cap, text, maxLen, skipBugSack, occurrences, historical)
    if not DB or DB.paused then return end
    local list = DB[key]
    if type(list) ~= "table" then list = {}; DB[key] = list end
    local truncated = Trunc(text, maxLen)

    if key == "errors" then
        occurrences = occurrences or 1
        local session = not historical and DB.session or nil
        local src, isOwn = ClassifyError(truncated)
        local sig = ErrorSignature(src, truncated)
        -- 相同报错自动合并计数，防止刷屏挤爆队列
        for i = #list, 1, -1 do
            local prev = list[i]
            if prev.sig == sig and (prev.session == session or historical) then
                if historical then return end
                prev.count = (prev.count or 1) + occurrences
                prev.t = Now()
                prev.isOwn = isOwn
                prev.src = src
                if i < #list then
                    table.remove(list, i)
                    list[#list + 1] = prev
                end
                if isOwn then
                    DB.newErrors = (DB.newErrors or 0) + occurrences
                    if UpdateBadge then UpdateBadge() end
                end
                if scheduleRefresh then scheduleRefresh() end
                return
            end
        end
        local entry = {
            t = Now(),
            text = truncated,
            src = src,
            isOwn = isOwn,
            sig = sig,
            count = occurrences,
            session = session,
        }
        list[#list + 1] = entry
        while #list > cap do table.remove(list, 1) end
        if isOwn and not historical then
            DB.newErrors = (DB.newErrors or 0) + occurrences
            if not skipBugSack then ToBugSack(entry.text) end
            if UpdateBadge then UpdateBadge() end
        end
    else
        local entry = { t = Now(), text = truncated, tag = TagOf(truncated) }
        list[#list + 1] = entry
        while #list > cap do table.remove(list, 1) end
    end

    if scheduleRefresh then scheduleRefresh() end
end

-- -------------------------------------------------------------
-- 采集：Lua 报错 + 自建模块的聊天输出
-- -------------------------------------------------------------
local CAPTURE_TAGS = {
    "副天赋提示", "Sharpie", "MyCN", "EA_ShiftTotal", "EA2GIBridge",
    "AHProfit", "GI_Baganator", "SGJ", "DebugBoard", "中控", "[adb", "FDJ",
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

local function AssemblePrint(...)
    local parts = {}
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if issecretvalue and issecretvalue(value) then return end
        if value ~= nil then parts[#parts + 1] = tostring(value) end
    end
    return table.concat(parts, " ")
end

local function CapturePrint(...)
    if not DB or DB.paused or not (DB.autoMode or DB.capturePrint) then return end
    local ok, text = pcall(AssemblePrint, ...)
    if ok and text and text ~= "" and not text:find("[中控台]", 1, true) and not text:find("[DebugBoard]", 1, true) then
        pcall(Push, "output", MAX_OUTPUT, text, MAX_OUT_LEN)
    end
end

local function CaptureChat(_, msg)
    if not DB or DB.paused or (issecretvalue and issecretvalue(msg)) then return end
    if type(msg) == "string" and ShouldCapture(msg) then
        pcall(Push, "output", MAX_OUTPUT, msg, MAX_OUT_LEN)
    end
end

local printHooked, chatHooked
local function InstallOutputHooks()
    if type(hooksecurefunc) ~= "function" then return end
    if not printHooked and (DB.autoMode or DB.capturePrint) and type(_G.print) == "function" then
        local ok, err = pcall(hooksecurefunc, "print", CapturePrint)
        printHooked = ok
        if not ok then Push("output", MAX_OUTPUT, "[AddonDebugBoard] " .. tostring(err), MAX_OUT_LEN) end
    end
    if not chatHooked and (DB.autoMode or DB.captureAllChat) then
        local frame = _G.DEFAULT_CHAT_FRAME
        if frame and type(frame.AddMessage) == "function" then
            local ok, err = pcall(hooksecurefunc, frame, "AddMessage", CaptureChat)
            chatHooked = ok
            if not ok then Push("output", MAX_OUTPUT, "[AddonDebugBoard] " .. tostring(err), MAX_OUT_LEN) end
        end
    end
end

local hooksInstalled = false
local bugSyncPending = false
local function SyncPendingErrors()
    bugSyncPending = false
    SyncBugGrabber()
end

local function OnBugGrabbed()
    if bugSyncPending then return end
    bugSyncPending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0.25, SyncPendingErrors)
    else
        SyncPendingErrors()
    end
end

local function InstallHooks()
    InstallOutputHooks()
    if hooksInstalled then return end
    hooksInstalled = true

    if _G.BugGrabber and EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "BugGrabber.BugGrabbed", OnBugGrabbed, {})
    else
        local old = geterrorhandler and geterrorhandler()
        if type(old) == "function" then
            pcall(seterrorhandler, function(err)
                pcall(function()
                    local msg = WithTrace(err, 2, TRACE_LEN)
                    Push("errors", MAX_ERRORS, msg, MAX_ERR_LEN, true)
                end)
                return old(err)
            end)
        end
    end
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

local function GetOwnHealthSummary()
    local loaded, missing = 0, {}
    for i = 1, #ALL_OWN do
        local name = ALL_OWN[i]
        if AddonLoaded(name) then
            loaded = loaded + 1
        else
            missing[#missing + 1] = name
        end
    end
    return loaded, #ALL_OWN, missing
end

local function DepText(name)
    local deps = DEPS[name]
    if not deps then return "" end
    local parts = {}
    for i = 1, #deps do
        local d = deps[i]
        parts[#parts + 1] = d .. (AddonLoaded(d) and "(OK)" or "(缺)")
    end
    return "  依赖:" .. table.concat(parts, "/")
end

local function AppendModuleGroup(L, title, list, errByMod)
    L[#L + 1] = title
    for i = 1, #list do
        local name = list[i]
        local loaded = AddonLoaded(name)
        local exists = loaded or AddonExists(name)
        local mark = loaded and "[OK]" or (exists and "[--]" or "[缺]")
        local state = loaded and "" or (exists and "（未加载）" or "（缺失）")
        local ver = AddonVersion(name) or "-"
        local cmd = MODULE_CMDS[name] and ("  命令:" .. MODULE_CMDS[name]) or ""
        local ec = errByMod and errByMod[name] or 0
        local errTag = ec > 0 and string.format("  [!报错×%d]", ec) or ""
        L[#L + 1] = string.format("  %s %s %s%s%s%s%s", mark, name, ver, state, errTag, cmd, DepText(name))
    end
end

local function ModuleLines()
    local _, _, errByMod = GetOwnErrorStats()
    local L = {}
    AppendModuleGroup(L, ("【功能增强与桥接（%d）】"):format(#FEATURE_MODULES), FEATURE_MODULES, errByMod)
    L[#L + 1] = ""
    AppendModuleGroup(L, "【独立汉化套件（12）】", LOCALE_MODULES, errByMod)
    L[#L + 1] = ""
    L[#L + 1] = "【第三方基座与报错组件】"
    for i = 1, #THIRD_PARTY do
        local name = THIRD_PARTY[i]
        local loaded = AddonLoaded(name)
        local exists = loaded or AddonExists(name)
        local mark = loaded and "[OK]" or (exists and "[--]" or "[缺]")
        L[#L + 1] = string.format("  %s %s %s", mark, name, AddonVersion(name) or "-")
    end
    return L
end

local function EnvLines()
    local L = {}
    local loadedOwn, totalOwn, missingOwn = GetOwnHealthSummary()
    local ownErrs, thirdErrs = GetOwnErrorStats()
    L[#L + 1] = string.format("自建健康度：%d/%d 已加载%s · 自建报错 %d 条（第三方 %d 条已%s）",
        loadedOwn, totalOwn,
        #missingOwn > 0 and ("（未加载：" .. table.concat(missingOwn, ", ") .. "）") or "",
        ownErrs, thirdErrs,
        (DB and DB.onlyOwnErrors) and "折叠" or "展开")
    L[#L + 1] = string.format("BugSack 联动：自建报错自动推送=%s · BugSack=%s · !BugGrabber=%s",
        (DB and DB.toBugSack) and "开" or "关",
        AddonLoaded("BugSack") and "已加载" or "未加载",
        AddonLoaded("!BugGrabber") and "已加载" or "未加载")

    local ok, version, build, _, toc = pcall(GetBuildInfo)
    L[#L + 1] = string.format("客户端：%s（build %s，接口 %s，语言 %s）",
        tostring(ok and version or "?"), tostring(build or "?"), tostring(toc or "?"),
        tostring(GetLocale and GetLocale() or "?"))

    local name = UnitName("player") or "?"
    local classLoc, classTok = UnitClass("player")
    local level = UnitLevel("player")
    local realm = (GetRealmName and GetRealmName()) or ""
    if realm == "" then realm = "forever" end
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

    local scale = (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
    L[#L + 1] = string.format("界面缩放：%.2f · 分辨率：%s x %s",
        scale, tostring((UIParent and UIParent.GetWidth and math.floor(UIParent:GetWidth())) or "?"),
        tostring((UIParent and UIParent.GetHeight and math.floor(UIParent:GetHeight())) or "?"))

    if getgcinfo then
        local okM, kb = pcall(getgcinfo)
        if okM and kb then
            L[#L + 1] = string.format("Lua 内存：%.1f MB", kb / 1024)
        end
    end

    L[#L + 1] = "统计时间：" .. (date and date("%Y-%m-%d %H:%M:%S") or "?")
    L[#L + 1] = string.format("过滤范围：%s · 会话同步：%s · 采集：%s",
        (DB and DB.onlyOwnErrors) and "仅自建模块" or "全部插件",
        (DB and DB.currentSessionOnly) and "仅本次会话" or "含历史",
        (DB and DB.autoMode) and "自动调试（print+聊天全量）" or "手动（报错+/adb log）")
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

local function FilteredErrorList(onlyOwn, sessionOnly)
    if sessionOnly == nil then sessionOnly = DB.currentSessionOnly end
    local out = {}
    local list = (DB and DB.errors) or {}
    for i = 1, #list do
        local e = list[i]
        if e.isOwn == nil then
            e.src, e.isOwn = ClassifyError(e.text)
        end
        if (not sessionOnly or e.session == DB.session) and (not onlyOwn or e.isOwn) then
            out[#out + 1] = e
        end
    end
    return out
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
    L[#L + 1] = string.format("%s %d 种（上限 %d，%s分组；列最近 %d 种）",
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
        local sum = 0
        for i = 1, #g do sum = sum + (g[i].count or 1) end
        local tag = OWN_SET[key] and "自建" or "第三方"
        L[#L + 1] = string.format("【%s | %s】%d 种（共 %d 次）", key, tag, #g, sum)
        for i = #g, 1, -1 do
            local cnt = g[i].count or 1
            local mul = cnt > 1 and string.format(" (x%d)", cnt) or ""
            L[#L + 1] = string.format("  [%s]%s %s", tostring(g[i].t or "?"), mul, tostring(g[i].text or ""))
        end
        L[#L + 1] = ""
    end
    if hidden > 0 then
        L[#L + 1] = string.format("…更早有 %d 种未展开（可点「清空记录」后重新复现）", hidden)
    end
    return table.concat(L, "\n")
end

local function RenderErrors()
    local onlyOwn = DB and DB.onlyOwnErrors
    local list = FilteredErrorList(onlyOwn)
    local ownTotal, thirdTotal = GetOwnErrorStats(not DB.currentSessionOnly)
    local title = onlyOwn and "自建插件报错" or "全部插件报错"
    local empty = onlyOwn
        and string.format("[正常] 当前没有任何自建插件报错！（已过滤 %d 条第三方插件报错，可点下方「范围: 仅自建」切换）", thirdTotal)
        or "[正常] 当前没有任何报错记录。"
    return RenderRecentGrouped(list, "src", 15, title, MAX_ERRORS, "按精准归因模块", empty, {
        "所有涉及自建模块的报错（包括调用 AceConfig / EasyAuction 内部抛出的堆栈）都会自动归类到对应自建模块。",
        "遇到问题直接右键小地图图标，或点下方「发到 BugSack」，整段复制粘贴给开发即可。",
    })
end

local function RenderOutputs()
    return RenderRecentGrouped(DB and DB.output, "tag", 30, "自建诊断输出", MAX_OUTPUT, "按模块标记",
        "暂无诊断输出。",
        {
            "自建模块通过 AddonDebugBoardLog 上报的异常与全量自检结果会自动进入这里。",
            "如需抓取偶发问题，点「自动捕获」临时记录 print 与聊天，复现后再关闭。",
        })
end

local function RenderModules()
    local loadedOwn, totalOwn = GetOwnHealthSummary()
    local ownTotal = GetOwnErrorStats()
    local L = {}
    L[#L + 1] = string.format("自建模块总览：%d/%d 已加载 · 当前自建报错 %d 次   （[OK]已加载 [--]未加载 [缺]缺失）",
        loadedOwn, totalOwn, ownTotal)
    L[#L + 1] = "提示：输入 /adb enableall 可一键勾选启用全部自建模块（需 /reload 生效）"
    L[#L + 1] = string.rep("-", 56)
    local lines = ModuleLines()
    for i = 1, #lines do L[#L + 1] = lines[i] end
    return table.concat(L, "\n")
end

local function RenderEnv()
    return table.concat(EnvLines(), "\n")
end

local AUDIT_FINDINGS = {
    "升级保留 · 全部自建插件位于 AddOns 一级独立目录。EasyAuction 总价提示已迁出主插件目录。第三方升级后，重新加载界面并检查下方接口与当前版本。",
    "Questie 兼容 · 找怪读取内部追踪行与刷怪数据。升级后复查任务行复用、目标完成和战斗后恢复；接口缺少时停用挂接，数据结构变化时可能无法定位。",
    "主插件影响 · 三系箭头的背包与掷骰接管可在会话内关闭。练级权重、拍卖价桶和部分汉化调整主插件的内存行为，适配主插件新版时需复查。",
    "帧耗时 · /ahprofit 在已验证的 EasyAuction 版本分批分析配方和读取市场。其他版本沿用主插件排名。报告记录最近一次导出的路径和帧耗时。",
    "后台刷新 · 组队汉化关闭界面或进入战斗时停止活跃刷新，保留低频发现延迟加载的窗口。Questie 找怪按事件刷新。",
    "调试 · 报告包含本次会话自建与第三方异常。用插件版本、出错时的操作和调用堆栈一起定位，帧率和耗时为当前会话观测值。",
}

local function AddCompatibilityCheck(lines, addonName, label, valid)
    local status = "未加载"
    if AddonLoaded(addonName) then status = valid and "接口存在" or "接口缺失，需复查" end
    lines[#lines + 1] = ("  %s %s · %s · %s"):format(addonName, AddonVersion(addonName) or "—", label, status)
end

local function AddCompatibilityChecks(lines)
    lines[#lines + 1] = "【第三方升级兼容检查】"
    local ea = _G.EasyAuctionAPI
    AddCompatibilityCheck(lines, "EasyAuction", "行情 API",
        type(ea) == "table" and type(ea.GetRecord) == "function" and type(ea.GetLatest) == "function")
    local gi = _G.GearInsightForever
    local prices = gi and gi.Prices
    AddCompatibilityCheck(lines, "GearInsight_Forever", "扫描价与背包接口",
        type(prices) == "table" and type(prices.SetScan) == "function"
        and type(gi.BagButtons) == "table" and type(gi.BagButtons.Attach) == "function")
    local baganator = _G.Baganator and _G.Baganator.API
    AddCompatibilityCheck(lines, "Baganator", "角标注册接口",
        type(baganator) == "table" and type(baganator.RegisterCornerWidget) == "function")
    local sharpie = _G.MSC
    AddCompatibilityCheck(lines, "SharpiesGearJudge", "装备评分与副天赋接口",
        type(sharpie) == "table" and type(sharpie.EvaluateUpgrade) == "function"
        and type(sharpie.WithSpecGroup) == "function")
    lines[#lines + 1] = "  接口存在仅代表通过加载检查，功能兼容还需实际操作。"
    lines[#lines + 1] = ""
end

local function AddMapDiagnostics(lines)
    if not AddonLoaded("OpenMap") then return end
    local map = _G.WorldMapFrame
    local maximized = "未读取"
    if map and map.IsMaximized then
        local ok, value = pcall(map.IsMaximized, map)
        if ok then maximized = value and "最大化" or "窗口模式" end
    end
    lines[#lines + 1] = "【OpenMap 窗口诊断】"
    lines[#lines + 1] = ("地图模式 %s · 战斗锁定 %s · BlizzMove %s"):format(maximized,
        InCombatLockdown and InCombatLockdown() and "是" or "否", AddonLoaded("BlizzMove") and "已加载" or "未加载")
    local lea = AddonLoaded("Leatrix_Maps") and _G.LeaMapsDB
    if type(lea) == "table" then
        lines[#lines + 1] = ("Leatrix Maps · 解锁地图 %s · 允许拖动 %s · 简易框体 %s · 缩放 %s"):format(
            tostring(lea.UnlockMap or "?"), tostring(lea.EnableMovement or "?"),
            tostring(lea.SimpleMapFrame or "?"), tostring(lea.ScaleWorldMap or "?"))
        if lea.UnlockMap == "On" or lea.SimpleMapFrame == "On" or lea.ScaleWorldMap == "On" then
            lines[#lines + 1] = "如由 OpenMap 移动窗口，可在 /ltm 关闭解锁地图框体、简易地图框体和地图缩放，重载后在窗口模式下拖标题栏。"
        end
    end
    lines[#lines + 1] = ""
end

local function AddAuditDetails(lines)
    lines[#lines + 1] = "【维护审查与改进】"
    for _, finding in ipairs(AUDIT_FINDINGS) do lines[#lines + 1] = finding end
    lines[#lines + 1] = ""
    AddCompatibilityChecks(lines)
    lines[#lines + 1] = "【当前会话性能快照】"
    local fps = GetFramerate and GetFramerate()
    if type(fps) == "number" then lines[#lines + 1] = ("当前帧率 %.1f FPS"):format(fps) end
    local metrics = Enum and Enum.AddOnProfilerMetric
    local getMetric = C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric
    local function metric(name, key)
        if not getMetric or not metrics or metrics[key] == nil then return nil end
        local ok, value = pcall(getMetric, name, metrics[key])
        return ok and type(value) == "number" and value or nil
    end
    local function ms(value)
        return value and ("%.3f ms"):format(value) or "—"
    end
    local available = false
    for _, name in ipairs(ALL_OWN) do
        if AddonLoaded(name) then
            local average, peak = metric(name, "RecentAverageTime"), metric(name, "PeakTime")
            if average or peak then
                available = true
                lines[#lines + 1] = ("  %s · 近期均值 %s · 峰值 %s"):format(name, ms(average), ms(peak))
            end
        end
    end
    if not available then lines[#lines + 1] = "当前客户端未返回插件耗时数据。" end
    if type(_G.QuestieMobFocusStatus) == "function" then
        local ok, status = pcall(_G.QuestieMobFocusStatus)
        lines[#lines + 1] = "Questie 找怪 · " .. (ok and tostring(status) or "状态读取失败")
    end
    if type(_G.AHProfitExportStatus) == "function" then
        local ok, status = pcall(_G.AHProfitExportStatus)
        lines[#lines + 1] = "拍卖导出 · " .. (ok and tostring(status) or "状态读取失败")
    end
    lines[#lines + 1] = ""
    AddMapDiagnostics(lines)
end

local function RenderReport(audit)
    local onlyOwn = not audit and DB.onlyOwnErrors
    local errList = FilteredErrorList(onlyOwn, audit and true or nil)
    local ownTotal, thirdTotal, byMod = GetOwnErrorStats(not audit and not DB.currentSessionOnly)
    local loadedOwn, totalOwn = GetOwnHealthSummary()

    local L = {}
    L[#L + 1] = audit and "=== WoW Forever 插件维护审查与调试报告 ==="
        or "=== WoW Forever 自建插件中控台调试报告 ==="
    L[#L + 1] = string.format("【摘要】自建模块 %d/%d · 自建报错 %d 次 · 第三方报错 %d 次（%s）",
        loadedOwn, totalOwn, ownTotal, thirdTotal,
        audit and "本次会话 · 含第三方" or (onlyOwn and "报告仅含自建报错" or "报告含全部报错"))
    if ownTotal > 0 then
        local parts = {}
        for mod, cnt in pairs(byMod) do
            parts[#parts + 1] = string.format("%s×%d", mod, cnt)
        end
        table.sort(parts)
        L[#L + 1] = "【异常模块】" .. table.concat(parts, "、")
    end
    L[#L + 1] = ""
    L[#L + 1] = "【环境】"
    local env = EnvLines()
    for i = 1, #env do L[#L + 1] = env[i] end
    L[#L + 1] = ""
    L[#L + 1] = ("【自建模块（%d）与基座】"):format(#ALL_OWN)
    local mods = ModuleLines()
    for i = 1, #mods do L[#L + 1] = mods[i] end
    L[#L + 1] = ""
    if audit then AddAuditDetails(L) end
    L[#L + 1] = RenderRecentGrouped(errList, "src", 12,
        onlyOwn and "自建报错" or "全部报错", MAX_ERRORS, "按归因模块", "（无符合条件的报错）")
    L[#L + 1] = ""
    L[#L + 1] = RenderRecentGrouped(DB and DB.output, "tag", 20, "自建诊断输出", MAX_OUTPUT, "按模块标记", "（无）")
    L[#L + 1] = ""
    L[#L + 1] = "=== 报告结束，整段复制发给开发即可 ==="
    return table.concat(L, "\n")
end

local RENDERERS = { RenderErrors, RenderOutputs, RenderModules, RenderEnv, function()
    return reportOverride or RenderReport()
end }
local TAB_NAMES = { "自建报错", "诊断输出", "模块管理", "运行环境", "完整报告" }

-- -------------------------------------------------------------
-- BugGrabber 增量同步（默认仅同步本次会话，避免旧版本历史报错干扰）
-- -------------------------------------------------------------
local bugCounts = setmetatable({}, { __mode = "k" })
local historicalImported = setmetatable({}, { __mode = "k" })

local function BugCount(entry)
    return tonumber(entry.counter) or 1
end

local function ClearRecords()
    DB.errors, DB.output, DB.newErrors = {}, {}, 0
    local sv = _G.BugGrabberDB
    if type(sv) == "table" and type(sv.errors) == "table" then
        for _, entry in ipairs(sv.errors) do
            if type(entry) == "table" then
                bugCounts[entry] = BugCount(entry)
                historicalImported[entry] = true
            end
        end
    end
    if UpdateBadge then UpdateBadge() end
end

SyncBugGrabber = function()
    local sv = _G.BugGrabberDB
    if type(sv) ~= "table" or type(sv.errors) ~= "table" or not DB then return 0 end
    local curSession = sv.session
    local added = 0
    for _, e in ipairs(sv.errors) do
        if type(e) == "table" then
            local count = BugCount(e)
            local previous = bugCounts[e] or 0
            bugCounts[e] = count
            local historical = curSession and e.session ~= curSession
            if (not historical and count > previous)
                or (historical and not DB.currentSessionOnly and not historicalImported[e]) then
                if historical then historicalImported[e] = true end
                local msg = e.message or e.err or e.text
                if type(msg) == "string" and msg ~= "" and not msg:find("【自建插件", 1, true) then
                    local body = msg
                    if type(e.stack) == "string" and e.stack ~= ""
                       and not body:find("stack traceback", 1, true) then
                        body = body .. "\n" .. e.stack
                    end
                    Push("errors", MAX_ERRORS, "[BugGrabber] " .. body, MAX_ERR_LEN, true,
                        historical and count or count - previous, historical)
                    added = added + 1
                end
            end
        end
    end
    return added
end

-- 一键自检：检查自建模块、关键注入点及本次会话自建报错数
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
    local ownErrs, thirdErrs = GetOwnErrorStats()

    local sgjOk = _G.SharpiesGearJudge and type(_G.SharpiesGearJudge.L) == "table" and _G.SharpiesGearJudge.L["Crit"] or "未就绪"
    local fdjOk = _G.ForeverDungeonJournal_NS and _G.ForeverDungeonJournal_NS.ContentLocales and _G.ForeverDungeonJournal_NS.ContentLocales.zhCN and "已注入" or "未就绪"
    local api = _G.EasyAuctionAPI
    local ok, ready = pcall(api and api.IsReady)
    local eaOk = ok and ready and "就绪" or "未就绪"
    local giOk = (_G.GearInsightForever and _G.GearInsightForever.Prices) and "就绪" or "未就绪"

    local summary = string.format(
        "[中控自检] 功能 %d/%d · 汉化 %d/%d · 自建报错 %d（第三方 %d）| SGJ(%s) FDJ(%s) EA(%s) GI(%s)%s",
        loadedF, #FEATURE_MODULES, loadedL, #LOCALE_MODULES, ownErrs, thirdErrs,
        tostring(sgjOk), tostring(fdjOk), tostring(eaOk), tostring(giOk),
        #missing > 0 and (" | 未加载: " .. table.concat(missing, ", ")) or " | 全部已加载"
    )
    Push("output", MAX_OUTPUT, summary, MAX_ERR_LEN)
    return summary
end

local function StoreReport(report)
    local grabber = _G.BugGrabber
    if not (grabber and grabber.GetDB and grabber.GetSessionId) then return false end
    local message = "【自建插件中控台】\n" .. report
    local db = grabber:GetDB()
    local last = db[#db]
    local session = grabber:GetSessionId()
    if last and last.message == message and last.session == session then return true end
    if type(grabber.StoreError) == "function" then
        local entry = { message = message, counter = 1, session = session, time = time() }
        grabber:StoreError(entry)
        return db[#db] == entry
    end
    if not PushToBugGrabber("\n" .. report, "【自建插件中控台】") then return false end
    for _, entry in ipairs(db) do
        if entry.message == message and entry.session == session then return true end
    end
    return false
end

local function OpenStoredReport(sack, report)
    sack:OpenSack()
    local tab = _G.BugSackTabSession
    if tab and tab.Click then tab:Click()
    elseif sack.UpdateDisplay then sack:UpdateDisplay() end
    local box = _G.BugSackScrollText
    local heading = report:match("^[^\n]+")
    if not (box and box:IsVisible() and box:GetText():find(heading, 1, true)) then return false end
    box:SetCursorPosition(0)
    return true
end

SendReportToBugSack = function(openWindow, audit)
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    RunFullSelfCheck()
    local report = RenderReport(audit)
    local ok, stored = pcall(StoreReport, report)
    stored = ok and stored
    local bs = _G.BugSack
    local displayed = false
    if stored and openWindow ~= false and bs and type(bs.OpenSack) == "function" then
        local opened, visible = pcall(OpenStoredReport, bs, report)
        displayed = opened and visible
    end
    if displayed or (stored and openWindow == false) then
        print("|cff33ff99[中控台]|r 报告已写入 BugSack 的本次会话。")
        if statusText then statusText:SetText("已写入 BugSack 本次会话") end
        return true
    end

    reportOverride = report
    CreatePanel()
    panel:Show()
    currentTab = #TAB_NAMES
    Refresh()
    editBox:SetFocus()
    if editBox.HighlightText then editBox:HighlightText() end
    local result = stored and "已保存到 BugSack。本窗口也已选中报告。" or "BugSack 写入未成功，报告已在这里全选。"
    statusText:SetText(result)
    print("|cff33ff99[中控台]|r " .. result)
    return stored == true
end

local function EnableAllOwnAddons()
    local enableFn = (C_AddOns and C_AddOns.EnableAddOn) or _G.EnableAddOn
    if not enableFn then
        print("|cff33ff99[中控台]|r 当前客户端不支持脚本启用插件，请在角色界面插件列表手动勾选。")
        return
    end
    local count = 0
    for i = 1, #ALL_OWN do
        if AddonExists(ALL_OWN[i]) then
            pcall(enableFn, ALL_OWN[i])
            count = count + 1
        end
    end
    print(string.format("|cff33ff99[中控台]|r 已启用 %d/%d 个自建模块，输入 /reload 即可全部加载。", count, #ALL_OWN))
end

-- -------------------------------------------------------------
-- 面板
-- -------------------------------------------------------------
local function MakeButton(parent, label, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 24)
    b:SetText(label)
    b:SetScript("OnClick", onClick)
    return b
end

function Refresh()
    if not panel or not editBox then return end
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    pcall(SyncBugGrabber)
    local fn = RENDERERS[currentTab]
    local text = fn and fn() or ""
    editBox:SetText(text)
    if editBox.SetCursorPosition then pcall(editBox.SetCursorPosition, editBox, 0) end
    if scrollFrame and scrollFrame.UpdateScrollChildRect then
        pcall(scrollFrame.UpdateScrollChildRect, scrollFrame)
    end
    if filterBtn then
        filterBtn:SetText(DB.onlyOwnErrors and "范围: 仅自建" or "范围: 全部")
    end
    if not statusText then return end
    local loadedOwn, totalOwn = GetOwnHealthSummary()
    local ownErrs, thirdErrs = GetOwnErrorStats()
    local extra = DB.autoMode and " · 自动捕获中" or ""
    if DB.paused then extra = extra .. " · 已暂停" end
    statusText:SetText(string.format("自建 %d/%d · 自建报错 %d · 第三方 %d · 输出 %d%s",
        loadedOwn, totalOwn, ownErrs, thirdErrs, #DB.output, extra))
    if UpdateTabs then UpdateTabs() end
    if UpdateBadge then UpdateBadge() end
end

scheduleRefresh = function()
    if pendingRefresh or not panel or not panel:IsShown() then return end
    if not (C_Timer and C_Timer.After) then return end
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
    local ownErrs = GetOwnErrorStats()
    for i = 1, #tabButtons do
        local b = tabButtons[i]
        if i == 1 then
            b.text:SetText(ownErrs > 0 and string.format("自建报错 (%d)", ownErrs) or "自建报错")
        else
            b.text:SetText(TAB_NAMES[i])
        end
        if i == currentTab then
            b.text:SetTextColor(1, 0.85, 0.25)
            b.bg:SetColorTexture(0.18, 0.30, 0.45, 0.9)
        else
            if i == 1 and ownErrs > 0 then
                b.text:SetTextColor(1, 0.45, 0.45)
            else
                b.text:SetTextColor(0.62, 0.66, 0.72)
            end
            b.bg:SetColorTexture(0.10, 0.12, 0.16, 0.8)
        end
    end
end

local OpenOptionsPanel

CreatePanel = function()
    if panel then return end

    panel = CreateFrame("Frame", "AddonDebugBoardFrame", UIParent, "BackdropTemplate")
    panel:SetSize(740, 560)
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
    panel.title:SetPoint("TOPLEFT", 14, -12)
    panel.title:SetText("自建插件中控台 · AddonDebugBoard v1.2")

    panel.sub = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.sub:SetPoint("TOPLEFT", panel.title, "BOTTOMLEFT", 1, -4)
    panel.sub:SetText("跟踪自建模块问题 · 左键打开 · 右键直发 BugSack · 中键自检 · /adb")

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    tabButtons = {}
    for i = 1, #TAB_NAMES do
        local b = CreateFrame("Button", nil, panel)
        b:SetSize(136, 26)
        b:SetPoint("TOPLEFT", 14 + (i - 1) * 144, -52)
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
    bg:SetPoint("TOPLEFT", 14, -84)
    bg:SetPoint("BOTTOMRIGHT", -14, 96)
    bg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    bg:SetBackdropColor(0.015, 0.018, 0.025, 0.92)
    bg:SetBackdropBorderColor(0.18, 0.24, 0.32, 0.9)

    scrollFrame = CreateFrame("ScrollFrame", "AddonDebugBoardScroll", bg, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", 10, -10)
    scrollFrame:SetPoint("BOTTOMRIGHT", -30, 10)

    editBox = CreateFrame("EditBox", "AddonDebugBoardEditBox", scrollFrame)
    editBox:SetWidth(666)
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

    -- 底部操作栏（两行宽敞布局，按钮文字不拥挤）
    local bx1 = 14
    local function addRow1(label, w, fn)
        local b = MakeButton(panel, label, w, fn)
        b:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", bx1, 64)
        bx1 = bx1 + w + 8
        return b
    end

    addRow1("发到 BugSack", 122, function() SendReportToBugSack(true) end)
    addRow1("全量自检", 96, function()
        RunFullSelfCheck()
        SelectTab(2)
        statusText:SetText("自检完成：结果已写入「诊断输出」，点「发到 BugSack」可一键复制")
    end)
    filterBtn = addRow1("范围: 仅自建", 118, function()
        DB.onlyOwnErrors = not DB.onlyOwnErrors
        Refresh()
    end)
    addRow1("复制本页", 96, function()
        editBox:SetFocus()
        if editBox.HighlightText then editBox:HighlightText() end
        statusText:SetText("已全选：按 Cmd+C（Windows 为 Ctrl+C）复制")
    end)
    addRow1("自动捕获", 96, function()
        local on = AutoMode()
        Refresh()
        statusText:SetText(on and "自动调试已开：print+聊天全量记录" or "已回手动模式")
    end)
    addRow1("清空记录", 96, function()
        ClearRecords()
        Refresh()
    end)

    local bx2 = 14
    local function addRow2(label, w, fn)
        local b = MakeButton(panel, label, w, fn)
        b:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", bx2, 34)
        bx2 = bx2 + w + 8
        return b
    end

    addRow2("重载 UI", 92, function()
        if ReloadUI then ReloadUI() end
    end)
    addRow2("设置", 76, function() OpenOptionsPanel() end)
    addRow2("刷新", 76, Refresh)

    statusText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    statusText:SetPoint("BOTTOMLEFT", 14, 12)
    statusText:SetPoint("BOTTOMRIGHT", -14, 12)
    statusText:SetJustifyH("LEFT")

    if UISpecialFrames and table.insert then
        table.insert(UISpecialFrames, "AddonDebugBoardFrame")
    end

    Refresh()
end

local function TogglePanel()
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    CreatePanel()
    if panel:IsShown() then
        panel:Hide()
    else
        pcall(SyncBugGrabber)
        local ownErrs = GetOwnErrorStats()
        if ownErrs > 0 then currentTab = 1 end
        panel:Show()
        DB.newErrors = 0
        if UpdateBadge then UpdateBadge() end
        Refresh()
    end
end

-- -------------------------------------------------------------
-- 小地图按钮（实时健康仪表盘 + 红点徽章 + 快捷操作）
-- -------------------------------------------------------------
local function EnsureLDBBadge()
    local btn = _G["LibDBIcon10_AddonDebugBoard"]
    if not btn then return nil end
    if not ldbBadge then
        local b = btn:CreateTexture(nil, "OVERLAY")
        b:SetSize(9, 9)
        b:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -3, -3)
        b:SetColorTexture(1, 0.2, 0.15, 1)
        b:Hide()
        ldbBadge = b
    end
    return ldbBadge
end

function UpdateBadge()
    local ownErrs = GetOwnErrorStats()
    local show = (ownErrs > 0) or (DB and (DB.newErrors or 0) > 0)
    if minimapBtn and minimapBtn.badge then
        minimapBtn.badge:SetShown(show)
    end
    local b = EnsureLDBBadge()
    if b then b:SetShown(show) end
end

local function FillMinimapTooltip(tt)
    if not tt then return end
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    pcall(SyncBugGrabber)
    local loadedOwn, totalOwn, missingOwn = GetOwnHealthSummary()
    local ownErrs, thirdErrs, byMod = GetOwnErrorStats()

    tt:AddLine("自建插件中控台 (AddonDebugBoard)", 0.2, 1, 0.6)
    if #missingOwn == 0 then
        tt:AddDoubleLine("自建模块状态", string.format("%d / %d 全部就绪", loadedOwn, totalOwn), 0.8, 0.8, 0.8, 0.2, 1, 0.4)
    else
        tt:AddDoubleLine("自建模块状态", string.format("%d / %d（%d 个未加载）", loadedOwn, totalOwn, #missingOwn), 0.8, 0.8, 0.8, 1, 0.4, 0.4)
        tt:AddLine("  未加载：" .. table.concat(missingOwn, ", "), 1, 0.5, 0.5, true)
    end

    if ownErrs == 0 then
        tt:AddDoubleLine("本次自建报错", "0 条（健康）", 0.8, 0.8, 0.8, 0.2, 1, 0.4)
    else
        tt:AddDoubleLine("本次自建报错", string.format("%d 次（需排查）", ownErrs), 0.8, 0.8, 0.8, 1, 0.3, 0.3)
        local list = {}
        for mod, cnt in pairs(byMod) do list[#list + 1] = { mod = mod, cnt = cnt } end
        table.sort(list, function(a, b) return a.cnt > b.cnt end)
        for i = 1, math.min(4, #list) do
            tt:AddLine(string.format("  · %s：×%d", list[i].mod, list[i].cnt), 1, 0.65, 0.4)
        end
    end
    if thirdErrs > 0 then
        tt:AddDoubleLine("第三方插件报错", string.format("%d 次（已自动过滤）", thirdErrs), 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
    end

    tt:AddLine(" ")
    tt:AddLine("左键：打开中控台（有错直达报错页）", 1, 1, 1)
    tt:AddLine("右键：一键发自建报告到 BugSack", 1, 0.85, 0.2)
    tt:AddLine(("中键：立即全量自检 %d 个模块"):format(#ALL_OWN), 0.55, 0.9, 1)
    tt:AddLine("Shift + 右键：打开设置", 0.75, 0.75, 0.75)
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
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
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
    elseif button == "MiddleButton" then
        local summary = RunFullSelfCheck()
        print("|cff33ff99[中控台]|r " .. summary)
        if panel and panel:IsShown() then Refresh() end
    else
        TogglePanel()
    end
end

local function CreateMinimapButton()
    if minimapBtn or not _G.Minimap then return end
    local b = CreateFrame("Button", "AddonDebugBoardMinimapButton", Minimap)
    b:SetSize(32, 32)
    b:SetFrameStrata("MEDIUM")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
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
        FillMinimapTooltip(GameTooltip)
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
                    OnTooltipShow = function(tt) FillMinimapTooltip(tt) end,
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
    -- 支持中键点击
    local btn = _G["LibDBIcon10_AddonDebugBoard"]
    if btn and btn.RegisterForClicks then
        pcall(btn.RegisterForClicks, btn, "LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    end
    UpdateBadge()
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
    sub:SetText("管理自建模块与报错。开关修改即时生效并保存。")

    local y = -70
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
            h:SetWidth(510)
            h:SetWordWrap(true)
            h:SetJustifyH("LEFT")
            h:SetText(tip)
            y = y - 48
        else
            y = y - 32
        end
        cb:SetScript("OnClick", function(self)
            setter(self:GetChecked() and true or false)
            cb:SetChecked(getter())
            if panel and panel:IsShown() then Refresh() end
        end)
        refreshers[#refreshers + 1] = function() cb:SetChecked(getter()) end
        return cb
    end

    mkCheck("显示小地图按钮", function()
        return not (DB.minimap and DB.minimap.hide)
    end, function(v)
        DB.minimap.hide = not v
        RefreshLDBIcon()
    end, "开启后在小地图或 MBB 图标盒内显示深蓝底黄 ! 图标，悬停可看健康状态。")

    mkCheck("默认仅跟踪自建模块的报错", function()
        return DB.onlyOwnErrors
    end, function(v)
        DB.onlyOwnErrors = v
    end, "自动过滤 Cell / OpenMap / Questie 等第三方插件报错，让报告更干净。")

    mkCheck("仅同步本次会话的 BugGrabber 报错（推荐）", function()
        return DB.currentSessionOnly
    end, function(v)
        DB.currentSessionOnly = v
    end, "避免把已修复的历史旧报错混进当前排查报告。")

    mkCheck("自建插件报错自动推送到 BugSack", function()
        return DB.toBugSack
    end, function(v)
        DB.toBugSack = v
    end, "开启后自建模块的报错与诊断会自动同步到 BugSack 窗口。")

    mkCheck("全量捕获（自动调试模式）", function()
        return DB.autoMode
    end, function(v)
        AutoMode(v)
    end, "开启后 print 与聊天信息也会记录进诊断输出，排查完建议关闭。")

    y = y - 8
    local openBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    openBtn:SetSize(130, 24)
    openBtn:SetPoint("TOPLEFT", 16, y)
    openBtn:SetText("打开中控台")
    openBtn:SetScript("OnClick", function() TogglePanel() end)

    local sendBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    sendBtn:SetSize(160, 24)
    sendBtn:SetPoint("LEFT", openBtn, "RIGHT", 10, 0)
    sendBtn:SetText("发送自建报告到BugSack")
    sendBtn:SetScript("OnClick", function() SendReportToBugSack(true) end)

    local enBtn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    enBtn:SetSize(150, 24)
    enBtn:SetPoint("LEFT", sendBtn, "RIGHT", 10, 0)
    enBtn:SetText("一键启用自建模块")
    enBtn:SetScript("OnClick", function() EnableAllOwnAddons() end)
    y = y - 36

    local note = p:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 16, y)
    note:SetWidth(540)
    note:SetWordWrap(true)
    note:SetJustifyH("LEFT")
    note:SetText("命令：/adb 打开 · /adb send 发报告到 BugSack · /adb check 全量自检 · /adb own 切换仅自建 · /adb enableall 启用全部 · /adb clear 清空")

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
    optionsPanel:SetSize(600, 440)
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

AutoMode = function(v)
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    if v == nil then v = not DB.autoMode end
    DB.autoMode = v and true or false
    DB.capturePrint = DB.autoMode
    DB.captureAllChat = DB.autoMode
    if DB.autoMode then
        DB.paused = false
        InstallOutputHooks()
    end
    if panel and panel:IsShown() then Refresh() end
    return DB.autoMode
end

SlashCmdList["ADDONDEBUGBOARD"] = function(msg)
    if not DB or DB ~= AddonDebugBoardDB then InitDB() end
    msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()

    if cmd == "" then
        TogglePanel()
    elseif cmd == "audit" then
        SendReportToBugSack(true, true)
    elseif cmd == "send" or cmd == "push" or cmd == "bugsack" then
        SendReportToBugSack(true)
    elseif cmd == "check" or cmd == "status" then
        local summary = RunFullSelfCheck()
        print("|cff33ff99[中控台]|r " .. summary)
        if panel and panel:IsShown() then Refresh() end
    elseif cmd == "own" then
        DB.onlyOwnErrors = not DB.onlyOwnErrors
        print("|cff33ff99[中控台]|r 报错过滤：" .. (DB.onlyOwnErrors and "仅自建模块" or "全部插件"))
        if panel and panel:IsShown() then Refresh() end
    elseif cmd == "enableall" then
        EnableAllOwnAddons()
    elseif cmd == "btn" then
        local deg = tonumber(rest)
        if deg then
            DB.minimapAngle = deg
            if type(DB.minimap) == "table" then DB.minimap.minimapPos = deg; DB.minimap.hide = false end
        end
        if type(DB.minimap) == "table" then DB.minimap.hide = false end
        if EnsureButton() then
            print("|cff33ff99[中控台]|r 图标已刷新（位于小地图或 MBB 图标盒）")
        else
            print("|cff33ff99[中控台]|r 图标创建失败，请 /reload 后再试")
        end
    elseif cmd == "open" then
        CreatePanel()
        panel:Show()
        Refresh()
    elseif cmd == "clear" then
        ClearRecords()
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
            or "已回手动模式：只记报错和 /adb log"))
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
        reportOverride = nil
        CreatePanel()
        panel:Show()
        SelectTab(#TAB_NAMES)
        editBox:SetFocus()
        if editBox.HighlightText then editBox:HighlightText() end
        print("|cff33ff99[中控台]|r 报告已生成并全选，Cmd+C 复制；或直接 /adb send 发到 BugSack")
    else
        print("|cff33ff99[中控台]|r /adb 打开 · /adb audit 综合审查到 BugSack · /adb send 发调试报告 · /adb check 自检 · /adb own 切换仅自建 · /adb enableall 启用全部 · /adb clear 清空 · /adb cfg 设置")
    end
end

-- -------------------------------------------------------------
-- 启动（所有事件注册用 pcall 保护，兼容不同客户端版本）
-- -------------------------------------------------------------
local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "ADDON_LOADED")
pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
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
        if C_Timer and C_Timer.After then
            C_Timer.After(0.3, EnsureButton)
            C_Timer.After(1.5, function()
                pcall(SyncBugGrabber)
                if UpdateBadge then UpdateBadge() end
            end)
        end
        if panel and panel:IsShown() then Refresh() end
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
    if not DB or DB ~= AddonDebugBoardDB then pcall(InitDB) end
    if not DB then return end
    local text = string.format("[%s] %s", tostring(tag or "Log"), tostring(msg))
    if not text:find("stack traceback", 1, true) then
        local tb = trace and tostring(trace) or Trace(3)
        if tb and tb ~= "" then text = text .. "\n" .. tb:sub(1, TRACE_LEN) end
    end
    pcall(Push, "output", MAX_OUTPUT, text, MAX_ERR_LEN)
    if DB.toBugSack then pcall(ToBugSack, text) end
end
