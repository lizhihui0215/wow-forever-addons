-- GI_BaganatorCompat.lua
-- 独立兼容层：GI BagButtons 的原生名单按「精确帧名 + 皮肤后缀」匹配，漏了 blizzard_black 等皮肤；
-- 通过 Baganator 的皮肤接口发现背包帧，复用 GI 的 Attach / 摆放逻辑。
-- 只读 GI 暴露的 _G.GearInsightForever.BagButtons，不改 GearInsight / Baganator 任何原文件。

local ADDON = ...
local TAG = "|cff66ccff[GI-BagCompat]|r"

----------------------------------------------------------------------
-- 小工具
----------------------------------------------------------------------
local function s(v)
    if v == nil then return "nil" end
    local ok, t = pcall(tostring, v)
    return ok and t or "?"
end

local function nameOf(f)
    if type(f) ~= "table" then return "?" end
    if type(f.GetName) == "function" then
        local ok, n = pcall(f.GetName, f)
        if ok and n then return n end
    end
    return "<无名帧>"
end

local function AddonLoaded(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) end
    if IsAddOnLoaded then return IsAddOnLoaded(name) end
    return nil
end

local function AddonMetadata(name, field)
    if C_AddOns and C_AddOns.GetAddOnMetadata then return C_AddOns.GetAddOnMetadata(name, field) end
    if GetAddOnMetadata then return GetAddOnMetadata(name, field) end
    return nil
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if ok then return a end
    return nil
end

----------------------------------------------------------------------
-- 探针
----------------------------------------------------------------------
local function GI()
    local g = _G.GearInsightForever
    if type(g) == "table" and type(g.BagButtons) == "table" then
        return g, g.BagButtons
    end
    return nil
end

-- 复用 GI 自带的 baganator 摆放定义（PlaceSide 闭包）；找不到就给一个同款侧边摆放兜底。
local function BaganatorDef(BB)
    for _, def in ipairs(BB.HOSTS or {}) do
        if type(def) == "table" and def.key == "baganator" then return def end
    end
    return {
        key = "baganator",
        place = function(set)
            local host, t, s = set.host, set.trash, set.sell
            local first, second = t or s, t and s or nil
            if not first then return end
            first:SetPoint("TOPRIGHT", host, "TOPLEFT", -2, -40)
            if second then second:SetPoint("TOPRIGHT", first, "BOTTOMRIGHT", 0, -4) end
            set.mode = "side"
        end,
    }
end

-- 只认背包帧：Single / Category 两种视图；排除银行、公会、角色选择、货币面板。
-- 注意：Lua 模式不支持 | 交替，这里用纯前缀逐个比较。
local BACKPACK_PREFIXES = {
    "Baganator_SingleViewBackpackViewFrame",
    "Baganator_CategoryViewBackpackViewFrame",
}

local function frameParent(f)
    if type(f.GetParent) ~= "function" then return nil end
    local ok, p = pcall(f.GetParent, f)
    return ok and p or nil
end

local function HasBackpackPrefix(name)
    for _, prefix in ipairs(BACKPACK_PREFIXES) do
        if name:sub(1, #prefix) == prefix then return true end
    end
    return false
end

local function IsBackpackFrame(f)
    if type(f) ~= "table" then return false end
    if type(f.HookScript) ~= "function" or type(f.IsShown) ~= "function" then return false end
    if not HasBackpackPrefix(nameOf(f)) then return false end
    -- 只认挂在 UIParent 下的顶层背包视图帧，不挂到背景 / 按钮 / 图标等子控件。
    local parent = frameParent(f)
    return parent == UIParent or parent == nil
end

----------------------------------------------------------------------
-- 通配补扫（先预载清背包 LOD 子模块，绕过 Attach 的早退判断）
----------------------------------------------------------------------
local attached = 0
local errors = {}
local hosts = {}
local skinAPI
local Schedule

local function RecordError(err)
    local message = s(err)
    if errors[#errors] == message then return end
    if #errors >= 10 then table.remove(errors, 1) end
    errors[#errors + 1] = message
    if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog(ADDON, message) end
end

local function EnsureLOD(g)
    if g and type(g.BagLoad) == "function" then
        local ok, err = pcall(g.BagLoad, true)
        if not ok then RecordError(err) end
    end
end

local function RememberHost(host)
    if hosts[host] or not IsBackpackFrame(host) then return end
    hosts[host] = true
    host:HookScript("OnShow", function(self)
        local _, BB = GI()
        if BB and BB.byHost and not BB.byHost[self] then Schedule() end
    end)
end

local function OnSkinFrame(details)
    if details.regionType == "ButtonFrame" and details.region then
        RememberHost(details.region)
        if hosts[details.region] then Schedule() end
    end
end

local function DiscoverHosts()
    local baganator = _G.Baganator
    local skins = baganator and baganator.API and baganator.API.Skins
    if skins and type(skins.GetAllFrames) == "function" and type(skins.RegisterListener) == "function" then
        if skinAPI ~= skins then
            skins.RegisterListener(OnSkinFrame)
            skinAPI = skins
            for _, details in ipairs(skins.GetAllFrames() or {}) do
                if details.regionType == "ButtonFrame" and details.region then RememberHost(details.region) end
            end
        end
    elseif baganator or AddonLoaded("Baganator") then
        for name, host in pairs(_G) do
            if type(name) == "string" and HasBackpackPrefix(name) then RememberHost(host) end
        end
    end
end

local function ScanWild()
    DiscoverHosts()
    local g, BB = GI()
    if not BB or not BB.byHost or type(BB.Attach) ~= "function" then return end
    if InCombatLockdown and InCombatLockdown() then return end
    if BB.Opt and not BB.Opt("show") then return end

    local def
    for host in pairs(hosts) do
        if not BB.byHost[host] then
            if not def then
                EnsureLOD(g)
                def = BaganatorDef(BB)
            end
            if not BB.byHost[host] then
                local ok, set = pcall(BB.Attach, host, def)
                if not ok then RecordError(nameOf(host) .. ": " .. s(set))
                elseif set then attached = attached + 1 end
            end
        end
    end
end

local function Scan()
    local ok, err = pcall(ScanWild)
    if not ok then RecordError(err) end
end

----------------------------------------------------------------------
-- 状态诊断 / 详细报告
----------------------------------------------------------------------
local function CountByHost(byHost)
    local n = 0
    for _ in pairs(byHost or {}) do n = n + 1 end
    return n
end

local function method(f, m)
    if type(f) ~= "table" or type(f[m]) ~= "function" then return nil end
    local ok, a = pcall(f[m], f)
    return ok and a or nil
end

local function parentName(f)
    local p = method(f, "GetParent")
    return p and nameOf(p) or "-"
end

local function CollectReport()
    local L = {}
    local function add(...) L[#L + 1] = table.concat({ ... }, " ") end

    local build = "?"
    if GetBuildInfo then local b = { pcall(GetBuildInfo) }; build = b[1] and s(b[2] or b[1]) or "?" end
    local realm = safeCall(GetRealmName)
    local faction = safeCall(UnitFactionGroup, "player") or "?"
    local name = safeCall(UnitName, "player") or "?"
    local level = safeCall(UnitLevel, "player") or "?"
    add("GI-BagCompat 诊断报告")
    add("客户端 build:", s(build), " 服务器:", s(realm), " 阵营:", s(faction), " 角色:", s(name), " 等级:", s(level))
    add("")

    -- A. 插件加载态
    add("== A. 插件加载状态 ==")
    add("GI_BaganatorCompat  loaded=", s(AddonLoaded("GI_BaganatorCompat")),
        " version=", s(AddonMetadata("GI_BaganatorCompat", "Version") or "?"))
    add("GearInsight_Forever       loaded=", s(AddonLoaded("GearInsight_Forever")),
        " version=", s(AddonMetadata("GearInsight_Forever", "Version") or "?"))
    add("GearInsight_Forever_Bag    loaded=", s(AddonLoaded("GearInsight_Forever_Bag")),
        " version=", s(AddonMetadata("GearInsight_Forever_Bag", "Version") or "?"))
    add("Baganator                  loaded=", s(AddonLoaded("Baganator")),
        " version=", s(AddonMetadata("Baganator", "Version") or "?"))
    add("BugSack loaded=", s(AddonLoaded("BugSack")), " !BugGrabber loaded=", s(AddonLoaded("!BugGrabber")))
    add("")

    local g, BB = GI()
    -- B. GI 命名空间
    add("== B. GearInsight 命名空间 ==")
    add("_G.GearInsightForever 存在=", s(g ~= nil))
    if g then
        for _, fld in ipairs({ "BagButtons", "BagLoad", "BagHas", "BagAtMerchant", "ToggleMain", "SellJunkOpen", "db" }) do
            add("  ns." .. fld, "=", s(type(g[fld]) ~= "nil"))
        end
    end
    if not BB then
        add("→ BagButtons 不存在：GI 主插件没加载，或 BagButtons.lua 没进包。")
        add("")
        return table.concat(L, "\n")
    end

    add("BB.HOSTS 数=", #(BB.HOSTS or {}))
    local hasDef = false
    for _, d in ipairs(BB.HOSTS or {}) do
        if type(d) == "table" and d.key == "baganator" then
            hasDef = true
            add("  自带 baganator 定义: 帧名数=", #(d.names or {}))
        end
    end
    add("  自带 baganator 定义存在=", s(hasDef))
    add("按钮开关 show=", s(BB.Opt and BB.Opt("show")),
        " HasTrash=", s(BB.HasTrash()), " HasSell=", s(BB.HasSell()),
        " AtMerchant=", s(type(BB.AtMerchant) == "function" and BB.AtMerchant() or "?"))
    add("BB.sets 数=", #(BB.sets or {}), " BB.byHost 数=", CountByHost(BB.byHost))
    add("")

    -- C. Baganator 全局帧枚举
    add("== C. Baganator 全局帧枚举 ==")
    local all, backpack = {}, {}
    for _, f in pairs(_G) do
        if type(f) == "table" and type(f.IsShown) == "function" then
            local nm = nameOf(f)
            if type(nm) == "string" and nm:match("^Baganator_") then
                all[#all + 1] = f
                if IsBackpackFrame(f) then backpack[#backpack + 1] = f end
            end
        end
    end
    add("Baganator_* 帧总数=", #all, " 其中背包视图帧=", #backpack)
    for _, f in ipairs(all) do
        local nm = nameOf(f)
        local shown = s(method(f, "IsShown"))
        local vis = s(method(f, "IsVisible"))
        local w = method(f, "GetWidth"); local h = method(f, "GetHeight")
        local attached = BB.byHost[f] ~= nil
        local isPack = IsBackpackFrame(f)
        add("  - ", nm, " [背包=" .. s(isPack) .. "] 显示=" .. shown, " 可见=" .. vis,
            " 尺寸=" .. s(w) .. "x" .. s(h), " 父=" .. parentName(f), " 已挂=" .. s(attached))
    end
    add("")

    -- D. 已挂载的按钮组
    add("== D. 已挂载按钮组 ==")
    if #(BB.sets or {}) == 0 then
        add("  （暂无）")
    else
        for _, set in ipairs(BB.sets or {}) do
            local host = set.host and nameOf(set.host) or "?"
            local t = set.trash and method(set.trash, "IsShown")
            local sl = set.sell and method(set.sell, "IsShown")
            add("  - ", host, " key=", s(set.key), " 清背包按钮显示=", s(t), " 卖垃圾按钮显示=", s(sl))
        end
    end
    add("")

    -- E. 报错 / 计数
    add("== E. 挂载计数与报错 ==")
    add("本次累计挂载=", attached)
    if #errors > 0 then
        add("挂载报错：")
        for _, e in ipairs(errors) do add("  * ", e) end
    else
        add("挂载报错：无")
    end
    return table.concat(L, "\n")
end

local function Report() return CollectReport() end

local function PrintReport()
    local text = Report()
    local frame = DEFAULT_CHAT_FRAME
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        if frame and frame.AddMessage then pcall(frame.AddMessage, frame, line) else print(line) end
    end
end

----------------------------------------------------------------------
-- 输出：优先 BugSack 面板，失败回退自带可复制窗口
----------------------------------------------------------------------
local dumpBox
local function EnsureDumpBox()
    if dumpBox then return dumpBox end
    local f = CreateFrame("Frame", "GBCDumpFrame", UIParent)
    f:SetSize(760, 520)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(true)
    bg:SetColorTexture(0.05, 0.05, 0.06, 0.95)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("GI-BagCompat 诊断（Ctrl+A / Ctrl+C 可全选复制）")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    local sf = CreateFrame("ScrollFrame", "GBCDumpScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -36)
    sf:SetPoint("BOTTOMRIGHT", -34, 12)
    local eb = CreateFrame("EditBox", "GBCDumpText", sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(GameFontHighlightSmall)
    eb:SetWidth(690)
    eb:SetMaxLetters(200000)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    sf:SetScrollChild(eb)
    dumpBox = { frame = f, edit = eb }
    return dumpBox
end

local function ShowInOwnBox(text)
    local box = EnsureDumpBox()
    box.frame:Show()
    box.edit:SetText(text)
    box.edit:SetCursorPosition(0)
    box.edit:SetFocus()
    if box.edit.HighlightText then box.edit:HighlightText() end
end

local function ShowInBugSack(text)
    local bs = _G.BugSack
    local box = _G.BugSackScrollText
    if not bs or not box then return false end
    if bs.OpenSack then pcall(bs.OpenSack, bs) end
    local function apply()
        if not box.SetText then return false end
        pcall(box.SetText, box, text)
        if box.SetCursorPosition then pcall(box.SetCursorPosition, box, 0) end
        if box.SetWidth then pcall(box.SetWidth, box, 700) end
        if box.SetHeight and box.GetStringHeight then
            local h = box:GetStringHeight()
            if h and h > 0 then pcall(box.SetHeight, box, h + 40) end
        end
        if box.Show then pcall(box.Show, box) end
        return true
    end
    if C_Timer and C_Timer.After then C_Timer.After(0.15, apply) else apply() end
    return true
end

local function Deliver(text)
    if _G.AddonDebugBoardLog then pcall(_G.AddonDebugBoardLog, "GI_BaganatorCompat", text) end
    if ShowInBugSack(text) then
        print(TAG .. " 诊断已写入 BugSack 面板，可整段复制。")
    else
        ShowInOwnBox(text)
        print(TAG .. " BugSack 不可用，已用自带窗口显示。")
    end
end

----------------------------------------------------------------------
-- 事件 / 开包接口 hook（Baganator 帧第一次开包才建）
----------------------------------------------------------------------
local frame = CreateFrame("Frame")
local scheduled = false

local function RunScheduled()
    scheduled = false
    Scan()
end

Schedule = function()
    if scheduled then return end
    scheduled = true
    if C_Timer and C_Timer.After then C_Timer.After(0.15, RunScheduled) else RunScheduled() end
end

for _, e in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "MERCHANT_SHOW", "PLAYER_REGEN_ENABLED",
}) do
    pcall(frame.RegisterEvent, frame, e)
end
frame:SetScript("OnEvent", function(_, event, name)
    if event ~= "ADDON_LOADED" or name == "Baganator" or name == "GearInsight_Forever" then
        Schedule()
    end
end)

local function DiscoverLegacyOnOpen()
    if not skinAPI then Schedule() end
end

for _, fn in ipairs({
    "ToggleAllBags", "OpenAllBags", "ToggleBackpack", "OpenBackpack", "ToggleBag",
}) do
    if type(rawget(_G, fn)) == "function" and type(hooksecurefunc) == "function" then
        pcall(hooksecurefunc, fn, DiscoverLegacyOnOpen)
    end
end

----------------------------------------------------------------------
-- 命令：/gibc 补扫；/gibc status 诊断
----------------------------------------------------------------------
SlashCmdList["GI_BAGANATOR_COMPAT"] = function(msg)
    local cmd = (msg or ""):lower():gsub("[ \t]+", "")
    if cmd == "status" or cmd == "诊断" then
        PrintReport()
        return
    end
    if cmd == "bug" or cmd == "report" or cmd == "报告" then
        Scan()
        local ok, text = pcall(CollectReport)
        if ok then Deliver(text) else Deliver("报告生成失败: " .. s(text)) end
        return
    end
    local g, BB = GI()
    if not BB then
        print(TAG .. " GearInsight 还没加载。")
        return
    end
    Scan()
    print(TAG .. " 补扫完成，累计挂载背包帧 " .. attached .. " 个；/gibc status 看诊断，/gibc bug 写 BugSack。")
end
SLASH_GI_BAGANATOR_COMPAT1 = "/gibc"
