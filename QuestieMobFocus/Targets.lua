local _, addon = ...

function addon.GetTargets(quest)
    local targets, seen = {}, {}
    if type(quest.Objectives) ~= "table" then return targets end
    for _, objective in ipairs(quest.Objectives) do
        if type(objective) == "table" and not objective.Completed and type(objective.spawnList) == "table" then
            local sources = {}
            for _, spawn in pairs(objective.spawnList) do
                if type(spawn) == "table" and spawn.Hostile == true and type(spawn.Id) == "number" and type(spawn.Name) == "string"
                    and #spawn.Name > 0 and #spawn.Name <= 160 and not spawn.Name:find("[%c;%[%]]") then
                    sources[#sources + 1] = spawn
                end
            end
            table.sort(sources, function(a, b) return a.Id < b.Id end)
            for _, spawn in ipairs(sources) do
                if not seen[spawn.Id] then
                    seen[spawn.Id] = true
                    targets[#targets + 1] = spawn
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

function addon.FindSpawn(spawns, zones, hbd, canSetWaypoint)
    if type(spawns) ~= "table" or not zones or not zones.GetUiMapIdByAreaId then return end
    local playerX, playerY, playerInstance
    if hbd and hbd.GetPlayerWorldPosition and hbd.GetWorldCoordinatesFromZone then
        playerX, playerY, playerInstance = hbd:GetPlayerWorldPosition()
    end

    local bestMap, bestX, bestY, bestDistance
    for areaId, points in pairs(spawns) do
        local mapId = zones:GetUiMapIdByAreaId(areaId)
        if mapId and type(points) == "table" and canSetWaypoint(mapId) then
            for _, point in ipairs(points) do
                local x, y
                if type(point) == "table" then x, y = point[1], point[2] end
                if type(x) == "number" and type(y) == "number" and x > 0 and x <= 100 and y > 0 and y <= 100 then
                    x, y = x / 100, y / 100
                    local distance = math.huge
                    if playerX and playerY and playerInstance then
                        local worldX, worldY, instance = hbd:GetWorldCoordinatesFromZone(x, y, mapId)
                        if worldX and worldY and instance == playerInstance then
                            distance = (worldX - playerX)^2 + (worldY - playerY)^2
                        end
                    end
                    if not bestMap or distance < bestDistance or (distance == bestDistance and mapId < bestMap) then
                        bestMap, bestX, bestY, bestDistance = mapId, x, y, distance
                    end
                end
            end
        end
    end
    return bestMap, bestX, bestY
end
