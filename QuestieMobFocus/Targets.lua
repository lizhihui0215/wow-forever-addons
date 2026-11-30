local _, addon = ...

local function IsTargetName(name)
    return not (issecretvalue and issecretvalue(name))
        and type(name) == "string" and #name > 0 and #name <= 160 and not name:find("[%c|;%[%]]")
end

local function QuestNPCs(group)
    return type(group) == "table" and type(group.NPC) == "table" and group.NPC or nil
end

function addon.GetFinisherNPCs(quest)
    local own = QuestNPCs(quest.Finisher)
    if own or type(quest.enrichment) ~= "table" then return own end
    return QuestNPCs(quest.enrichment.Finisher)
end

local function AddTarget(targets, seen, id, name, spawns, contact, turnIn)
    local key = id or name
    if not IsTargetName(name) or seen[key] then return end
    local namedIndex = seen[name]
    local index = namedIndex and not targets[namedIndex].Id and namedIndex or #targets + 1
    targets[index] = {Id = id, Name = name, Spawns = spawns, Contact = contact, TurnIn = turnIn}
    seen[key], seen[name] = index, index
end

local function ReadNPC(db, id, blockedSpawns)
    if type(id) ~= "number" or id <= 0 or type(db) ~= "table" or type(db.GetNPC) ~= "function" then return end
    local npc = db:GetNPC(id)
    if type(npc) ~= "table" then return end
    if blockedSpawns and blockedSpawns[id] then return npc.name end
    return npc.name, npc.spawns
end

local function AddSpawnTargets(targets, seen, objective, talkIcon)
    local sources = {}
    if type(objective.spawnList) == "table" then
        for _, spawn in pairs(objective.spawnList) do
            if type(spawn) == "table" and type(spawn.Id) == "number" and spawn.Id > 0
                and (type(spawn.Hostile) == "boolean" or spawn.TooltipKey == "m_" .. spawn.Id) and IsTargetName(spawn.Name) then
                sources[#sources + 1] = spawn
            end
        end
    end
    table.sort(sources, function(a, b) return a.Id < b.Id end)
    for _, spawn in ipairs(sources) do
        local contact = spawn.Hostile ~= true or (talkIcon ~= nil and (spawn.Icon == talkIcon or objective.Icon == talkIcon))
        AddTarget(targets, seen, spawn.Id, spawn.Name, spawn.Spawns, contact)
    end
    return #sources > 0
end

local contactPatterns = {
    "^与%s*(.+)%s*交谈$", "^和%s*(.+)%s*交谈$", "^与%s*(.+)%s*对话$", "^和%s*(.+)%s*对话$",
    "^与%s*(.+)%s*谈话$", "^和%s*(.+)%s*谈话$",
    "^向%s*(.+)%s*复命$", "^护送%s*(.+)$", "^跟随%s*(.+)$", "^保护%s*(.+)$",
    "^[Ss]peak to (.+)$", "^[Tt]alk to (.+)$", "^[Ee]scort (.+)$", "^[Ff]ollow (.+)$", "^[Pp]rotect (.+)$",
}

local function ReadObjectiveLabel(text)
    if (issecretvalue and issecretvalue(text)) or type(text) ~= "string" then return end
    local label = text:match("^(.-)%s*:%s*%d+%s*/%s*%d+%s*$")
        or text:match("^(.-)%s*：%s*%d+%s*/%s*%d+%s*$")
        or text:match("^%s*%d+%s*/%s*%d+%s+(.+)$")
        or text:match("^(.-)%s+%d+%s*/%s*%d+%s*$")
    return (label or text):match("^%s*(.-)%s*$"), label ~= nil
end

local function ReadContactName(label, counted, objectiveType)
    if not label then return end
    for _, pattern in ipairs(contactPatterns) do
        local name = label:match(pattern)
        if name then return name:match("^%s*(.-)%s*$") end
    end
    if objectiveType == "npc" or objectiveType == "talk" or (counted and label:find("·", 1, true)) then
        return label
    end
    if objectiveType == "monster" and counted then
        return (label:gsub("^消灭%s*", ""):gsub("^击杀%s*", ""):gsub(" slain$", ""):gsub(" killed$", ""))
    end
end

local function MatchContact(ids, label, db, blockedSpawns)
    if type(ids) ~= "table" then return end
    for _, id in ipairs(ids) do
        local name, spawns = ReadNPC(db, id, blockedSpawns)
        if IsTargetName(name) and label:find(name, 1, true) then return id, name, spawns end
    end
end

local function AddContact(targets, seen, objective, detail, db, blockedSpawns, eventSpawns)
    local label, counted = ReadObjectiveLabel(objective.Description)
    if not label then return end
    -- Event rows often lack creature IDs. Reuse a quest participant when the live label names one.
    local id, name, spawns = MatchContact(QuestNPCs(detail.Starts), label, db, blockedSpawns)
    if not id then
        id, name, spawns = MatchContact(QuestNPCs(detail.Finisher), label, db, blockedSpawns)
    end
    local previous = detail.preQuestSingle or detail.preQuestGroup
    if not id and type(previous) == "table" and type(db) == "table" and type(db.QueryQuestSingle) == "function" then
        for _, questId in ipairs(previous) do
            if type(questId) == "number" and questId > 0 then
                local finishedBy = db.QueryQuestSingle(questId, "finishedBy")
                id, name, spawns = MatchContact(type(finishedBy) == "table" and finishedBy[1], label, db, blockedSpawns)
                if id then break end
            end
        end
    end
    if id then
        AddTarget(targets, seen, id, name, spawns or eventSpawns, true)
        return
    end
    name = ReadContactName(label, counted, objective.Type)
    if name and not (name:find("[!?:]") or name:find("。", 1, true) or name:find("，", 1, true)
        or name:find("、", 1, true) or name:find("：", 1, true) or name:find("！", 1, true)
        or name:find("？", 1, true)) then
        AddTarget(targets, seen, nil, name, eventSpawns, true)
    end
end

function addon.GetTargets(quest, db, talkIcon, blockedSpawns, turnIn)
    local targets, seen, objectivesByIndex = {}, {}, {}
    local detail = type(quest.enrichment) == "table" and quest.enrichment or quest
    if turnIn then
        for _, id in ipairs(addon.GetFinisherNPCs(quest) or {}) do
            local name, spawns = ReadNPC(db, id, blockedSpawns)
            AddTarget(targets, seen, id, name, spawns, true, true)
        end
        return targets
    end
    if quest.objectivesLoaded == false then return targets end
    if detail == quest and not quest.ObjectiveData and type(quest.Id) == "number"
        and type(db) == "table" and type(db.GetQuest) == "function" then
        local entry = db.GetQuest(quest.Id)
        if type(entry) == "table" then detail = entry end
    end
    local metadata = detail.ObjectiveData
    for index, objective in ipairs(type(quest.Objectives) == "table" and quest.Objectives or {}) do
        if type(objective) == "table" then
            local nativeIndex = objective.NativeIndex or index
            objectivesByIndex[nativeIndex] = objective
            if not objective.Completed and not AddSpawnTargets(targets, seen, objective, talkIcon) then
                local data = type(metadata) == "table" and metadata[nativeIndex]
                local kind = type(data) == "table" and data.Type or objective.Type
                if kind == "monster" or kind == "npc" or kind == "talk" or kind == "killcredit" then
                    local ids = type(data) == "table" and data.IdList
                    if type(ids) ~= "table" then ids = {objective.Id or (type(data) == "table" and data.Id)} end
                    local hasNPC
                    for _, id in ipairs(ids) do
                        local name, spawns = ReadNPC(db, id, blockedSpawns)
                        if IsTargetName(name) then
                            hasNPC = true
                            AddTarget(targets, seen, id, name, spawns, kind == "npc" or kind == "talk")
                        end
                    end
                    if not hasNPC and kind ~= "killcredit" then
                        AddContact(targets, seen, objective, detail, db, blockedSpawns)
                    end
                elseif kind == "event" or kind == "log" then
                    local eventSpawns = kind == "event" and type(detail.triggerEnd) == "table" and detail.triggerEnd[2] or nil
                    AddContact(targets, seen, objective, detail, db, blockedSpawns, eventSpawns)
                end
            end
        end
    end
    local special = type(detail.SpecialObjectives) == "table" and detail.SpecialObjectives
    if special then
        for _, objective in pairs(special) do
            if type(objective) == "table" and not objective.Completed then
                local index = objective.RealObjectiveIndex
                local related = objectivesByIndex[index]
                if type(index) ~= "number" or index <= 0 or (related and not related.Completed) then
                    AddSpawnTargets(targets, seen, objective, talkIcon)
                end
            end
        end
    end
    return targets
end

function addon.GetCreatureId(guid)
    if (issecretvalue and issecretvalue(guid)) or type(guid) ~= "string" then return end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

function addon.MatchesTarget(target, unit, id, name)
    if target.Id then
        return (id or addon.GetCreatureId(UnitGUID(unit))) == target.Id
    end
    if name == nil then name = UnitName(unit) end
    return IsTargetName(name) and name == target.Name
end

function addon.FindSpawn(spawns, zones, hbd, canSetWaypoint, playerMap)
    if type(spawns) ~= "table" or not zones or not zones.GetUiMapIdByAreaId then return end
    local playerX, playerY, playerWorld
    local canMeasure = hbd and hbd.GetPlayerWorldPosition and hbd.GetWorldCoordinatesFromZone
    if canMeasure then playerX, playerY, playerWorld = hbd:GetPlayerWorldPosition() end
    canMeasure = canMeasure and playerX and playerY and playerWorld ~= nil

    local nearest, sameMap, mapPoints = nil, nil, {}
    local function AddPoint(mapId, x, y)
        if not mapId or type(x) ~= "number" or type(y) ~= "number"
            or not (x >= 0 and x <= 100 and y >= 0 and y <= 100) or not canSetWaypoint(mapId) then return end
        x, y = x / 100, y / 100
        local point = {map = mapId, x = x, y = y}
        local previous = mapPoints[mapId]
        if not previous or x < previous.x or (x == previous.x and y < previous.y) then
            mapPoints[mapId] = point
            if mapId == playerMap then sameMap = point end
        end
        if canMeasure then
            local worldX, worldY, world = hbd:GetWorldCoordinatesFromZone(x, y, mapId)
            if worldX and worldY and world == playerWorld then
                point.distance = (worldX - playerX)^2 + (worldY - playerY)^2
                if not nearest or point.distance < nearest.distance
                    or (point.distance == nearest.distance and (mapId < nearest.map
                        or (mapId == nearest.map and (x < nearest.x or (x == nearest.x and y < nearest.y))))) then
                    nearest = point
                end
            end
        end
    end

    for areaId, points in pairs(spawns) do
        local mapId = zones:GetUiMapIdByAreaId(areaId)
        if type(points) == "table" then
            local needsEntrance
            for _, point in ipairs(points) do
                if type(point) == "table" then
                    if point[1] == -1 or point[2] == -1 then
                        needsEntrance = true
                    else
                        AddPoint(mapId, point[1], point[2])
                    end
                end
            end
            if needsEntrance and type(zones.GetDungeonLocation) == "function" then
                for _, entrance in pairs(zones:GetDungeonLocation(areaId) or {}) do
                    AddPoint(zones:GetUiMapIdByAreaId(entrance[1]), entrance[2], entrance[3])
                end
            end
        end
    end
    local point = nearest or sameMap
    if not point then
        local maps = {}
        for mapId in pairs(mapPoints) do maps[#maps + 1] = mapId end
        if #maps > 1 then table.sort(maps); return nil, nil, nil, maps end
        point = mapPoints[maps[1]]
    end
    if point then return point.map, point.x, point.y end
end
