if GetLocale() ~= "zhCN" then return end

local function ApplyFDJLocale()
    local FDJ = _G.ForeverDungeonJournal_NS
    local DATA = _G.MyCNLocale_FDJ_Data
    if type(FDJ) ~= "table" or type(DATA) ~= "table" then return end

    -- 1. Patch UI locale strings (FDJ.Locales.zhCN)
    FDJ.Locales = FDJ.Locales or {}
    FDJ.Locales.zhCN = FDJ.Locales.zhCN or {}
    for k, v in pairs(DATA.ui or {}) do
        if FDJ.Locales.zhCN[k] == nil or FDJ.Locales.zhCN[k] == k then
            FDJ.Locales.zhCN[k] = v
        end
    end

    -- 2. Patch ContentLocales.zhCN (dungeons, slotParts, bosses, places)
    FDJ.ContentLocales = FDJ.ContentLocales or {}
    local oldContent = FDJ.ContentLocales.zhCN or {}
    -- Create a fresh top-level table reference so Localization.lua's plainMapCache invalidates
    local content = {}
    for k, v in pairs(oldContent) do content[k] = v end
    content.dungeons = content.dungeons or {}
    content.slotParts = content.slotParts or {}
    content.bosses = content.bosses or {}
    content.places = content.places or {}
    content.quests = content.quests or {}

    for dName, dInfo in pairs(DATA.dungeons or {}) do
        local cur = content.dungeons[dName]
        if type(cur) ~= "table" then cur = {} content.dungeons[dName] = cur end
        if dInfo.name and (not cur.name or cur.name == dName) then cur.name = dInfo.name end
        if dInfo.location then cur.location = dInfo.location end
        if dInfo.description then cur.description = dInfo.description end
    end

    for k, v in pairs(DATA.slotParts or {}) do
        content.slotParts[k] = v
    end

    for k, v in pairs(DATA.places or {}) do
        content.places[k] = v
    end
    for k, v in pairs(DATA.notes or {}) do
        content.places[k] = v
    end
    for k, v in pairs(DATA.warnings or {}) do
        content.places[k] = v
    end
    for k, v in pairs(DATA.labels or {}) do
        content.places[k] = v
    end
    for k, v in pairs(DATA.details or {}) do
        content.places[k] = v
    end
    for k, v in pairs(DATA.sourceTips or {}) do
        content.places[k] = v
    end
    for id, fields in pairs(DATA.quests or {}) do
        local quest = content.quests[id] or {}
        content.quests[id] = quest
        for field, translation in pairs(fields) do
            if not quest[field] or quest[field] == "" then quest[field] = translation end
        end
    end

    FDJ.ContentLocales.zhCN = content

    if type(FDJ.HomeLevelText) == "function" and not FDJ._MyCN_HomeLevelHooked then
        FDJ._MyCN_HomeLevelHooked = true
        local originalHomeLevelText = FDJ.HomeLevelText
        FDJ.HomeLevelText = function(level)
            local text = originalHomeLevelText(level)
            if FDJ.GetLanguage() == "zhCN" then
                return (text:gsub("^LV (%d[%d+%-–]*)$", "%1 级"))
            end
            return text
        end
    end

    -- 3. Override hardcoded English TBD banners in Core/Journal.lua
    if type(FDJ.ItemsTBDText) == "function" and not FDJ._MyCN_ItemsTBDHooked then
        FDJ._MyCN_ItemsTBDHooked = true
        local origItemsTBD = FDJ.ItemsTBDText
        FDJ.ItemsTBDText = function(name)
            local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "zhCN"
            local txt = origItemsTBD(name)
            if lang == "zhCN" then
                if txt == "Full Items Data TBD" then return "完整掉落数据待补充" end
                if txt == "Items Data TBD" then return "掉落数据待补充" end
            end
            return txt
        end
    end

    if type(FDJ.UpdateQuestsTBD) == "function" and not FDJ._MyCN_QuestsTBDHooked then
        FDJ._MyCN_QuestsTBDHooked = true
        local origUpdateQuestsTBD = FDJ.UpdateQuestsTBD
        FDJ.UpdateQuestsTBD = function(...)
            origUpdateQuestsTBD(...)
            local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "zhCN"
            if lang == "zhCN" and FDJ.frame and FDJ.frame.questsTBD then
                local cur = FDJ.frame.questsTBD:GetText()
                if cur == "Full Quests TBD" then
                    FDJ.frame.questsTBD:SetText("完整任务数据待补充")
                end
            end
        end
    end

    -- 3b. Translate remaining hardcoded English UI labels on FDJ frames (Shared Loot, low % / Dungeon Journal)
    local Hub = _G.MyCNLocale
    local FDJ_HARDCODED = {
        ["Shared Loot, low %"] = "共享掉落，低概率",
        ["Dungeon Journal"] = "地下城手册",
        ["Dungeon Journal debug: press Ctrl+C to copy, then paste it to the author"] = "地下城手册调试日志：按 Ctrl+C（Mac 为 Cmd+C）复制后发给作者",
    }
    if Hub and FDJ.frame and not FDJ._MyCN_HardcodedHooked then
        FDJ._MyCN_HardcodedHooked = true
        FDJ.frame:HookScript("OnShow", function(self)
            C_Timer.After(0, function()
                if self:IsShown() then Hub.TranslateFrame(self, FDJ_HARDCODED) end
            end)
        end)
    end

    -- 4. Patch direct FDJ.DB display-only fields (rewardHeader, rareLabel, chestLabel, fightGroup)
    if type(FDJ.DB) == "table" then
        for _, dungeon in pairs(FDJ.DB) do
            if type(dungeon) == "table" then
                for _, boss in ipairs(dungeon.bosses or {}) do
                    if type(boss) == "table" then
                        if boss.rareLabel and DATA.rareLabels[boss.rareLabel] then
                            boss.rareLabel = DATA.rareLabels[boss.rareLabel]
                        end
                        if boss.chestLabel and DATA.misc[boss.chestLabel] then
                            boss.chestLabel = DATA.misc[boss.chestLabel]
                        end
                        if boss.fightGroup and DATA.misc[boss.fightGroup] then
                            boss.fightGroup = DATA.misc[boss.fightGroup]
                        end
                    end
                end
                for _, quest in ipairs(dungeon.quests or {}) do
                    if type(quest) == "table" then
                        if quest.rewardHeader and DATA.misc[quest.rewardHeader] then
                            quest.rewardHeader = DATA.misc[quest.rewardHeader]
                        end
                    end
                end
            end
        end
    end

    -- 5. Enhanced FDJ.LocalizeFreeText: protects "(15.4, 24)" coordinates & translates every segment cleanly
    local function TranslateSegment(seg)
        local clean = seg:gsub("^%s+", ""):gsub("%s+$", "")
        if clean == "" then return clean, false end
        local p = content.places
        if p[clean] then return p[clean], true end
        -- Handle trailing coordinate suffix like "Alterac Mountains (15.4, 24)" or "Westfall (56.4, 47.5)"
        local base, coord = clean:match("^(.-)%s*(%([%d%.]+,%s*[%d%.]+%))$")
        if base and p[base] then
            return p[base] .. " " .. coord, true
        end
        -- Handle parenthetical suffix like "Stormwind (Alliance)"
        local base2, paren = clean:match("^(.-)%s*%(([^%)]+)%)$")
        if base2 and (p[base2] or p[paren]) then
            local tb = p[base2] or base2
            local tp = p[paren] or paren
            return tb .. "（" .. tp .. "）", true
        end
        return clean, false
    end

    local function SmartLocalizeFreeText(value)
        if type(value) ~= "string" or value == "" then return value end
        local p = content.places
        if p[value] then return p[value] end

        -- Protect coordinates "(x, y)" from comma splitting
        local coords = {}
        local protected = value:gsub("%(([%d%.]+),%s*([%d%.]+)%)", function(a, b)
            coords[#coords + 1] = "(" .. a .. ", " .. b .. ")"
            return "@@COORD" .. #coords .. "@@"
        end)

        local function Restore(s)
            return (s:gsub("@@COORD(%d+)@@", function(idx)
                return coords[tonumber(idx)] or ""
            end))
        end

        local function TranslateList(text)
            local restored = Restore(text)
            if p[restored] then return p[restored], true end
            local parts, changed = {}, false
            for part in text:gmatch("([^,]+)") do
                local t, c = TranslateSegment(Restore(part))
                if c then changed = true end
                parts[#parts + 1] = t
            end
            if changed then
                return table.concat(parts, "，"), true
            end
            return restored, false
        end

        local dash = " \226\128\148 "
        if protected:find(dash, 1, true) then
            local out, changed, rest = {}, false, protected
            while true do
                local i = rest:find(dash, 1, true)
                local piece = i and rest:sub(1, i - 1) or rest
                local t, c = TranslateList(piece)
                out[#out + 1] = t
                changed = changed or c
                if not i then break end
                rest = rest:sub(i + #dash)
            end
            if changed then return table.concat(out, dash) end
            return value
        end

        local t, changed = TranslateList(protected)
        if changed then return t end
        return value
    end

    if type(FDJ.LocalizeFreeText) == "function" and not FDJ._MyCN_FreeTextHooked then
        FDJ._MyCN_FreeTextHooked = true
        local origFreeText = FDJ.LocalizeFreeText
        FDJ.LocalizeFreeText = function(value)
            local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "zhCN"
            if lang ~= "zhCN" or type(value) ~= "string" or value == "" then
                return origFreeText(value)
            end
            -- Try our smart translator first
            local t = SmartLocalizeFreeText(value)
            if t ~= value then return t end
            return origFreeText(value)
        end
    end

    if type(FDJ.LocalizeQuestField) == "function" and not FDJ._MyCN_QuestFieldHooked then
        FDJ._MyCN_QuestFieldHooked = true
        local origQuestField = FDJ.LocalizeQuestField
        FDJ.LocalizeQuestField = function(questID, field, fallback)
            local lang = FDJ.GetLanguage and FDJ.GetLanguage() or "zhCN"
            local res = origQuestField(questID, field, fallback)
            if lang ~= "zhCN" or type(res) ~= "string" or res == "" then
                return res
            end
            if field == "note" then
                if DATA.notes[res] then return DATA.notes[res] end
                -- Handle notes that had "Optional introductory quest:" stripped or appended
                local stripped = res:gsub("%s*Optional introductory quest:%s*$", "")
                if stripped ~= res then
                    local baseT = DATA.notes[stripped] or DATA.notes[res]
                    if baseT then return baseT end
                    return stripped .. "\n\n可选前置引导任务："
                end
            elseif field == "warning" then
                if DATA.warnings[res] then return DATA.warnings[res] end
            elseif field == "pickup" or field == "turnin" then
                local t = SmartLocalizeFreeText(res)
                if t ~= res then return t end
            end
            return res
        end
    end

    -- 6. Live Client NPC Name Learner for ALL NPCs in FDJ.ARROW_NPC_IDS
    if not FDJ._MyCN_NpcLearnerStarted and type(FDJ.ARROW_NPC_IDS) == "table" then
        FDJ._MyCN_NpcLearnerStarted = true

        local function Plain(v)
            if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
            return v
        end

        local function GoodName(name)
            name = Plain(name)
            if type(name) ~= "string" or name == "" then return nil end
            if name == UNKNOWNOBJECT or name == UNKNOWN or name == RETRIEVING_DATA or name == RETRIEVING_ITEM_INFO then return nil end
            return name
        end

        local scanTip
        local function QueryNpcName(npcID)
            local link = ("unit:Creature-0-0-0-0-%d-0000000000"):format(npcID)
            if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
                local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
                local line = ok and type(data) == "table" and type(data.lines) == "table" and data.lines[1]
                if type(line) == "table" then
                    if line.leftText == nil and TooltipUtil and TooltipUtil.SurfaceArgs then pcall(TooltipUtil.SurfaceArgs, line) end
                    return GoodName(line.leftText)
                end
                return nil
            end
            if not CreateFrame then return nil end
            if not scanTip then
                scanTip = CreateFrame("GameTooltip", "MyCNLocale_FDJ_NpcScan", UIParent, "GameTooltipTemplate")
            end
            local ok = pcall(function()
                scanTip:SetOwner(UIParent, "ANCHOR_NONE")
                scanTip:ClearLines()
                scanTip:SetHyperlink(link)
            end)
            local fs = ok and _G["MyCNLocale_FDJ_NpcScanTextLeft1"]
            local name = fs and fs.GetText and GoodName(fs:GetText())
            scanTip:Hide()
            return name
        end

        local function LearnArrowNpcs(pass)
            local list = {}
            for engName, npcID in pairs(FDJ.ARROW_NPC_IDS) do
                if type(engName) == "string" and tonumber(npcID) then
                    list[#list + 1] = { name = engName, id = tonumber(npcID) }
                end
            end
            local idx, missing = 0, 0
            local function Step()
                for _ = 1, 20 do
                    idx = idx + 1
                    local entry = list[idx]
                    if not entry then
                        if missing > 0 and pass < 3 and C_Timer and C_Timer.After then
                            C_Timer.After(pass == 1 and 15 or 45, function() LearnArrowNpcs(pass + 1) end)
                        end
                        return
                    end
                    local cn = QueryNpcName(entry.id)
                    if cn then
                        content.places[entry.name] = cn
                    else
                        missing = missing + 1
                    end
                end
                if C_Timer and C_Timer.After then
                    C_Timer.After(0.1, Step)
                else
                    Step()
                end
            end
            Step()
        end

        if C_Timer and C_Timer.After then
            C_Timer.After(2, function() LearnArrowNpcs(1) end)
        else
            LearnArrowNpcs(1)
        end
    end
end

ApplyFDJLocale()
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
    ApplyFDJLocale()
    self:UnregisterAllEvents()
end)
