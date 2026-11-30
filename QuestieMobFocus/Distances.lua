local _, addon = ...

local UNKNOWN_DISTANCE = 500000 -- Questie adds this offset for targets on a different world map.

local function FormatDistance(distance)
    if distance >= 1000 then
        return ("|cff8bdfdb%.1f千码|r"):format(distance / 1000)
    end
    return ("|cff8bdfdb%d码|r"):format(math.floor(distance + 0.5))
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
    local function MeasureDistance(quest)
        local id = quest.Id
        if type(id) ~= "number" then return end
        if measurements[id] == nil then
            local ok, spawn, zone, _, distance = pcall(distanceUtils.GetNearestSpawnForQuest, quest)
            if not ok and AddonDebugBoardLog then
                AddonDebugBoardLog("QuestieMobFocus", tostring(spawn))
            end
            measurements[id] = ok and spawn and zone and type(distance) == "number"
                and distance >= 0 and distance < UNKNOWN_DISTANCE
                and {yards = distance, label = FormatDistance(distance)} or false
        end
        return measurements[id]
    end

    local requested, measuring, button
    hooksecurefunc(pool, "ResetLinesForChange", function()
        measuring, requested = requested, false
    end)
    hooksecurefunc(pool, "HideUnusedLines", function()
        measuring = false
    end)

    local addTitle = builder.AddTitle
    builder.AddTitle = function(options, ...)
        local quest = options and options.clickMode == "quest" and options.target
        local id = type(quest) == "table" and quest.Id
        if type(id) == "number" and type(options.text) == "string" then
            local measurement = measuring and MeasureDistance(quest) or measurements[id]
            if measurement then
                -- Hand the final title to Questie so its normal width and wrapping apply.
                local title = options.text
                options.text = title .. "|r  " .. measurement.label
                local line, collapsed = addTitle(options, ...)
                options.text = title
                return line, collapsed
            end
        end
        return addTitle(options, ...)
    end

    return function()
        if button then return end
        local base = layout.GetBaseFrame()
        if not base then return end

        button = CreateFrame("Button", nil, base, "UIPanelButtonTemplate")
        button:SetSize(82, 22)
        button:SetPoint("BOTTOMLEFT", base, "TOPLEFT", 4, 2)
        button:SetText("刷新距离")
        button:SetScript("OnClick", function()
            if InCombatLockdown() then return end
            wipe(measurements)
            local x, y, world = hbd:GetPlayerWorldPosition()
            requested = x ~= nil and y ~= nil and world ~= nil
            if requested then refreshSelected(MeasureDistance) end
            tracker:Update()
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
