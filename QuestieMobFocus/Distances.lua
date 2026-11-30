local _, addon = ...

local UNKNOWN_DISTANCE = 500000 -- Questie adds this offset for targets on a different world map.

local function FormatDistance(distance)
    if distance >= 1000 then
        return ("|cff8bdfdb%.1f千码|r"):format(distance / 1000)
    end
    return ("|cff8bdfdb%d码|r"):format(math.floor(distance + 0.5))
end

local function GoalStage(quest)
    local stage = { tostring(quest.completionState), tostring(quest.isComplete), tostring(quest.objectivesLoaded) }
    for _, objective in ipairs(quest.Objectives or {}) do
        local done = objective.Completed or (objective.Needed and objective.Collected == objective.Needed)
        stage[#stage + 1] = done and "1" or "0"
        stage[#stage + 1] = tostring(objective.NativeIndex or objective.Index)
    end
    return table.concat(stage, ":")
end

function addon.SetupDistanceRefresh(loader, tracker, pool, refreshSelected)
    local distanceUtils = loader:ImportModule("DistanceUtils")
    local layout = loader:ImportModule("TrackerLayout")
    local builder = loader:ImportModule("LineBuilder")
    local hbd = loader:ImportModule("HBD")
    if type(distanceUtils) ~= "table" or type(distanceUtils.GetNearestSpawnForQuest) ~= "function"
        or type(layout) ~= "table" or type(layout.GetBaseFrame) ~= "function"
        or type(builder) ~= "table" or type(builder.AddTitle) ~= "function"
        or type(hbd) ~= "table" or type(hbd.GetPlayerWorldPosition) ~= "function"
        or type(tracker.Update) ~= "function" or type(pool.ResetLinesForChange) ~= "function" then
        return
    end

    local measurements = {}
    local nativeMeasure = distanceUtils.GetNearestSpawnForQuest
    local requested, measuring, button, redrawNeeded, redrawQueued
    local batchCount, lastBatchCount = 0, 0

    local function RequestRedraw()
        redrawNeeded = true
        if redrawQueued or InCombatLockdown() then return end
        redrawQueued = true
        C_Timer.After(0, function()
            redrawQueued = nil
            if redrawNeeded and not InCombatLockdown() then
                redrawNeeded = nil
                tracker:Update()
            end
        end)
    end

    local function MakeMeasurement(quest)
        local ok, spawn, zone, name, distance = pcall(nativeMeasure, quest)
        if not ok then
            if AddonDebugBoardLog then AddonDebugBoardLog("QuestieMobFocus", tostring(spawn)) end
            spawn = nil
        end
        local known = spawn and zone and type(distance) == "number"
            and distance >= 0 and distance < UNKNOWN_DISTANCE
        batchCount = batchCount + 1
        return {
            quest = quest, signature = quest.layoutSignature, enrichment = quest.enrichment, stage = GoalStage(quest),
            spawn = spawn, zone = zone, name = name, distance = distance,
            yards = known and distance, label = known and FormatDistance(distance),
        }
    end

    local function MeasureOnce(quest)
        local id = quest.Id
        if type(id) ~= "number" then return end
        local entry = measurements[id]
        if not entry then
            entry = MakeMeasurement(quest)
            measurements[id] = entry
        end
        return entry
    end

    -- Questie sorts before drawing titles. During our manual batch, the original
    -- sorting pass supplies the same results consumed by both extension views.
    distanceUtils.GetNearestSpawnForQuest = function(quest, ...)
        if measuring and type(quest) == "table" and type(quest.Id) == "number" then
            local entry = MeasureOnce(quest)
            return entry.spawn, entry.zone, entry.name, entry.distance or 999999999
        end
        return nativeMeasure(quest, ...)
    end

    local function FinishBatch()
        if not measuring then return end
        measuring = nil
        local result = measurements
        C_Timer.After(0, function()
            if measurements ~= result or InCombatLockdown() then return end
            refreshSelected(function(quest)
                local entry = MeasureOnce(quest)
                return entry and entry.yards and entry or nil
            end)
            lastBatchCount = batchCount
        end)
    end

    hooksecurefunc(pool, "ResetLinesForChange", function()
        if requested then
            requested = nil
            measuring = true
            -- Also closes a batch if Questie has no rendered lines on this pass.
            C_Timer.After(0, FinishBatch)
        end
    end)
    hooksecurefunc(pool, "HideUnusedLines", FinishBatch)

    local function ReadMeasurement(quest)
        local entry = measurements[quest.Id]
        if not entry then return end
        if entry.quest ~= quest or entry.enrichment ~= quest.enrichment
            or (entry.signature ~= quest.layoutSignature and entry.stage ~= GoalStage(quest)) then
            measurements[quest.Id] = nil
            return
        end
        entry.signature = quest.layoutSignature
        return entry
    end

    local addTitle = builder.AddTitle
    builder.AddTitle = function(options, ...)
        local quest = options and options.clickMode == "quest" and options.target
        if type(quest) == "table" and type(quest.Id) == "number" and type(options.text) == "string" then
            local entry = measuring and MeasureOnce(quest) or ReadMeasurement(quest)
            if entry and entry.label then
                local title = options.text
                options.text = title .. "|r  " .. entry.label
                local line, collapsed = addTitle(options, ...)
                options.text = title
                return line, collapsed
            end
        end
        return addTitle(options, ...)
    end

    hooksecurefunc(pool, "UpdateQuestLines", function(questId, quest)
        if measurements[questId] and type(quest) == "table" and not ReadMeasurement(quest) then RequestRedraw() end
    end)

    local events = CreateFrame("Frame")
    events:RegisterEvent("QUEST_REMOVED")
    events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function(_, event, questId)
        if event == "PLAYER_REGEN_ENABLED" then
            if redrawNeeded then RequestRedraw() end
        elseif event == "QUEST_REMOVED" then
            if type(questId) == "number" then measurements[questId] = nil end
        else
            local hasLabels = next(measurements)
            measurements = {}
            requested, measuring = nil, nil
            if hasLabels then RequestRedraw() end
        end
    end)
    addon.GetDistanceBatchCount = function() return lastBatchCount end

    return function()
        if button then return end
        local base = layout.GetBaseFrame()
        if not base then return end

        button = CreateFrame("Button", nil, base, "UIPanelButtonTemplate")
        button:SetSize(82, 22)
        button:SetPoint("BOTTOMLEFT", base, "TOPLEFT", 4, 2)
        button:SetText("刷新距离")
        button:SetScript("OnClick", function()
            if InCombatLockdown() or requested or measuring then return end
            measurements = {}
            batchCount = 0
            local x, y, world = hbd:GetPlayerWorldPosition()
            if x ~= nil and y ~= nil and world ~= nil then requested = true end
            tracker:Update()
            -- Clear a request swallowed by a hidden tracker. A throttled update
            -- on this client is retried by Questie within 0.1 seconds.
            if requested then
                local result = measurements
                C_Timer.After(0.25, function()
                    if measurements == result then requested = nil end
                end)
            end
        end)
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
            GameTooltip:SetText("刷新任务距离")
            GameTooltip:AddLine("脱战后点击，刷新到最近任务目标或交任务地点的直线距离，并将任务目标面板从近到远排序。", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
end
