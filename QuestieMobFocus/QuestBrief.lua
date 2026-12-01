local _, addon = ...

local function CleanText(text)
    if (issecretvalue and issecretvalue(text)) or type(text) ~= "string" then return end
    text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%$[Bb]", "\n")
    text = text:match("^%s*(.-)%s*$")
    if text ~= "" then return text end
end

local function LocalizedText(text)
    text = CleanText(text)
    if not text or not GetLocale or GetLocale() ~= "zhCN" then return text end
    if text:find("[\229-\233][\128-\191][\128-\191]")
        or text:find("\228[\184-\191][\128-\191]") then return text end
end

local function TargetName(target)
    if not target.Kind and target.Id and UnitGUID and UnitName and addon.GetCreatureId(UnitGUID("target")) == target.Id then
        local name = LocalizedText(UnitName("target"))
        if name then return name end
    end
    return LocalizedText(target.Name) or "该目标暂无简中名称"
end

-- Display-only notes from the localized quest log. Do not substitute these
-- labels into the exact NPC targeting macro.
local questRoutes = {
    [95568] = {
        location = "海加尔山东边的荒野",
        object = "红色或黄色的小花",
        action = "采集 10 颗未受污染的种子。",
        finisher = "凯萨拉斯",
        note = "采齐后交给凯萨拉斯。",
    },
}

local function ShortText(text, limit)
    local count = 0
    -- Count UTF-8 leading bytes so Chinese characters aren't truncated mid-byte.
    for position in text:gmatch("()[^\128-\191]") do
        count = count + 1
        if count > limit then return text:sub(1, position - 1) .. "…" end
    end
    return text
end

local function Sentences(text)
    if not text then return function() end end
    for _, ending in ipairs({"。", "！", "？", "；"}) do
        text = text:gsub(ending, ending .. "\n")
    end
    text = text:gsub("([.!?;])%s+", "%1\n")
    return text:gmatch("[^\r\n]+")
end

local function ReadQuestText(questId)
    if not questId or type(GetQuestLogQuestText) ~= "function" then return end
    local getIndex = (C_QuestLog and C_QuestLog.GetLogIndexForQuestID) or GetQuestLogIndexByID
    if type(getIndex) ~= "function" then return end
    local index = getIndex(questId)
    if (issecretvalue and issecretvalue(index)) or type(index) ~= "number" or index <= 0 then return end
    local ok, description, objective = pcall(GetQuestLogQuestText, index)
    if not ok then
        if AddonDebugBoardLog then AddonDebugBoardLog("QuestieMobFocus", tostring(description)) end
        return
    end
    return CleanText(description), CleanText(objective)
end

local function MatchObjective(objective, index, target, text)
    if target.ObjectiveIndex then return (objective.NativeIndex or index) == target.ObjectiveIndex end
    if text:find(target.Name, 1, true) then return true end
    if not target.Id or type(objective.spawnList) ~= "table" then return false end
    for _, spawn in pairs(objective.spawnList) do
        if type(spawn) == "table" and spawn.Id == target.Id then return true end
    end
    return false
end

local function ObjectiveLines(quest, target)
    local matching, other, seen = {}, {}, {}
    for index, objective in ipairs(quest and quest.Objectives or {}) do
        if not objective.Completed then
            local text = LocalizedText(objective.Description)
            if text and not seen[text] then
                seen[text] = true
                local list = MatchObjective(objective, index, target, text) and matching or other
                list[#list + 1] = text:gsub("%s+", " ")
            end
        end
    end
    if target.ObjectiveIndex or #matching > 0 then return matching end
    return other
end

local noteWords = {
    "不要", "切勿", "只能", "方可", "才可以", "先使用", "出发前", "带上", "组队", "限时", "分钟内", "记得",
}

local function FindNotice(text, actions)
    for sentence in Sentences(text) do
        sentence = CleanText(sentence)
        if sentence then
            local duplicate
            for _, action in ipairs(actions) do
                if action:find(sentence, 1, true) or sentence:find(action, 1, true) then
                    duplicate = true
                    break
                end
            end
            if not duplicate then
                for _, word in ipairs(noteWords) do
                    if sentence:find(word, 1, true) then return sentence end
                end
            end
        end
    end
end

local function TargetLocation(target, zones, hbd)
    if not C_Map or type(C_Map.GetMapInfo) ~= "function" then return end
    local playerMap = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local map, x, y, candidates = addon.FindSpawn(target.Spawns, zones, hbd, function() return true end, playerMap)
    if map then
        local info = C_Map.GetMapInfo(map)
        local name = info and LocalizedText(info.name)
        if name then return ("%s（约 %.0f, %.0f）"):format(name, x * 100, y * 100) end
    elseif candidates then
        local names = {}
        for index = 1, math.min(2, #candidates) do
            local info = C_Map.GetMapInfo(candidates[index])
            local name = info and LocalizedText(info.name)
            if name then names[#names + 1] = name end
        end
        if #names > 0 then return table.concat(names, " / ") .. (#candidates > 2 and " 等" or "") end
    end
end

function addon.BuildQuestBrief(target, quest, zones, hbd)
    local route = GetLocale and GetLocale() == "zhCN" and quest and questRoutes[quest.Id]
    if route and not target.TurnIn then
        local objectives = ObjectiveLines(quest, target)
        return {{"去哪", route.location}, {"找什么", route.object},
            {"做什么", objectives[1] or route.action}, {"注意", route.note}}
    end

    local lines = {}
    local location = TargetLocation(target, zones, hbd)
    local area = not location and quest and not target.Kind and not target.TurnIn and LocalizedText(quest.zoneName)
    if location then
        lines[#lines + 1] = {"去哪", location}
    elseif area then
        lines[#lines + 1] = {"任务区域", area}
    else
        lines[#lines + 1] = {"去哪", "位置未收录"}
    end
    local actions = not target.TurnIn and ObjectiveLines(quest, target) or {}
    local label = target.Kind == "event" and "目标" or target.Kind == "item" and "任务物品"
        or target.Kind == "object" and "找什么" or "找谁"
    local itemName = LocalizedText(target.ItemName)
    local displayName = target.Kind and LocalizedText(target.Name)
    if not target.Kind then
        displayName = (route and target.TurnIn and route.finisher) or TargetName(target)
    elseif not displayName then
        -- The item or the live objective may be localized even when its source isn't.
        if itemName then label, displayName = "任务物品", itemName
        elseif actions[1] then label, displayName = "任务目标", actions[1] end
    end
    if displayName then lines[#lines + 1] = {label, ShortText(displayName, 44)} end
    if itemName and itemName ~= displayName then lines[#lines + 1] = {"取得", itemName} end
    if target.TurnIn then
        lines[#lines + 1] = {"做什么", "交付任务"}
        return lines
    end

    local description, objective = ReadQuestText(quest and quest.Id)
    description, objective = LocalizedText(description), LocalizedText(objective)
    if #actions == 0 then
        if not objective and quest and quest.enrichment and type(quest.enrichment.Description) == "table" then
            objective = LocalizedText(quest.enrichment.Description[1])
        end
        local first = Sentences(objective)()
        if first then actions[1] = first end
    end
    for index = 1, math.min(2, #actions) do
        if actions[index] ~= displayName then
            lines[#lines + 1] = {index == 1 and "做什么" or "还需", ShortText(actions[index], 44)}
        end
    end
    if #actions == 0 then
        lines[#lines + 1] = {"做什么", target.Contact and "查看任务日志中的 NPC 要求" or "查看任务日志中的目标要求"}
    end
    local notice = quest and quest.trackTimedQuest and "有时限，留意任务追踪器的倒计时。"
        or FindNotice(objective, actions) or FindNotice(description, actions)
    if notice then lines[#lines + 1] = {"注意", ShortText(notice, 44)} end
    return lines
end
