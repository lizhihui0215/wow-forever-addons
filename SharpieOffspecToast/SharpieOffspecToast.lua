local ADDON, ns = ...

local MSC = _G.MSC
if not MSC then return end

----------------------------------------------------------------------
-- 设置
----------------------------------------------------------------------
local DEFAULTS = {
    Enabled     = true,
    Threshold   = 3.0,   -- 相对提升百分比下限（空槽时不受限）
    ShowSeconds = 8,
    MaxShown    = 3,
    Verbose     = false,
}

local DB
local function InitDB()
    if type(SharpieOffspecToastDB) ~= "table" then SharpieOffspecToastDB = {} end
    DB = SharpieOffspecToastDB
    for k, v in pairs(DEFAULTS) do
        if type(DB[k]) ~= type(v) then DB[k] = v end
    end
    if not (DB.MaxShown >= 1 and DB.MaxShown < math.huge) then DB.MaxShown = DEFAULTS.MaxShown end
    if not (DB.ShowSeconds > 0 and DB.ShowSeconds < math.huge) then DB.ShowSeconds = DEFAULTS.ShowSeconds end
    if not (DB.Threshold >= 0 and DB.Threshold < math.huge) then DB.Threshold = DEFAULTS.Threshold end
end

local EPS = 0.0001

----------------------------------------------------------------------
-- 拾取消息 → 自己的拾取
----------------------------------------------------------------------
-- 把 Blizzard 的本地化格式串转成 Lua pattern（与官方 LootToast 同一套做法）
local function FormatToPattern(fmt)
    if type(fmt) ~= "string" or fmt == "" then return nil end
    local p = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("%%%%%d%%%$s", "(.-)"):gsub("%%%%%d%%%$d", "(%%d+)")
    p = p:gsub("%%%%s", "(.-)"):gsub("%%%%d", "(%%d+)")
    p = p:gsub("%(%.%-%)|%d[^;:|]*;[^;|]*;", "(.-)"):gsub("%(%.%-%)|%d[^;|]*;", "(.-)")
    p = p:gsub("|%d[^;:|]*;[^;|]*;", ".-"):gsub("|%d[^;|]*;", ".-")
    return "^" .. p
end

local SELF_PATTERNS = {}
local function AddSelfPattern(fmt)
    local pattern = FormatToPattern(fmt)
    if pattern then SELF_PATTERNS[#SELF_PATTERNS + 1] = pattern end
end

local function BuildSelfPatterns()
    if #SELF_PATTERNS > 0 then return end
    AddSelfPattern(LOOT_ITEM_SELF)
    AddSelfPattern(LOOT_ITEM_SELF_MULTIPLE)
    AddSelfPattern(LOOT_ITEM_PUSHED_SELF)
    AddSelfPattern(LOOT_ITEM_PUSHED_SELF_MULTIPLE)
    AddSelfPattern(LOOT_ITEM_CREATED_SELF)
    AddSelfPattern(LOOT_ITEM_CREATED_SELF_MULTIPLE)
    AddSelfPattern(LOOT_ITEM_BONUS_ROLL_SELF)
end

local function IsOwnLoot(msg)
    for _, p in ipairs(SELF_PATTERNS) do
        if msg:match(p) then return true end
    end
    return false
end

----------------------------------------------------------------------
-- 评分：走 Sharpie 的现有接口，不改主插件
----------------------------------------------------------------------
local function Usable(link)
    local itemName, _, _, _, reqLevel, _, _, _, equipLoc = GetItemInfo(link)
    if not itemName then return false end
    if not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP" then return false end
    if reqLevel and reqLevel > (UnitLevel("player") or 0) then return false end
    if MSC.IsItemUsable and not MSC.IsItemUsable(link) then return false end
    return true
end

local function JudgeWith(link, weights, specName, baselineGear)
    if not weights or not specName then return nil end
    local _, _, _, _, _, _, _, _, equipLoc = GetItemInfo(link)
    if not equipLoc or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP" then return nil end
    local slot = MSC.GetComparisonSlot and MSC.GetComparisonSlot(link, equipLoc, weights, specName, baselineGear)
    if not slot then return nil end
    local newScore, oldScore = MSC:EvaluateUpgrade(link, slot, weights, specName, baselineGear)
    if not newScore or not oldScore then return nil end
    local gain = newScore - oldScore
    if gain <= (MSC.VERDICT_EPS or EPS) then return nil end
    local pct = (oldScore > 0) and (gain / oldScore) * 100 or nil
    return { slot = slot, gain = gain, pct = pct }
end

-- 主插件绿卡是否在工作（读它的设置，不改它）
local function MainToastOn()
    return not (SGJ_Settings and SGJ_Settings.ShowLootToast == false)
end

-- 当前天赋是否也是升级：是的话主插件自己会弹绿卡，这里不再插一张同款卡
local function ActiveIsUpgrade(link)
    if not MainToastOn() then return false end
    local weights, specName = MSC.GetCurrentWeights()
    return JudgeWith(link, weights, specName) ~= nil
end

local function JudgeOtherSpec(link)
    if not (MSC.HasDualSpec and MSC.HasDualSpec()) then return nil, true end
    if not (MSC.WithSpecGroup and MSC.GetWeightsForGroup) then return nil, true end
    local active = (MSC.GetActiveSpecGroup and MSC.GetActiveSpecGroup()) or 1
    local other = (active == 1) and 2 or 1
    local result
    -- ran == true 表示另一套天赋的数据确实读到了（没判出提升 ≠ 没就绪）
    local ran = MSC.WithSpecGroup(other, function()
        local weights, specName = MSC:GetWeightsForGroup(other)
        if not weights or not specName then return end
        -- 副天赋当前"身上"穿的是主天赋的装备，必须拿该天赋自己最好的可用装备做基线。
        -- 基线为空表（副天赋完全没有可用装备）时退回 live 装备，避免"全身空槽"式刷屏。
        local baseline = MSC.GetBestOwnedGear and MSC.GetBestOwnedGear(weights, specName, link) or nil
        if type(baseline) == "table" and not next(baseline) then baseline = nil end
        local r = JudgeWith(link, weights, specName, baseline)
        if not r or (r.pct and r.pct < DB.Threshold) then return true end
        local pretty = (MSC.CurrentClass and MSC.CurrentClass.PrettyNames
                        and MSC.CurrentClass.PrettyNames[specName])
                       or (MSC.PrettyNames and MSC.PrettyNames[specName]) or specName
        r.group = MSC.SpecGroupName and MSC.SpecGroupName(other) or nil
        r.tag = pretty
        result = r
        return true
    end)
    return result, (ran == true)
end

----------------------------------------------------------------------
-- 卡片界面
----------------------------------------------------------------------
local shown, pool = {}, {}
local Close, Show, Layout, Refresh   -- forward

local CARD_W, CARD_H, GAP = 300, 56, 6
local TEX_UP = "Interface\\AddOns\\SharpiesGearJudge\\Textures\\Upgrade.png"
local BLUE = { 0.25, 0.62, 1, 0.9 }

local function CreateCard()
    local ok, f = pcall(CreateFrame, "Button", nil, UIParent, "BackdropTemplate")
    if not ok or not f then f = CreateFrame("Button", nil, UIParent) end
    f:SetSize(CARD_W, CARD_H)
    if f.RegisterForClicks then f:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    f:EnableMouse(true)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    if f.SetBackdrop then
        pcall(f.SetBackdrop, f, {
            bgFile   = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
    end
    if f.SetBackdropColor then pcall(f.SetBackdropColor, f, 0.05, 0.05, 0.06, 0.92) end
    if f.SetBackdropBorderColor then pcall(f.SetBackdropBorderColor, f, BLUE[1], BLUE[2], BLUE[3], BLUE[4]) end

    f.Icon = f:CreateTexture(nil, "ARTWORK")
    f.Icon:SetSize(40, 40)
    f.Icon:SetPoint("LEFT", 8, 0)

    f.Arrow = f:CreateTexture(nil, "OVERLAY")
    f.Arrow:SetSize(16, 16)
    f.Arrow:SetPoint("TOPRIGHT", f.Icon, "TOPRIGHT", 4, 4)
    f.Arrow:SetTexture(TEX_UP)

    f.Name = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.Name:SetPoint("TOPLEFT", f.Icon, "TOPRIGHT", 8, -1)
    f.Name:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    f.Name:SetJustifyH("LEFT")
    f.Name:SetWordWrap(false)

    f.Gain = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.Gain:SetPoint("TOPLEFT", f.Name, "BOTTOMLEFT", 0, -3)
    f.Gain:SetTextColor(0.55, 0.80, 1.0)

    f.Hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.Hint:SetPoint("TOPLEFT", f.Gain, "BOTTOMLEFT", 0, -2)
    f.Hint:SetText("只提示，不会自动装备 · 右键关闭")

    f:SetScript("OnUpdate", function(self, elapsed)
        if self:IsMouseOver() then self:SetAlpha(1) return end
        self.left = self.left - elapsed
        if self.left <= 0 then
            Close(self)
        elseif self.left < 1 then
            self:SetAlpha(self.left)
        end
    end)

    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        if self.data then GameTooltip:SetHyperlink(self.data.link) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    f:SetScript("OnClick", function(self, button)
        if button == "RightButton" then Close(self) return end
        if InCombatLockdown() then
            if UIErrorsFrame and ERR_NOT_IN_COMBAT then
                UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1)
            end
            return
        end
        -- 只提示，不装备：左键也只是关掉
        Close(self)
    end)

    return f
end

function Layout()
    for i, f in ipairs(shown) do
        f:ClearAllPoints()
        f:SetPoint("TOP", UIParent, "TOP", 0, -280 - (i - 1) * (CARD_H + GAP))
    end
end

function Close(f)
    GameTooltip:Hide()
    f:Hide()
    f.data = nil
    for i = #shown, 1, -1 do
        if shown[i] == f then table.remove(shown, i) break end
    end
    pool[#pool + 1] = f
    Layout()
end

function Refresh(f)
    local data = f.data
    local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(data.link)
    f.Icon:SetTexture(texture)
    f.Name:SetText(data.link)
    local r, g, b = 1, 1, 1
    if quality and GetItemQualityColor then r, g, b = GetItemQualityColor(quality) end
    f.Name:SetTextColor(r, g, b)

    local gainText = data.pct and string.format("+%.1f%% 提升", data.pct) or "可填满空槽位"
    local tagText = ""
    if data.group and data.tag then
        tagText = "  |cff66ccff" .. data.group .. " (" .. data.tag .. ")|r"
    elseif data.tag then
        tagText = "  |cff66ccff(" .. data.tag .. ")|r"
    end
    f.Gain:SetText(gainText .. tagText)
end

function Show(data)
    for _, f in ipairs(shown) do
        if f.data and f.data.link == data.link then
            f.data = data
            f.left = DB.ShowSeconds or 8
            f:SetAlpha(1)
            Refresh(f)
            return
        end
    end
    while #shown >= (DB.MaxShown or 3) do Close(shown[1]) end

    local f = table.remove(pool) or CreateCard()
    f.data = data
    f.left = DB.ShowSeconds or 8
    f:SetAlpha(1)
    Refresh(f)
    shown[#shown + 1] = f
    Layout()
    f:Show()
end

----------------------------------------------------------------------
-- 拾取 → 判定 → 弹卡
----------------------------------------------------------------------
local pendingLoot = {}
local function TryJudge(link, tries, slow)
    if pendingLoot[link] then return end
    pendingLoot[link] = true
    C_Timer.After(slow and 2.0 or 0.3, function()
        pendingLoot[link] = nil
        if not DB.Enabled then return end
        if not GetItemInfo(link) then
            if tries < 6 then TryJudge(link, tries + 1) end
            return
        end
        local ok, err = pcall(function()
            if not Usable(link) then return end
            if ActiveIsUpgrade(link) then return end       -- 主插件会弹绿卡
            local r, ran = JudgeOtherSpec(link)
            if not r then
                -- 只有"另一套天赋读不到"才补一次慢重试；判定为不是提升就到此为止
                if not ran and tries == 0 then TryJudge(link, tries + 1, true) end
                return
            end
            Show({ link = link, slot = r.slot, gain = r.gain, pct = r.pct, tag = r.tag, group = r.group })
            if DB.Verbose then
                print(string.format("|cff66ccff[副天赋提示]|r %s → %s%s", link, tostring(r.pct and string.format("%.1f%%", r.pct) or "空槽"), r.tag or ""))
            end
        end)
        if not ok then
            if _G.AddonDebugBoardLog then pcall(_G.AddonDebugBoardLog, "SharpieOffspecToast", err) end
            if DB.Verbose then
                print("|cffff5555[副天赋提示] 判定失败：" .. tostring(err) .. "|r")
            end
        end
    end)
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("CHAT_MSG_LOOT")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(_, event, msg)
    if event == "PLAYER_ENTERING_WORLD" then
        InitDB()
        BuildSelfPatterns()
        return
    end
    if MSC_IsSecret and MSC_IsSecret(msg) then return end
    if type(msg) ~= "string" or msg == "" then return end
    if not (DB and DB.Enabled) then return end
    if #SELF_PATTERNS == 0 then BuildSelfPatterns() end
    if not IsOwnLoot(msg) then return end
    local link = msg:match("|c%x+|Hitem:.-|h.-|h|r") or msg:match("|Hitem:.-|h.-|h")
    if link then TryJudge(link, 0) end
end)

----------------------------------------------------------------------
-- 命令
----------------------------------------------------------------------
local function Status()
    print("|cff66ccffSharpie 副天赋拾取提示|r v1.0.0")
    print(string.format("  状态：%s  阈值：%.1f%%  显示：%.0f 秒 / 最多 %d 张",
        DB.Enabled and "|cff40ff40开|r" or "|cffff4040关|r",
        DB.Threshold or 3, DB.ShowSeconds or 8, DB.MaxShown or 3))
    print("  双天赋：" .. ((MSC.HasDualSpec and MSC.HasDualSpec()) and "|cff40ff40已开启|r" or "|cffffcc00未开启（本插件不工作）|r"))
    print("  命令：/sot on|off · /sot threshold 3 · /sot test · /sot debug")
end

SLASH_SHARPIE_OFFSPEC_TOAST1 = "/sot"
SLASH_SHARPIE_OFFSPEC_TOAST2 = "/offspec"
SlashCmdList["SHARPIE_OFFSPEC_TOAST"] = function(msg)
    InitDB()
    local cmd, arg = (msg or ""):match("^%s*(%w*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    if cmd == "on" then
        DB.Enabled = true
        print("副天赋拾取提示：已开启")
    elseif cmd == "off" then
        DB.Enabled = false
        print("副天赋拾取提示：已关闭")
    elseif cmd == "threshold" then
        local v = tonumber(arg)
        if v and v >= 0 and v < math.huge then
            DB.Threshold = v
            print(string.format("副天赋提示阈值：%.1f%%", v))
        else
            print("用法：/sot threshold 3")
        end
    elseif cmd == "debug" then
        DB.Verbose = not DB.Verbose
        print("调试输出：" .. (DB.Verbose and "开" or "关"))
    elseif cmd == "test" then
        local link = GetInventoryItemLink("player", 1)
        if not link then
            print("测试失败：找不到已装备的头部物品")
            return
        end
        local r = JudgeOtherSpec(link)
        if r then
            Show({ link = link, slot = r.slot, gain = r.gain, pct = r.pct, tag = r.tag, group = r.group })
            print("演示：副天赋判定为提升，已弹卡")
        else
            print("演示：这件装备对副天赋不是提升（或未开双天赋）")
        end
    else
        Status()
    end
end
