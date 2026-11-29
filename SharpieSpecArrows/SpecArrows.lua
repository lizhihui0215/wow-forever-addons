-- =============================================================
-- Sharpie 三系箭头模块 (SharpieSpecArrows)
-- =============================================================
-- A standalone module for Sharpie's Gear Judge: three-spec upgrade arrows
-- without touching the main addon, so updating SGJ never wipes them out.
--
--   green  = Retribution 惩戒  (Leveling_41_51)
--   gold   = Holy        神圣  (Leveling_HealerDungeon_41_51)
--   orange = Protection  防护  (Leveling_TankDungeon_41_51)
--
-- Two of them at once -> two arrows side by side.
-- Everything here is read from SGJ's *own* tables (weights, builds, scoring),
-- so it keeps working when SGJ ships a new version of its files.
-- What it draws: Baganator corner badge, need/greed roll icons, tooltip line.
--
-- Slash: /sgjarrows   (status, on/off, copy -> BugSack)
-- =============================================================

local ADDON, SGA = ...
local MSC = _G.MSC

local TEX_PATH = "Interface\\AddOns\\" .. ADDON .. "\\Textures\\"

local DEFAULTS
local function Defaults()
    -- SGJ already carries the three-spec logic when it is the patched build
    -- (MSC.PickArrowTexture exists): its tooltip shows the arrows itself, so a
    -- second line here would only repeat it. Once SGJ is replaced by a stock
    -- update that table is gone and the line switches itself on.
    local sgjHasArrows = MSC and MSC.PickArrowTexture ~= nil
    return {
        Enabled = true,
        BagArrows = true,
        RollArrows = true,
        PanelArrows = false,         -- 角色面板（C 键）已装备格箭头：默认关（会误导“已装备的”）
        MenuArrows = true,           -- ItemRack 候选菜单箭头：点开按钮后的候选装备
        -- 提示里那行“三系各提升多少”：主插件自带的只有当前一档，这里补全三档，
        -- 所以不管主插件是哪个版本都默认开。
        TooltipLine = true,
    }
end

local DB
local function InitDB()
    if type(SharpieSpecArrowsDB) ~= "table" then SharpieSpecArrowsDB = {} end
    DB = SharpieSpecArrowsDB
    DEFAULTS = DEFAULTS or Defaults()
    for k, v in pairs(DEFAULTS) do
        if DB[k] == nil then DB[k] = v end
    end
    -- v1.2: the character-sheet arrows marked worn items by mistake; turn them
    -- off once even if an older save already had them on.
    if not DB.PanelOffV12 then
        DB.PanelArrows = false
        DB.PanelOffV12 = true
    end
    -- v1.3: tooltip line now carries all three specs (the main addon's own line
    -- only shows the active one), so it starts on once even for old saves.
    if not DB.TooltipOnV13 then
        DB.TooltipLine = true
        DB.TooltipOnV13 = true
    end
end

-- -------------------------------------------------------------
-- The three profiles
-- -------------------------------------------------------------
-- `key` is the profile name inside SGJ (weights table name), `role` picks the
-- shipped leveling build in MSC.BuildMatch.PALADIN used to fake the talents.
local ROWS = {
    { tag = "UP",      role = "Leveling",              key = "Leveling_41_51",               label = "惩戒", short = "CJ", color = "|cff46eb5f", tex = "Up_CJ.png" },
    { tag = "UP_HOLY", role = "Leveling_HealerDungeon", key = "Leveling_HealerDungeon_41_51", label = "神圣", short = "NQ", color = "|cff56c8ff", tex = "Up_NQ.png" },
    { tag = "UP_PROT", role = "Leveling_TankDungeon",   key = "Leveling_TankDungeon_41_51",   label = "防护", short = "FQ", color = "|cffff8a1e", tex = "Up_FQ.png" },
}

-- Combined textures: one file per spec combination, drawn left to right in
-- ROWS order (green, gold, orange).
local COMBO_TEX = {
    ["UP|UP_HOLY"] = { "Up_CJNQ.png", 32, 16 },
    ["UP|UP_PROT"] = { "Up_CJFQ.png", 32, 16 },
    ["UP_HOLY|UP_PROT"] = { "Up_NQFQ.png", 32, 16 },
    ["UP|UP_HOLY|UP_PROT"] = { "Up_ALL.png", 40, 10 },
}
local DOWN_TEX = { "Downgrade.png", 17, 17 }

local function PickTexture(tags)
    local n = tags and #tags or 0
    if n == 1 then
        for _, row in ipairs(ROWS) do
            if row.tag == tags[1] then return row.tex, 17, 17 end
        end
    elseif n >= 2 then
        local combo = COMBO_TEX[table.concat(tags, "|")]
        if combo then return combo[1], combo[2], combo[3] end
    end
    return DOWN_TEX[1], DOWN_TEX[2], DOWN_TEX[3]
end

-- -------------------------------------------------------------
-- Item helpers (this client's GetItemInfo returns the equip location in a
-- different slot than retail, so scan it)
-- -------------------------------------------------------------
local function GetEquipLoc(link)
    if not link then return nil end
    if IsEquippableItem and not IsEquippableItem(link) then return nil end
    local loc
    if GetItemInfoInstant then loc = select(4, GetItemInfoInstant(link)) end
    if type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP" and loc:find("INVTYPE_", 1, true) then
        return loc
    end
    local function scan(...)
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if type(v) == "string" and v ~= "INVTYPE_NON_EQUIP" and v:find("INVTYPE_", 1, true) then
                return v
            end
        end
    end
    if GetItemInfoInstant then
        loc = scan(GetItemInfoInstant(link))
        if loc then return loc end
    end
    return scan(GetItemInfo(link))
end

-- Talent ranks of a shipped leveling build, cut at the player's own point
-- count. The player's saved talents are useless here (a Retribution row often
-- stores Holy points), and GetTalentRank reads the live MSC.TraitTalentData
-- first anyway, so the live table is what gets swapped below.
local fakeTalentCache = {}
local function FakeTalents(role)
    local cls = MSC and MSC.CurrentClass
    if not (cls and cls.Name == "PALADIN" and MSC.BuildMatch) then return nil end
    local lvl = UnitLevel("player") or 0
    local cached = fakeTalentCache[role]
    if cached and cached.level == lvl then return cached.data end

    local build
    for _, b in ipairs(MSC.BuildMatch["PALADIN"]) do
        if b[2] == role then build = b break end
    end
    if not build then return nil end

    local left = math.max(0, lvl - 9)   -- points a level-N paladin has: N - 9
    local ranks = {}
    for i = 1, #build[5], 2 do
        if left <= 0 then break end
        local n = math.min(build[5][i + 1], left)
        ranks[build[5][i]] = (ranks[build[5][i]] or 0) + n
        left = left - n
    end
    local data = {}
    for id, rank in pairs(ranks) do data[#data + 1] = { spellID = id, rank = rank } end
    fakeTalentCache[role] = { level = lvl, data = data }
    return data
end

-- Upgrade points + percent for one profile. nil when the item can't be
-- scored (not cached, not usable, no comparison slot).
local function ScoreOne(link, weights, key)
    if not (weights and next(weights)) then return nil end
    local equipLoc = GetEquipLoc(link)
    if not equipLoc then return nil end
    if MSC.IsItemUsable and not MSC.IsItemUsable(link) then return nil end
    local slot = MSC.GetComparisonSlot(link, equipLoc, weights, key)
    if not slot then return nil end

    local newScore, oldScore
    if MSC.EvaluateUpgradeFast and MSC.ShouldUseFastEval and MSC:ShouldUseFastEval(link, slot) then
        newScore, oldScore = MSC:EvaluateUpgradeFast(link, slot, weights, key)
    end
    if not newScore then
        newScore, oldScore = MSC:EvaluateUpgrade(link, slot, weights, key)
    end
    if not newScore or not oldScore then return nil end

    -- An empty slot scores 0: still an upgrade, just no percentage to show.
    local diff = newScore - oldScore
    return diff, (oldScore > 0 and (diff / oldScore * 100) or nil)
end

-- -------------------------------------------------------------
-- Verdicts, cached per item link until gear / level / talents change
-- -------------------------------------------------------------
local verdictCache = {}
local cacheCount = 0
local warnedAPI = false
local lastScoringError

local function WipeCache()
    wipe(verdictCache)
    cacheCount = 0
end

local scoringRevision
local function CheckScoringRevision()
    local revision = MSC and MSC.ScoringRevision
    if revision ~= scoringRevision then
        scoringRevision = revision
        WipeCache()
    end
end

-- Returns nil when unknown (item not cached yet), else a table:
--   { verdict = "UP"/"DOWN"/false, tags = {"UP","UP_HOLY"}, rows = { {tag,diff,pct}, ... } }
local function Evaluate(link)
    if issecretvalue and issecretvalue(link) then return false end
    if type(link) ~= "string" or link == "" then return nil end
    if not (MSC and MSC.CurrentClass) then return nil end
    if MSC.CurrentClass.Name ~= "PALADIN" then return false end

    CheckScoringRevision()
    local cached = verdictCache[link]
    if cached ~= nil then
        if cached == false then return false end   -- asked before, nothing to show
        return cached
    end

    if not GetItemInfo(link) then return nil end   -- not cached yet: ask again later
    if not (MSC.GetWeightsByName and MSC.GetComparisonSlot and MSC.EvaluateUpgrade) then
        if not warnedAPI then
            warnedAPI = true
            print("|cffff4444[三系箭头]|r 主插件的评分接口不在了（可能大改了内部结构），箭头暂时不可用。")
        end
        return false
    end

    if cacheCount > 600 then WipeCache() end

    -- Weights computed with invented talents must not leak into SGJ's shared
    -- cache: a throw-away table for the duration of this call.
    local originalWeights = MSC.CachedWeightsBySpec
    local originalData = MSC.TraitTalentData
    local originalCache, originalLoaded = MSC.TalentCache, MSC.TalentCacheLoaded
    MSC.CachedWeightsBySpec = {}

    local rows, tags, anyDown = {}, {}, false
    -- pcall around the whole loop: if a scoring call blows up, the tables
    -- below still get restored instead of leaving SGJ with an empty cache.
    local firstError
    local okLoop, loopError = pcall(function()
        for _, row in ipairs(ROWS) do
            local key = (MSC.ResolveTrackedProfile and MSC.ResolveTrackedProfile(row.key)) or row.key
            local fake = FakeTalents(row.role)
            MSC.TraitTalentData = fake or originalData

            local ok, weights = pcall(MSC.GetWeightsByName, key)
            if ok and weights then
                local ok2, diff, pct = pcall(ScoreOne, link, weights, key)
                if ok2 and diff then
                    rows[#rows + 1] = { tag = row.tag, label = row.label, color = row.color, diff = diff, pct = pct,
                        key = key, weights = weights }
                    if diff > 0.01 then
                        tags[#tags + 1] = row.tag
                    elseif diff < -0.01 then
                        anyDown = true
                    end
                elseif not ok2 then
                    firstError = firstError or diff
                end
            elseif not ok then
                firstError = firstError or weights
            end
        end
    end)

    MSC.CachedWeightsBySpec = originalWeights
    MSC.TraitTalentData = originalData
    MSC.TalentCache, MSC.TalentCacheLoaded = originalCache, originalLoaded
    local err = not okLoop and loopError or firstError
    if err and _G.AddonDebugBoardLog then
        local message = tostring(err)
        if message ~= lastScoringError then
            lastScoringError = message
            _G.AddonDebugBoardLog(ADDON, message)
        end
    end

    local result
    if #tags > 0 then
        result = { verdict = tags[1], tags = tags, rows = rows }
    elseif anyDown then
        result = { verdict = "DOWN", tags = {}, rows = rows }
    elseif #rows > 0 then
        result = { verdict = false, tags = {}, rows = rows }
    end
    verdictCache[link] = result or false
    cacheCount = cacheCount + 1
    -- false (not nil) for "cached, nothing to show": Baganator keeps a button
    -- queued for a retry every frame while it gets nil, and a potion would
    -- never resolve.
    return result or false
end

-- -------------------------------------------------------------
-- Drawing
-- -------------------------------------------------------------
local function EnsureArrow(parent, field, anchor, pos)
    local holder = parent[field]
    if holder then return holder, holder.tex end
    -- parent must be a frame; the anchor may be a texture (roll icons are
    -- plain textures on some clients, frames on others)
    holder = CreateFrame("Frame", nil, parent)
    holder:SetAllPoints(anchor or parent)
    holder:SetFrameLevel(parent:GetFrameLevel() + 8)
    holder.tex = holder:CreateTexture(nil, "OVERLAY", nil, 7)
    local p = pos or "TOPRIGHT"
    holder.tex:SetPoint(p, holder, p, 2, 2)
    holder.tex:Hide()
    parent[field] = holder
    return holder, holder.tex
end

local function HideArrow(parent, field)
    local holder = parent and parent[field]
    if holder then holder:Hide() end
end

local function ShowArrow(parent, field, file, w, h, anchor, pos)
    local holder, tex = EnsureArrow(parent, field, anchor, pos)
    holder:SetFrameLevel(parent:GetFrameLevel() + 8)
    tex:SetTexture(TEX_PATH .. file)
    tex:SetSize(w, h)
    tex:SetVertexColor(1, 1, 1)
    tex:Show()
    holder:Show()
end

-- -------------------------------------------------------------
-- Baganator corner badge
-- -------------------------------------------------------------
-- SGJ registers its widget under the id "sharpies_gear_judge". We swap that
-- widget's onUpdate for ours: the corner keeps the user's Baganator setting
-- (position, order, on/off) and SGJ's own drawing never runs.
local recent = {}          -- ordered list of links Baganator asked about, for /sgjarrows
local recentSet = {}

local function Remember(link)
    if type(link) ~= "string" or recentSet[link] then return end
    recentSet[link] = true
    recent[#recent + 1] = link
    if #recent > 40 then
        local old = table.remove(recent, 1)
        recentSet[old] = nil
    end
end

local OWN_ID = "sharpie_spec_arrows"
local OWN_LABEL = "Sharpie 三系箭头"

local function OnCorner(arrow, details)
    if not (DB and DB.Enabled and DB.BagArrows) then return false end
    local link = details and details.itemLink
    if issecretvalue and issecretvalue(link) then return false end
    if not link then return false end
    Remember(link)

    local r = Evaluate(link)
    if r == nil then return nil end          -- item data not cached yet: ask again
    if r == false or not r.verdict then
        arrow:Hide()
        return false
    end

    local file, w, h
    if r.verdict == "DOWN" then
        file, w, h = DOWN_TEX[1], DOWN_TEX[2], DOWN_TEX[3]
    else
        file, w, h = PickTexture(r.tags)
    end
    arrow:SetTexture(TEX_PATH .. file)
    arrow:SetSize(w, h)
    arrow:SetVertexColor(1, 1, 1)
    arrow:Show()
    return true
end

-- Baganator caches callbacks, so the wrapper checks our current switches.
local wrappedCorners = setmetatable({}, { __mode = "k" })

local function SilentSJG()
    local B = _G.Baganator
    if not (B and B.API and B.API.IconCornerPlugins) then return false end
    local entry = B.API.IconCornerPlugins["sharpies_gear_judge"]
    if not entry or type(entry.onUpdate) ~= "function" then return false end
    if not wrappedCorners[entry] then
        local original = entry.onUpdate
        entry.onUpdate = function(arrow, ...)
            if DB and DB.Enabled and DB.BagArrows and arrow and type(arrow.Hide) == "function"
                and type(B.API.IsCornerWidgetActive) == "function" then
                local ok, active = pcall(B.API.IsCornerWidgetActive, OWN_ID)
                if ok and active then
                    arrow:Hide()
                    return false
                end
            end
            return original(arrow, ...)
        end
        wrappedCorners[entry] = true
    end
    return true
end

local ownRegistered = false
local upgradeRegistered = false

local function RegisterOwnWidget()
    local B = _G.Baganator
    if not (B and B.API) then return end
    if not ownRegistered and B.API.RegisterCornerWidget then
        ownRegistered = true
        B.API.RegisterCornerWidget(OWN_LABEL, OWN_ID, OnCorner, function(itemButton)
            local tex = itemButton:CreateTexture(nil, "OVERLAY")
            tex:SetSize(17, 17)
            tex.padding = 1.8   -- 向格子内收，避免箭头尖/鳍顶到边框
            return tex
        end, { corner = "top_right", priority = 1 })
    end
    -- Baganator's "upgrade detection" list: same verdict, so the upgrade
    -- category/search keyword works with our three-spec rule.
    if not upgradeRegistered and B.API.RegisterUpgradePlugin then
        upgradeRegistered = true
        B.API.RegisterUpgradePlugin(OWN_LABEL, OWN_ID .. "_upgrade", function(itemLink)
            if not (DB and DB.Enabled and DB.BagArrows) then return false end
            local r = Evaluate(itemLink)
            if r == nil then return nil end
            if not r then return false end
            return (r.verdict == "UP" or r.verdict == "UP_HOLY" or r.verdict == "UP_PROT")
        end)
    end
end

local function BagRefresh()
    local B = _G.Baganator
    if B and B.API and B.API.RequestItemButtonsRefresh then
        B.API.RequestItemButtonsRefresh()
    end
end

local baganatorHooked = false
local function SetupBaganator()
    local B = _G.Baganator
    if not (B and B.API) then return end
    if not baganatorHooked and B.API.RegisterCornerWidget then
        baganatorHooked = true
        -- SGJ may register its widget after us (Baganator loaded late): mute it
        -- the moment it happens.
        hooksecurefunc(B.API, "RegisterCornerWidget", function(label, id)
            if id == "sharpies_gear_judge" then SilentSJG() end
        end)
    end
    SilentSJG()
    RegisterOwnWidget()   -- this call is what makes the mute take effect
end

-- -------------------------------------------------------------
-- Need / greed roll icons
-- -------------------------------------------------------------
local rollHooked = {}

-- The roll icon is a frame on some clients and a plain texture on others.
-- Arrows hang off a frame, anchored to the icon.
local function ArrowParent(iconFrame, rollFrame)
    if not iconFrame then return rollFrame end
    if iconFrame.GetFrameLevel then return iconFrame end
    return rollFrame or (iconFrame.GetParent and iconFrame:GetParent()) or iconFrame
end

local function HideNativeRollArrow(iconFrame)
    if not iconFrame then return end
    if iconFrame.SGJ_OverlayFrame then iconFrame.SGJ_OverlayFrame:Hide() end
    if iconFrame.SGJ_Overlay then iconFrame.SGJ_Overlay:Hide() end
end

local function HideNativeRollArrows()
    if not (DB and DB.Enabled and DB.RollArrows) then return end
    for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
        HideNativeRollArrow(_G["GroupLootFrame" .. i .. "IconFrame"])
    end
end

local function DrawRollArrow(iconFrame, r, rollFrame)
    if not iconFrame then return end
    HideNativeRollArrow(iconFrame)

    local parent = ArrowParent(iconFrame, rollFrame)
    if not r or not r.verdict then
        HideArrow(parent, "SGA_Arrow")
        return
    end
    local file, w, h
    if r.verdict == "DOWN" then
        file, w, h = DOWN_TEX[1], DOWN_TEX[2], DOWN_TEX[3]
    else
        file, w, h = PickTexture(r.tags)
    end
    ShowArrow(parent, "SGA_Arrow", file, w, h, iconFrame)
end

local function UpdateRollArrows()
    if not (DB and DB.Enabled and DB.RollArrows) then
        for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
            local frame = _G["GroupLootFrame" .. i]
            local icon = _G["GroupLootFrame" .. i .. "IconFrame"] or (frame and (frame.IconFrame or frame.icon))
            if icon then HideArrow(ArrowParent(icon, frame), "SGA_Arrow") end
        end
        if MSC and MSC.UpdateLootRollOverlays then MSC.UpdateLootRollOverlays() end
        return
    end

    for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
        local frame = _G["GroupLootFrame" .. i]
        local iconFrame = _G["GroupLootFrame" .. i .. "IconFrame"]
            or (frame and (frame.IconFrame or frame.icon))

        if frame and not rollHooked[i] then
            rollHooked[i] = true
            frame:HookScript("OnHide", function()
                if iconFrame then HideArrow(ArrowParent(iconFrame, frame), "SGA_Arrow") end
            end)
            frame:HookScript("OnShow", function()
                C_Timer.After(0.2, UpdateRollArrows)
            end)
        end

        local r
        if frame and frame:IsShown() and iconFrame then
            local rollID = frame.rollID
            local link = rollID and GetLootRollItemLink and GetLootRollItemLink(rollID)
            if link then r = Evaluate(link) end
        end
        DrawRollArrow(iconFrame, r, frame)
    end
end

-- -------------------------------------------------------------
-- Character panel (C 键) equipment slot arrows
-- -------------------------------------------------------------
-- Slot ids follow Blizzard's inventory slots (1 head ... 18 ranged). The
-- buttons are CharacterHeadSlot ... CharacterRangedSlot; some UI packs move
-- them into PaperDollItemsFrame, so GetID is used as a fallback.
local SLOT_INV = {
    [1]  = "HeadSlot",
    [2]  = "NeckSlot",
    [3]  = "ShoulderSlot",
    [4]  = "ShirtSlot",
    [5]  = "ChestSlot",
    [6]  = "WaistSlot",
    [7]  = "LegsSlot",
    [8]  = "FeetSlot",
    [9]  = "WristSlot",
    [10] = "HandsSlot",
    [11] = "Finger0Slot",
    [12] = "Finger1Slot",
    [13] = "Trinket0Slot",
    [14] = "Trinket1Slot",
    [15] = "BackSlot",
    [16] = "MainHandSlot",
    [17] = "SecondaryHandSlot",
    [18] = "RangedSlot",
}

local slotButtons = {}

local function SlotButton(sid)
    local cached = slotButtons[sid]
    if cached then return cached end
    local inv = SLOT_INV[sid]
    if not inv then return nil end

    local btn = _G["Character" .. inv]
    if not btn then
        local id = sid
        if GetInventorySlotInfo then
            local ok, _, realId = pcall(GetInventorySlotInfo, inv)
            if ok and type(realId) == "number" then id = realId end
        end
        local parent = _G.PaperDollItemsFrame or _G.PaperDollFrame or _G.CharacterFrame
        if parent and parent.GetChildren then
            for _, child in ipairs({ parent:GetChildren() }) do
                if child.GetID and child:GetID() == id then
                    btn = child
                    break
                end
            end
        end
    end
    if btn then slotButtons[sid] = btn end
    return btn
end

-- This client's equip location comes back as INVTYPE_HAND (not INVTYPE_HANDS),
-- so both spellings are accepted here.
local SLOT_GROUPS = {
    INVTYPE_HEAD = { 1 },
    INVTYPE_NECK = { 2 },
    INVTYPE_SHOULDER = { 3 },
    INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 },
    INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 },
    INVTYPE_HAND = { 10 }, INVTYPE_HANDS = { 10 },
    INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
    INVTYPE_RELIC = { 18 },
}

local function PanelBagSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    end
    return (GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
end

local function PanelBagLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bag, slot)
    end
    return GetContainerItemLink and GetContainerItemLink(bag, slot) or nil
end

local slotHints = {}

local function AddHint(slotID, tag)
    local t = slotHints[slotID]
    if not t then
        t = {}
        slotHints[slotID] = t
    end
    for i = 1, #t do
        if t[i] == tag then return end
    end
    t[#t + 1] = tag
end

-- Turn one already-evaluated item into slot hints. Only cached verdicts are
-- used here: scoring a whole bag in one go freezes the panel for seconds, so
-- unknown items are queued and scored a few per tick (PanelStep).
local function HintsFromItem(link)
    local r = verdictCache[link]
    if not (r and r.verdict and r.verdict ~= "DOWN" and r.rows) then return end
    local loc = GetEquipLoc(link)
    local group = loc and SLOT_GROUPS[loc]
    if not group then return end

    local placed = false
    for _, row in ipairs(r.rows) do
        if row.diff and row.diff > 0.01 then
            local ok, sid = pcall(MSC.GetComparisonSlot, link, loc, row.weights, row.key)
            if ok and type(sid) == "number" then
                AddHint(sid, row.tag)
                placed = true
            end
        end
    end
    -- No comparison slot (SGJ's SlotMap lacks this equip location): fall back
    -- to the whole group so the slot still lights up instead of staying dark.
    if not placed then
        for _, sid in ipairs(group) do
            for _, row in ipairs(r.rows) do
                if row.diff and row.diff > 0.01 then AddHint(sid, row.tag) end
            end
        end
    end
end

local panelQueue = {}
local queuedLinks = {}
local queueHead = 1
local panelTimer = false
local function QueueItem(link)
    if queuedLinks[link] or verdictCache[link] ~= nil or not GetItemInfo(link) then return false end
    if not (MSC and MSC.CurrentClass and MSC.CurrentClass.Name == "PALADIN"
        and MSC.GetWeightsByName and MSC.GetComparisonSlot and MSC.EvaluateUpgrade) then return false end
    panelQueue[#panelQueue + 1] = link
    queuedLinks[link] = true
    return true
end
local RefreshPaperDoll   -- forward declaration (PanelStep calls it)
local PaintMenuArrows    -- forward declaration (same queue, ItemRack menu)

local function PanelStep()
    panelTimer = false
    if DB and DB.Enabled and (DB.PanelArrows or DB.MenuArrows) then
        local last = math.min(#panelQueue, queueHead + 5)
        for i = queueHead, last do
            local link = panelQueue[i]
            queuedLinks[link] = nil
            Evaluate(link)
        end
        queueHead = last + 1
    else
        queueHead = #panelQueue + 1
    end
    if queueHead <= #panelQueue then
        panelTimer = true
        C_Timer.After(0.05, PanelStep)
    else
        wipe(panelQueue)
        wipe(queuedLinks)
        queueHead = 1
        RefreshPaperDoll()
        PaintMenuArrows()
    end
end

-- Read the bags once: cached items become hints, unknown ones go to the queue.
local function CollectSlotHints()
    wipe(slotHints)
    if not (MSC and MSC.GetComparisonSlot) then return false end

    CheckScoringRevision()
    local queued = false
    for bag = 0, 4 do
        local slots = PanelBagSlots(bag)
        for slot = 1, slots do
            local link = PanelBagLink(bag, slot)
            if link then
                local cached = verdictCache[link]
                if cached == nil then
                    if QueueItem(link) then queued = true end
                elseif cached ~= false then
                    HintsFromItem(link)
                end
            end
        end
    end
    return queued
end

local function HideAllSlotArrows()
    for sid in pairs(SLOT_INV) do
        local btn = SlotButton(sid)
        if btn then HideArrow(btn, "SGA_SlotArrow") end
    end
end

RefreshPaperDoll = function()
    local frame = _G.CharacterFrame
    if not frame then return end
    if not (DB and DB.Enabled and DB.PanelArrows) or not frame:IsShown() then
        HideAllSlotArrows()
        -- 不清 panelQueue：菜单箭头也共用这条队列
        return
    end

    local queued = CollectSlotHints()
    for sid in pairs(SLOT_INV) do
        local btn = SlotButton(sid)
        if btn then
            local tags = slotHints[sid]
            if tags and #tags > 0 then
                local file, w, h = PickTexture(tags)
                -- top-left: the GearInsight BiS badge owns the top-right corner
                ShowArrow(btn, "SGA_SlotArrow", file, w, h, nil, "TOPLEFT")
            else
                HideArrow(btn, "SGA_SlotArrow")
            end
        end
    end
    if queued and not panelTimer then
        panelTimer = true
        C_Timer.After(0.05, PanelStep)
    end
end

local panelHooked = false
local function HookPaperDoll()
    local frame = _G.CharacterFrame
    if not frame or panelHooked then return end
    panelHooked = true
    frame:HookScript("OnShow", function()
        C_Timer.After(0.15, RefreshPaperDoll)
    end)
    frame:HookScript("OnHide", HideAllSlotArrows)
end

-- -------------------------------------------------------------
-- ItemRack 候选菜单箭头
-- -------------------------------------------------------------
-- 点开 ItemRack 的槽位按钮后弹出的候选装备菜单，给每件候选标三色箭头：
-- 直接看出哪件是升级，挑装进配装/套装时不用挨个看 tooltip。
local MENU_FIELD = "SGA_MenuArrow"

-- 候选条目的真实链接：优先取它所在的背包格（同 itemID 不同词缀评分不同）
local function MenuItemLink(i, entry)
    local irf = _G.ItemRackForever
    local loc = irf and irf.MenuLoc and irf.MenuLoc[i]
    if loc and loc[1] then
        local link = PanelBagLink(loc[1], loc[2])
        if link then return link end
    end
    if type(entry) == "number" and entry > 0 then
        return "item:" .. entry
    end
    return nil
end

PaintMenuArrows = function()
    local irf = _G.ItemRackForever
    if not irf or type(irf.MenuButtons) ~= "table" then return end
    local on = DB and DB.Enabled and DB.MenuArrows
    local menu = irf.Menu or {}
    for i, b in ipairs(irf.MenuButtons) do
        if b and b:IsShown() then
            local drawn = false
            if on and i <= #menu then
                local entry = menu[i]
                -- 套装菜单（id 20）条目是套装名，不是装备
                if type(entry) == "number" then
                    local link = MenuItemLink(i, entry)
                    local r = link and verdictCache[link]
                    if r and r ~= false and r.verdict then
                        local file, w, h
                        if r.verdict == "DOWN" then
                            file, w, h = DOWN_TEX[1], DOWN_TEX[2], DOWN_TEX[3]
                        else
                            file, w, h = PickTexture(r.tags)
                        end
                        if file then
                            ShowArrow(b, MENU_FIELD, file, w, h, nil, "TOPRIGHT")
                            drawn = true
                        end
                    end
                end
            end
            if not drawn then HideArrow(b, MENU_FIELD) end
        end
    end
end

-- 还没算过的候选进同一条分批队列（6 件 / 0.05 秒），避免开菜单时卡住
local function QueueMenuScoring()
    if not (DB and DB.Enabled and DB.MenuArrows) then return end
    local irf = _G.ItemRackForever
    if not irf or type(irf.MenuButtons) ~= "table" then return end
    local menu = irf.Menu or {}
    CheckScoringRevision()
    local added = false
    for i, b in ipairs(irf.MenuButtons) do
        if b and b:IsShown() and i <= #menu and type(menu[i]) == "number" then
            local link = MenuItemLink(i, menu[i])
            if link and QueueItem(link) then added = true end
        end
    end
    if added and not panelTimer then
        panelTimer = true
        C_Timer.After(0.05, PanelStep)
    end
end

local function RefreshMenuArrows()
    QueueMenuScoring()
    PaintMenuArrows()
end

local menuHooked = false
local function HookItemRackMenu()
    if menuHooked then return end
    local irf = _G.ItemRackForever
    if type(irf) ~= "table" or type(irf.BuildMenu) ~= "function" then return end
    menuHooked = true
    -- BuildMenu 末尾会 Show 菜单，hook 后回调时按钮已经摆好
    hooksecurefunc(irf, "BuildMenu", RefreshMenuArrows)
end

-- -------------------------------------------------------------
-- Tooltip line
-- -------------------------------------------------------------
local SLOT_LABEL = {
    [1] = "头部", [2] = "颈部", [3] = "肩部", [4] = "衬衣", [5] = "胸部",
    [6] = "腰部", [7] = "腿部", [8] = "脚部", [9] = "手腕", [10] = "手套",
    [11] = "戒指", [12] = "戒指", [13] = "饰品", [14] = "饰品", [15] = "披风",
    [16] = "主手", [17] = "副手", [18] = "远程",
}

-- 这件装备换上去会顶掉哪个部位（戒指/饰品按 SGJ 的判槽结果）
local function SlotLabelFor(link, r)
    if not (MSC and MSC.GetComparisonSlot) then return nil end
    local loc = GetEquipLoc(link)
    if not loc then return nil end
    for _, row in ipairs(r.rows or {}) do
        if row.weights then
            local ok, sid = pcall(MSC.GetComparisonSlot, link, loc, row.weights, row.key)
            if ok and type(sid) == "number" then return SLOT_LABEL[sid] end
        end
    end
    return nil
end

local markedTooltips = setmetatable({}, { __mode = "k" })
local clearHooked = setmetatable({}, { __mode = "k" })
local function ClearSpecLine(tooltip)
    markedTooltips[tooltip] = nil
end

local function AppendSpecLine(tooltip)
    if not (DB and DB.Enabled and DB.TooltipLine) then return end
    if MSC and MSC.PickArrowTexture then return end
    if not tooltip or not tooltip.GetItem or not tooltip.AddLine or not tooltip.HasScript
        or (tooltip.IsForbidden and tooltip:IsForbidden()) or markedTooltips[tooltip] then return end
    if not clearHooked[tooltip] then
        if not tooltip:HasScript("OnTooltipCleared") then return end
        tooltip:HookScript("OnTooltipCleared", ClearSpecLine)
        clearHooked[tooltip] = true
    end
    local _, link = tooltip:GetItem()
    if (issecretvalue and issecretvalue(link)) or not link then return end
    local r = Evaluate(link)
    if r == nil or r == false or not r.verdict or not r.rows or #r.rows == 0 then return end

    local parts = {}
    for _, row in ipairs(r.rows) do
        local mark = "—"
        if row.diff > 0.01 then mark = "▲"
        elseif row.diff < -0.01 then mark = "▼" end
        local val = row.pct and string.format("%.1f%%", math.abs(row.pct)) or "空位"
        parts[#parts + 1] = row.color .. row.label .. " " .. mark .. val .. "|r"
    end

    local slot = SlotLabelFor(link, r)
    local head = slot and ("|cffaaaaaa" .. slot .. "|r  ") or ""
    tooltip:AddLine(head .. table.concat(parts, "  "), 1, 1, 1, true)
    markedTooltips[tooltip] = true
    tooltip:Show()
end

local tooltipError
local function UpdateTooltipLine(tooltip)
    local ok, err = pcall(AppendSpecLine, tooltip)
    if not ok and err ~= tooltipError then
        tooltipError = err
        if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog(ADDON, tostring(err)) end
    end
end

local function HookTooltips()
    if MSC and MSC.PickArrowTexture then return end
    local names = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }
    for _, name in ipairs(names) do
        local tt = _G[name]
        if tt and tt.HasScript and tt:HasScript("OnTooltipSetItem") then
            tt:HookScript("OnTooltipSetItem", UpdateTooltipLine)
        end
    end
    if MSC and type(MSC.AddSpellImpact) == "function" then
        hooksecurefunc(MSC, "AddSpellImpact", UpdateTooltipLine)
    end
end

-- -------------------------------------------------------------
-- Events
-- -------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("PLAYER_TALENT_UPDATE")
events:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
events:RegisterEvent("START_LOOT_ROLL")
events:RegisterEvent("BAG_UPDATE_DELAYED")

local refreshPending = false
local function QueueRefresh()
    if refreshPending then return end
    refreshPending = true
    C_Timer.After(0.5, function()
        refreshPending = false
        BagRefresh()
        UpdateRollArrows()
        RefreshPaperDoll()
        RefreshMenuArrows()
    end)
end

events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            InitDB()
        elseif arg1 == "Baganator" then
            SetupBaganator()
        elseif arg1 == "ItemRackForever" then
            HookItemRackMenu()
        end
        return
    end

    if event == "PLAYER_LOGIN" then
        InitDB()
        HookTooltips()
        HookPaperDoll()
        HookItemRackMenu()
        SetupBaganator()
        C_Timer.After(1, SetupBaganator)
        C_Timer.After(1, HookItemRackMenu)   -- ItemRack 可能加载得更晚
        C_Timer.After(1, RefreshPaperDoll)
        if MSC and type(MSC.UpdateLootRollOverlays) == "function" then
            hooksecurefunc(MSC, "UpdateLootRollOverlays", HideNativeRollArrows)
        end
        return
    end

    if event == "START_LOOT_ROLL" then
        C_Timer.After(0.1, UpdateRollArrows)
        return
    end

    -- Bags changed: verdicts are still valid, only the panel's "where does
    -- this go" answer needs a refresh (cheap, no cache wipe).
    if event == "BAG_UPDATE_DELAYED" then
        RefreshPaperDoll()
        RefreshMenuArrows()
        return
    end

    -- gear / level / talents: every cached verdict is stale
    WipeCache()
    wipe(fakeTalentCache)
    if MSC and MSC.CachedWeightsBySpec then wipe(MSC.CachedWeightsBySpec) end
    QueueRefresh()
end)

-- Item data arriving late (only debounce when a loot roll frame is actually visible)
local rollTimerPending = false
local function AnyRollFrameShown()
    for i = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
        local f = _G["GroupLootFrame" .. i]
        if f and f:IsShown() then return true end
    end
    return false
end

local itemEvents = CreateFrame("Frame")
itemEvents:RegisterEvent("GET_ITEM_INFO_RECEIVED")
itemEvents:SetScript("OnEvent", function()
    if rollTimerPending or not AnyRollFrameShown() then return end
    rollTimerPending = true
    C_Timer.After(0.15, function()
        rollTimerPending = false
        UpdateRollArrows()
    end)
end)

-- -------------------------------------------------------------
-- Slash command
-- -------------------------------------------------------------
local function DumpLines()
    local out = {}
    local function add(s) out[#out + 1] = s end
    add("Sharpie 三系箭头模块 v1.2")
    add("主插件: " .. (MSC and "loaded" or "NOT loaded"))
    add(string.format("Enabled=%s Bag=%s Roll=%s Menu=%s Panel=%s Tooltip=%s",
        tostring(DB.Enabled), tostring(DB.BagArrows), tostring(DB.RollArrows),
        tostring(DB.MenuArrows), tostring(DB.PanelArrows), tostring(DB.TooltipLine)))
    add(string.format("ItemRack=%s 菜单hook=%s",
        tostring(_G.ItemRackForever ~= nil), tostring(menuHooked)))
    local cls = MSC and MSC.CurrentClass
    add("职业: " .. (cls and cls.Name or "?") .. "  等级: " .. tostring(UnitLevel("player")))
    for _, row in ipairs(ROWS) do
        local fake = FakeTalents(row.role)
        local points = 0
        for _, t in ipairs(fake or {}) do points = points + (t.rank or 0) end
        local key = (MSC and MSC.ResolveTrackedProfile and MSC.ResolveTrackedProfile(row.key)) or row.key
        add(string.format("  %s %s -> %s | build=%d点", row.label, row.tag, key, points))
    end
    add("最近判定:")
    for i = #recent, math.max(1, #recent - 19), -1 do
        local link = recent[i]
        local r = verdictCache[link]
        local name = (GetItemInfo(link))
        local verdict = "-"
        local detail = ""
        if r and r.verdict then
            verdict = r.verdict
            local t = {}
            for _, tag in ipairs(r.tags) do t[#t + 1] = tag end
            detail = table.concat(t, "+")
        elseif r then
            verdict = "no-upgrade"
        end
        add(string.format("  %s => %s %s", tostring(name), verdict, detail))
    end
    return out
end

local function ShowDump(text)
    if _G.AddonDebugBoardLog then pcall(_G.AddonDebugBoardLog, "SharpieSpecArrows", text) end
    -- BugSack's scroll text is a multi-line EditBox: select all, copy with Cmd/Ctrl+C
    local ok = false
    if _G.BugSack and _G.BugSack.OpenSack then
        pcall(function()
            _G.BugSack:OpenSack()
            local eb = _G.BugSackScrollText
            if eb and eb.SetText then
                eb:SetText(text)
                eb:SetCursorPosition(0)
                eb:HighlightText()
                eb:SetFocus()
                if eb.GetStringHeight and eb.SetHeight then
                    eb:SetHeight(math.max(200, eb:GetStringHeight() + 20))
                end
                ok = true
            end
        end)
    end
    if not ok then
        -- fall back to a plain scroll box
        if not SGA.DumpBox then
            local f = CreateFrame("Frame", "SGADumpBox", UIParent)
            f:SetSize(560, 420)
            f:SetPoint("CENTER")
            f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
                edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32,
                edgeSize = 32, insets = { left = 8, right = 8, top = 8, bottom = 8 } })
            f:EnableMouse(true)
            f:SetMovable(true)
            f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart", f.StartMoving)
            f:SetScript("OnDragStop", f.StopMovingOrSizing)
            f:SetFrameStrata("DIALOG")

            local scroll = CreateFrame("ScrollFrame", "SGADumpScroll", f, "UIPanelScrollFrameTemplate")
            scroll:SetPoint("TOPLEFT", 16, -16)
            scroll:SetPoint("BOTTOMRIGHT", -34, 52)

            local eb = CreateFrame("EditBox", nil, scroll)
            eb:SetMultiLine(true)
            eb:SetAutoFocus(false)
            eb:SetFontObject(ChatFontNormal)
            eb:SetWidth(480)
            eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
            scroll:SetScrollChild(eb)
            f.editBox = eb

            local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
            close:SetSize(100, 22)
            close:SetPoint("BOTTOMRIGHT", -16, 16)
            close:SetText("关闭")
            close:SetScript("OnClick", function() f:Hide() end)
            SGA.DumpBox = f
        end
        SGA.DumpBox.editBox:SetText(text)
        SGA.DumpBox:Show()
        SGA.DumpBox.editBox:SetFocus()
        SGA.DumpBox.editBox:HighlightText()
    end
end

SLASH_SHARPIESPECARROWS1 = "/sgjarrows"
SLASH_SHARPIESPECARROWS2 = "/sga"
SlashCmdList["SHARPIESPECARROWS"] = function(msg)
    msg = (msg or ""):lower()
    if not DB then InitDB() end

    if msg == "copy" or msg == "bug" then
        ShowDump(table.concat(DumpLines(), "\n"))
        return
    end
    if msg == "on" or msg == "off" then
        DB.Enabled = (msg == "on")
        WipeCache()
        BagRefresh()
        UpdateRollArrows()
        RefreshPaperDoll()
        RefreshMenuArrows()
        print("|cff00ccff[三系箭头]|r " .. (DB.Enabled and "开" or "关"))
        return
    end
    if msg == "bag on" then DB.BagArrows = true BagRefresh() return end
    if msg == "bag off" then DB.BagArrows = false BagRefresh() return end
    if msg == "roll on" then DB.RollArrows = true UpdateRollArrows() return end
    if msg == "roll off" then DB.RollArrows = false UpdateRollArrows() return end
    if msg == "panel on" then DB.PanelArrows = true RefreshPaperDoll() return end
    if msg == "panel off" then DB.PanelArrows = false RefreshPaperDoll() return end
    if msg == "menu on" then DB.MenuArrows = true RefreshMenuArrows() return end
    if msg == "menu off" then DB.MenuArrows = false PaintMenuArrows() return end
    if msg == "tip on" then DB.TooltipLine = true return end
    if msg == "tip off" then DB.TooltipLine = false return end

    for _, line in ipairs(DumpLines()) do print(line) end
    print("|cff888888  /sgjarrows copy  -> 输出到 BugSack  /sgjarrows on|off|r")
end
