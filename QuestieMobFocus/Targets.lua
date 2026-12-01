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

-- World objects and locations cannot be selected with /targetexact. Keep their
-- IDs separate from creature IDs, including two different objects with the same name.
local function AddPlace(targets, seen, kind, id, name, spawns, index, itemName, turnIn)
    if type(name) ~= "string" or name == "" then return end
    local entries = seen.places[kind]
    if not entries then entries = {}; seen.places[kind] = entries end
    local key = id or index or name
    if entries[key] then return end
    entries[key] = true
    targets[#targets + 1] = {Kind = kind, SourceId = id, Name = name, Spawns = spawns,
        ObjectiveIndex = index, ItemName = itemName, TurnIn = turnIn}
end

local function AddObject(targets, seen, id, db, index, itemName, turnIn)
    if type(id) ~= "number" or id <= 0 or not db or type(db.GetObject) ~= "function" then return end
    local object = db:GetObject(id)
    if not object or type(object.name) ~= "string" or object.name == "" then return end
    AddPlace(targets, seen, "object", id, object.name, object.spawns, index, itemName, turnIn)
    return true
end

local function SpawnKind(spawn)
    if type(spawn) ~= "table" or type(spawn.Id) ~= "number" or spawn.Id <= 0 then return end
    if spawn.TooltipKey == "o_" .. spawn.Id then return "object" end
    if spawn.TooltipKey == "m_" .. spawn.Id or type(spawn.Hostile) == "boolean" then return "monster" end
end

local function AddSpawnTargets(targets, seen, objective, talkIcon, index, itemName)
    local sources = {}
    for _, spawn in pairs(objective.spawnList or {}) do
        if SpawnKind(spawn) and IsTargetName(spawn.Name) then sources[#sources + 1] = spawn end
    end
    table.sort(sources, function(a, b)
        if a.Id == b.Id then return SpawnKind(a) < SpawnKind(b) end
        return a.Id < b.Id
    end)
    for _, spawn in ipairs(sources) do
        if SpawnKind(spawn) == "object" then
            AddPlace(targets, seen, "object", spawn.Id, spawn.Name, spawn.Spawns, index, itemName)
        else
            local contact = spawn.Hostile ~= true or (talkIcon ~= nil and (spawn.Icon == talkIcon or objective.Icon == talkIcon))
            AddTarget(targets, seen.units, spawn.Id, spawn.Name, spawn.Spawns, contact)
        end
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
        return true
    end
    name = ReadContactName(label, counted, objective.Type)
    if name and not (name:find("[!?:]") or name:find("。", 1, true) or name:find("，", 1, true)
        or name:find("、", 1, true) or name:find("：", 1, true) or name:find("！", 1, true)
        or name:find("？", 1, true)) then
        AddTarget(targets, seen, nil, name, eventSpawns, true)
        return true
    end
end

local function QuestDetail(quest, db)
    if type(quest.enrichment) == "table" then return quest.enrichment end
    if type(quest.Id) == "number" and db and type(db.GetQuest) == "function"
        and not (quest.ObjectiveData and next(quest.ObjectiveData))
        and not (db.QuestPointers and not db.QuestPointers[quest.Id]) then
        return db.GetQuest(quest.Id) or quest
    end
    return quest
end

local function Finishers(quest, db)
    local group = quest.Finisher
    if not group or not (group.NPC or group.GameObject) then
        group = QuestDetail(quest, db).Finisher
    end
    return group or {}
end

function addon.HasFinisher(quest, db)
    local group = Finishers(quest, db)
    return db and ((db.GetNPC and group.NPC and next(group.NPC))
        or (db.GetObject and group.GameObject and next(group.GameObject))) ~= nil
end

local function HasItem(id)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    return count and count(id) > 0
end

function addon.RequiredItemsState(ids)
    local state = {}
    for i, id in ipairs(ids or {}) do state[i] = HasItem(id) and "1" or "0" end
    return table.concat(state)
end

local function AddItemSources(targets, seen, db, id, index, label, blockedSpawns)
    local item = type(id) == "number" and id > 0 and db and db.GetItem and db:GetItem(id)
    local name = item and item.name or label
    local found
    if item and not item.Hidden then
        for _, source in ipairs(item.Sources or {}) do
            if source.Type == "object" then
                if AddObject(targets, seen, source.Id, db, index, name) then found = true end
            elseif source.Type == "monster" then
                local npcName, spawns = ReadNPC(db, source.Id, blockedSpawns)
                if IsTargetName(npcName) then
                    found = true
                    AddTarget(targets, seen.units, source.Id, npcName, spawns, source.Vendor == true)
                end
            end
        end
    end
    if not found then AddPlace(targets, seen, "item", id, name, nil, index) end
end

local function AddLocations(targets, seen, objective, data, index, label)
    local added
    for _, spawn in pairs(objective.spawnList or {}) do
        if type(spawn) == "table" and not SpawnKind(spawn) and type(spawn.Spawns) == "table" and next(spawn.Spawns) then
            AddPlace(targets, seen, "event", nil, spawn.Name or label, spawn.Spawns, index)
            added = true
        end
    end
    if not added then
        AddPlace(targets, seen, "event", nil, label or data.Text, data.Coordinates or objective.Coordinates, index)
    end
end

local function AddObjective(targets, seen, objective, data, detail, index, db, talkIcon, blockedSpawns)
    local kind, id = data.Type or objective.Type, data.Id or objective.Id
    local label = ReadObjectiveLabel(objective.Description or data.Text)
    if AddSpawnTargets(targets, seen, objective, talkIcon, index, kind == "item" and label or nil) then return end
    if kind == "object" then
        if not AddObject(targets, seen, id, db, index) then
            AddPlace(targets, seen, "object", id, label, nil, index)
        end
    elseif kind == "item" then
        AddItemSources(targets, seen, db, id, index, label, blockedSpawns)
    elseif kind == "monster" or kind == "npc" or kind == "talk" or kind == "killcredit" then
        local hasNPC
        for _, npcId in ipairs(data.IdList or {id}) do
            local name, spawns = ReadNPC(db, npcId, blockedSpawns)
            if IsTargetName(name) then
                hasNPC = true
                AddTarget(targets, seen.units, npcId, name, spawns, kind == "npc" or kind == "talk")
            end
        end
        if not hasNPC and kind ~= "killcredit" then
            AddContact(targets, seen.units, objective, detail, db, blockedSpawns)
        end
    elseif kind == "event" or kind == "log" or objective.isSpecial then
        local coords = data.Coordinates or (kind == "event" and detail.triggerEnd and detail.triggerEnd[2])
        if not AddContact(targets, seen.units, objective, detail, db, blockedSpawns, coords) then
            AddLocations(targets, seen, objective, data, index, label)
        end
    end
end

function addon.GetTargets(quest, db, talkIcon, blockedSpawns, turnIn)
    local targets, seen = {}, {units = {}, places = {}}
    if turnIn then
        local group = Finishers(quest, db)
        for _, id in ipairs(group.NPC or {}) do
            local name, spawns = ReadNPC(db, id, blockedSpawns)
            AddTarget(targets, seen.units, id, name, spawns, true, true)
        end
        for _, id in ipairs(group.GameObject or {}) do AddObject(targets, seen, id, db, nil, nil, true) end
        return targets
    end
    if quest.objectivesLoaded == false then return targets end
    local detail = QuestDetail(quest, db)
    local byIndex, required = {}, {}
    for _, id in ipairs(detail.requiredSourceItems or {}) do required[id] = true end
    for i, objective in ipairs(quest.Objectives or {}) do
        local index = objective.NativeIndex or i
        byIndex[index] = objective
        if not objective.Completed then
            local data = detail.ObjectiveData and detail.ObjectiveData[index] or objective
            AddObjective(targets, seen, objective, data, detail, index, db, talkIcon, blockedSpawns)
        end
    end
    -- Questie keys these by item ID or correction index; sort to keep buttons stable across refreshes.
    local specials, keys = detail.SpecialObjectives or {}, {}
    for key in pairs(specials) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local objective = specials[key]
        local index = objective.RealObjectiveIndex
        if not objective.Completed and (not index or index <= 0 or (byIndex[index] and not byIndex[index].Completed))
            and not (objective.Type == "item" and required[objective.Id] and HasItem(objective.Id)) then
            AddObjective(targets, seen, objective, objective, detail, index, db, talkIcon, blockedSpawns)
        end
    end
    return targets, detail.requiredSourceItems
end

function addon.GetCreatureId(guid)
    if (issecretvalue and issecretvalue(guid)) or type(guid) ~= "string" then return end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

function addon.MatchesTarget(target, unit, id, name)
    if target.Kind then return false end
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
