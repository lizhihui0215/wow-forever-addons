local ADDON, addon = ...
local loader = _G.QuestieLoader
local events = CreateFrame("Frame")
local rowButtons, pendingQuestUpdates = {}, {}
local tracker, trackerData, linePool, questieDB, blockedSpawns
local ensureDistanceButton
local selectedQuests, questOrder = {}, {}
local selectionChanged, currentTarget, currentQuestId
local targetButtons, groupRows, pages = {}, {}, {}
local panel, mover, toolbarTitle, previousPage, nextPage, pageText
local page, targetCount = 1, 0
local teamMarkersEnabled = true
local ICON_SIZE, GAP, PADDING, TITLE_HEIGHT = 30, 5, 7, 23
local COLUMNS, PAGE_ROWS = 6, 8
local PANEL_WIDTH = PADDING * 2 + COLUMNS * ICON_SIZE + (COLUMNS - 1) * GAP
local GROUP_TITLE_HEIGHT = 16
local FALLBACK_ICON = "Interface\\Icons\\Ability_Hunter_SniperShot"
local NPC_ICON = 2056011
local locationIcons = {
    object = "Interface\\Icons\\INV_Crate_03",
    event = "Interface\\Icons\\INV_Misc_Map_01",
    item = "Interface\\Icons\\INV_Misc_Bag_10",
}
local RAID_MARK_TEXTURE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
local MOB_MARKS = {8, 7, 6}
local NPC_MARKS = {1, 2, 3, 4}
local rowCount, refreshCount, refreshPeakMs = 0, 0, nil

_G.QuestieMobFocusStatus = function()
    if not linePool then return "追踪器接口未就绪" end
    return ("任务行 %d · 已勾选任务 %d · 已列出目标 %d · 刷新 %d 次%s"):format(
        rowCount, #questOrder, targetCount, refreshCount,
        (refreshPeakMs and (" · 单次刷新峰值 %.3f ms"):format(refreshPeakMs) or "")
            .. (addon.GetDistanceBatchCount and (" · 最近一轮测距 %d 条"):format(addon.GetDistanceBatchCount()) or ""))
end

local function Say(text)
    print("|cff5de3ce[Questie 任务目标]|r " .. text)
end

local function Tip(owner, heading, text)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(heading)
    if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
    GameTooltip:Show()
end

local function HideTip()
    GameTooltip:Hide()
end

local function Paint(frame, layer, r, g, b, a)
    local texture = frame:CreateTexture(nil, layer)
    texture:SetColorTexture(r, g, b, a or 1)
    return texture
end

local function Settings()
    if type(_G.QuestieMobFocusDB) ~= "table" then _G.QuestieMobFocusDB = {} end
    return _G.QuestieMobFocusDB
end

local function MapName(id)
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(id)
    return info and info.name or tostring(id)
end

local function SetWaypoint(target, questName)
    if InCombatLockdown() or not target then return end
    if not (C_Map and C_Map.CanSetUserWaypointOnMap and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then
        Say("当前客户端无法设置地图导航点。")
        return
    end
    local mapId, x, y, candidateMaps = addon.FindSpawn(target.Spawns, loader:ImportModule("ZoneDB"),
        loader:ImportModule("HBD"), C_Map.CanSetUserWaypointOnMap,
        C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
    if not mapId then
        if candidateMaps then
            for index, candidate in ipairs(candidateMaps) do candidateMaps[index] = MapName(candidate) end
            Say("这个目标有多个地图候选：" .. table.concat(candidateMaps, "、"))
        else
            Say("这个目标暂无可导航的坐标。")
        end
        return
    end
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapId, x, y))
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    Say(("%s · 已标记%s %.1f, %.1f"):format(questName or target.Name, MapName(mapId), x * 100, y * 100))
end

local function ApplyPosition()
    local saved = _G.QuestieMobFocusDB
    panel:ClearAllPoints()
    if type(saved) == "table" and type(saved.x) == "number" and type(saved.y) == "number"
        and saved.x >= 0 and saved.x <= 1 and saved.y >= 0 and saved.y <= 1 then
        panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", saved.x * UIParent:GetWidth(), -saved.y * UIParent:GetHeight())
    else
        panel:SetPoint("CENTER", UIParent, "CENTER", -120, 145)
    end
end

local function StopDrag(cancel)
    if not mover or not mover:IsShown() then return end
    mover:StopMovingOrSizing()
    local left, top = mover:GetLeft(), mover:GetTop()
    mover:Hide()
    if cancel or InCombatLockdown() then return end
    local screenLeft, screenTop = UIParent:GetLeft(), UIParent:GetTop()
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    if not (left and top and screenLeft and screenTop and width > 0 and height > 0) then return end
    local saved = Settings()
    saved.x = math.max(0, math.min(1, (left - screenLeft) / width))
    saved.y = math.max(0, math.min(1, (screenTop - top) / height))
    ApplyPosition()
end

local function StartDrag()
    if InCombatLockdown() then
        Say("脱战后可以拖动任务目标面板。")
        return
    end
    local left, top = panel:GetLeft(), panel:GetTop()
    local screenLeft, screenTop = UIParent:GetLeft(), UIParent:GetTop()
    if not (left and top and screenLeft and screenTop) then return end
    if not mover then
        -- This preview has no secure children and can stop moving during combat.
        mover = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        mover:SetFrameStrata("DIALOG")
        mover:SetMovable(true)
        mover:SetClampedToScreen(true)
        mover:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8"})
        mover:SetBackdropColor(0.35, 0.92, 0.80, 0.25)
    end
    mover:ClearAllPoints()
    mover:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left - screenLeft, top - screenTop)
    mover:SetSize(panel:GetWidth(), panel:GetHeight())
    mover:Show()
    mover:StartMoving()
end

local function RefreshIcons()
    local guid = UnitGUID("target")
    if issecretvalue and issecretvalue(guid) then guid = nil end
    local unitId = addon.GetCreatureId(guid)
    local unitName = guid and UnitName("target")
    if issecretvalue and issecretvalue(unitName) then unitName = nil end
    local raidMark = guid and GetRaidTargetIndex and GetRaidTargetIndex("target")
    if (issecretvalue and issecretvalue(raidMark)) or type(raidMark) ~= "number" then raidMark = nil end
    for _, button in ipairs(targetButtons) do
        local target = button.target
        if target then
            local selected = currentQuestId == button.questId and target == currentTarget
            if selected ~= button.selected then
                button.selected = selected
                if selected then button.rim:SetColorTexture(1, 0.72, 0.30)
                else button.rim:SetColorTexture(0.30, 0.31, 0.37) end
            end
            local matchesUnit = not target.Kind and guid and (target.Id and unitId == target.Id
                or not target.Id and unitName == target.Name)
            local portrait = not target.Kind and addon.DrawPortrait(button, target.Id or target.Name, matchesUnit and guid)
            local fallback = button.targetIcon or (target.Contact and NPC_ICON or FALLBACK_ICON)
            if not portrait and (button.portrait ~= false or button.fallback ~= fallback) then
                button.livePortraitGuid, button.livePortraitKey = nil, nil
                button.icon:SetTexture(fallback)
                button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                button.icon:Show()
            end
            button.portrait, button.fallback = portrait, fallback
            local displayedMark = matchesUnit and raidMark or nil
            if displayedMark ~= button.displayedMark then
                button.displayedMark = displayedMark
                if displayedMark then button.raidIcon:SetTexture(RAID_MARK_TEXTURE .. displayedMark) end
                button.raidIcon:SetShown(displayedMark ~= nil)
            end
        end
    end
end

local iconRefreshQueued
local function ScheduleIconRefresh()
    if iconRefreshQueued then return end
    iconRefreshQueued = true
    C_Timer.After(0, function()
        iconRefreshQueued = nil
        RefreshIcons()
    end)
end

local function SelectTarget(target, questId)
    currentTarget, currentQuestId = target, questId
    if addon.SetQuestPlateTarget then addon.SetQuestPlateTarget(target and not target.Kind and target or nil) end
end

local RenderToolbar
local function MakePageButton(text, direction)
    local button = CreateFrame("Button", nil, panel)
    button:SetSize(18, 18)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER")
    label:SetText(text)
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
    button:GetHighlightTexture():SetVertexColor(0.23, 0.18, 0.08, 0.45)
    button:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        page = math.max(1, math.min(#pages, page + direction))
        RenderToolbar()
    end)
    return button
end

local function MakeToolbar()
    if panel then return end
    panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    panel:SetSize(PANEL_WIDTH, TITLE_HEIGHT)
    panel:SetFrameStrata("HIGH")
    panel:SetClampedToScreen(true)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    panel:SetBackdropColor(0.07, 0.07, 0.095, 0.95)
    panel:SetBackdropBorderColor(0.39, 0.34, 0.23, 1)
    ApplyPosition()

    local handle = CreateFrame("Frame", nil, panel)
    handle:SetPoint("TOPLEFT", 1, -1)
    handle:SetPoint("TOPRIGHT", -1, -1)
    handle:SetHeight(TITLE_HEIGHT - 2)
    local band = Paint(handle, "BACKGROUND", 0.16, 0.135, 0.11, 0.95)
    band:SetAllPoints()
    toolbarTitle = handle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    toolbarTitle:SetPoint("LEFT", PADDING, 0)
    toolbarTitle:SetTextColor(0.98, 0.84, 0.61)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", StartDrag)
    handle:SetScript("OnDragStop", function() StopDrag() end)
    handle:SetScript("OnEnter", function(self) Tip(self, "任务目标", "左键拖动标题栏，自动保存位置。") end)
    handle:SetScript("OnLeave", HideTip)

    nextPage = MakePageButton(">", 1)
    nextPage:SetFrameLevel(handle:GetFrameLevel() + 1)
    nextPage:SetPoint("TOPRIGHT", -3, -2)
    previousPage = MakePageButton("<", -1)
    previousPage:SetFrameLevel(handle:GetFrameLevel() + 1)
    previousPage:SetPoint("TOPRIGHT", -57, -2)
    pageText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageText:SetPoint("RIGHT", nextPage, "LEFT")
    pageText:SetPoint("LEFT", previousPage, "RIGHT")
    panel:Hide()
end

local function GetTargetButton(index)
    local button = targetButtons[index]
    if button then return button end

    button = CreateFrame("Button", nil, panel, "SecureActionButtonTemplate")
    button:SetSize(ICON_SIZE, ICON_SIZE)
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonUp")
    button.rim = Paint(button, "BACKGROUND", 0.30, 0.31, 0.37)
    button.rim:SetAllPoints()
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.raidIcon = button:CreateTexture(nil, "OVERLAY")
    button.raidIcon:SetSize(15, 15)
    button.raidIcon:SetPoint("BOTTOMRIGHT", -1, 1)
    button.raidIcon:Hide()
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
    button:GetHighlightTexture():SetVertexColor(0.23, 0.19, 0.09, 0.55)
    button:SetScript("OnEnter", function(self)
        if not self.target then return end
        local entry = selectedQuests[self.questId]
        local lines = addon.BuildQuestBrief(self.target, entry and entry.quest,
            loader:ImportModule("ZoneDB"), loader:ImportModule("HBD"))
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.questName or self.target.Name)
        for _, line in ipairs(lines) do
            GameTooltip:AddLine("|cffffd283" .. line[1] .. "|r  " .. line[2], 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", HideTip)
    button:SetScript("PostClick", function(self, mouseButton, down)
        if not self.target or down then return end
        if mouseButton == "RightButton" and InCombatLockdown() then return end
        SelectTarget(self.target, self.questId)
        ScheduleIconRefresh()
        if mouseButton == "RightButton" or (self.target.Kind and self.target.Spawns) then
            SetWaypoint(self.target, self.target.Kind and self.questName)
        end
    end)
    targetButtons[index] = button
    return button
end

local function HideTargetButtons(first)
    for i = first, #targetButtons do
        local button = targetButtons[i]
        if button.target then
            button.target, button.questId, button.questName = nil, nil, nil
            addon.ReleasePortrait(button)
            button.targetName, button.markerKey, button.marking = nil, nil, nil
            button.livePortraitGuid, button.livePortraitKey = nil, nil
            button:SetAttribute("*type1", nil)
            button:SetAttribute("*macrotext1", nil)
            button:Hide()
        end
    end
end

local function GetGroupRow(index)
    local row = groupRows[index]
    if row then return row end

    local recruit = addon.CreateRecruitButton(panel, Settings, Say)
    local label = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetWidth(PANEL_WIDTH - PADDING * 2 - recruit:GetWidth() - GAP)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    row = {label = label, recruit = recruit}
    groupRows[index] = row
    return row
end

local function RenderTarget(slot, target, questId, questName, x, y)
    local button = GetTargetButton(slot)
    if button.x ~= x or button.y ~= y then
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", x, -y)
        button.x, button.y = x, y
    end
    button.target, button.questId, button.questName = target, questId, questName
    button.targetIcon = locationIcons[target.Kind]
    if target.Kind then
        -- World objects and locations cannot be selected with /targetexact.
        -- A recycled NPC button must also relinquish its portrait and secure action.
        addon.ReleasePortrait(button)
        if button.targetName then
            button:SetAttribute("*type1", nil)
            button:SetAttribute("*macrotext1", nil)
            button.targetName, button.markerKey, button.marking = nil, nil, nil
        end
        if target.Kind == "item" and target.SourceId and C_Item and C_Item.GetItemIconByID then
            button.targetIcon = C_Item.GetItemIconByID(target.SourceId) or button.targetIcon
        end
        button:Show()
        return
    end
    local markerKey = target.Id or target.Name
    if button.targetName ~= target.Name or button.markerKey ~= markerKey or button.marking ~= teamMarkersEnabled then
        local macro = "/cleartarget\n/targetexact " .. target.Name
        if teamMarkersEnabled then
            -- Use target identity so sorting and changing pages cannot change its mark.
            local hash = target.Id or 0
            if not target.Id then
                for byte = 1, #target.Name do hash = (hash * 31 + target.Name:byte(byte)) % 65521 end
            end
            local hostile = MOB_MARKS[hash % #MOB_MARKS + 1]
            local friendly = NPC_MARKS[hash % #NPC_MARKS + 1]
            macro = macro .. ("\n/tm [harm,nodead]!%d;[exists,nodead]!%d"):format(hostile, friendly)
        end
        button:SetAttribute("*type1", "macro")
        button:SetAttribute("*macrotext1", macro .. "\n/targetlasttarget [noexists][dead]")
        button.targetName, button.markerKey, button.marking = target.Name, markerKey, teamMarkersEnabled
    end
    button:Show()
end

RenderToolbar = function()
    page = math.min(page, #pages)
    local groups = pages[page]
    local y, slot = TITLE_HEIGHT + PADDING, 0

    for groupIndex, group in ipairs(groups) do
        local entry = selectedQuests[group.questId]
        local quest = entry.quest
        local questName = quest and quest.name or ("任务 %d"):format(group.questId)
        local heading = questName
        if group.first > 1 then heading = heading .. "（续）" end
        if group.count == 0 then
            heading = heading .. ((not quest or quest.objectivesLoaded == false) and " · 读取中" or " · 暂无目标")
        end

        local row = GetGroupRow(groupIndex)
        local label, recruit = row.label, row.recruit
        recruit:ClearAllPoints()
        recruit:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PADDING, -y)
        recruit.questId, recruit.questName = group.questId, questName
        recruit.questZone, recruit.questReady = quest and quest.zoneName, entry.state == 1
        recruit:Show()
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", panel, "TOPLEFT", PADDING, -y)
        label:SetText(heading)
        label:Show()
        y = y + GROUP_TITLE_HEIGHT

        for index = 0, group.count - 1 do
            slot = slot + 1
            local x = PADDING + (index % COLUMNS) * (ICON_SIZE + GAP)
            local rowY = y + math.floor(index / COLUMNS) * (ICON_SIZE + GAP)
            RenderTarget(slot, entry.targets[group.first + index], group.questId, questName, x, rowY)
        end
        y = y + math.ceil(group.count / COLUMNS) * (ICON_SIZE + GAP) + GAP
    end
    HideTargetButtons(slot + 1)
    for index = #groups + 1, #groupRows do
        local row = groupRows[index]
        row.label:Hide()
        row.recruit:Hide()
        row.recruit.questId, row.recruit.questName = nil, nil
        row.recruit.questZone, row.recruit.questReady = nil, nil
    end

    toolbarTitle:SetText(("任务目标 (%d)"):format(#questOrder))
    previousPage:SetShown(#pages > 1)
    nextPage:SetShown(#pages > 1)
    pageText:SetShown(#pages > 1)
    pageText:SetText(("%d/%d"):format(page, #pages))
    previousPage:SetEnabled(page > 1)
    nextPage:SetEnabled(page < #pages)
    if panel:GetHeight() ~= y then panel:SetHeight(y) end
    RefreshIcons()
end

local function BuildPages()
    wipe(pages)
    targetCount = 0
    local groups, rows = {}, 0
    pages[1] = groups
    for _, questId in ipairs(questOrder) do
        local count = #selectedQuests[questId].targets
        targetCount = targetCount + count
        local first = 1
        repeat
            local needed = math.ceil((count - first + 1) / COLUMNS)
            -- Start a new page when the next group will not fit.
            if rows >= PAGE_ROWS - 1 or (rows > 0 and needed + 1 > PAGE_ROWS - rows) then
                groups, rows = {}, 0
                pages[#pages + 1] = groups
            end
            local shown = math.min(count - first + 1, (PAGE_ROWS - rows - 1) * COLUMNS)
            groups[#groups + 1] = {questId = questId, first = first, count = shown}
            rows = rows + 1 + math.ceil(shown / COLUMNS)
            first = first + shown
        until first > count
    end
end

local function UpdateChecks()
    for _, button in pairs(rowButtons) do
        button.check:SetShown(button.questId ~= nil and selectedQuests[button.questId] ~= nil)
    end
end

local function QuestState(quest)
    local state = type(quest.IsComplete) == "function" and quest:IsComplete() or quest.completionState
    if state == -1 then return -1 end
    if quest.isComplete or state == 1 then return 1 end
    return 0
end

local function CanSelectQuest(quest, state)
    if state ~= 1 then return state ~= -1 end
    return addon.HasFinisher(quest, questieDB)
end

local function RemoveSelection(index)
    selectedQuests[questOrder[index]] = nil
    table.remove(questOrder, index)
    selectionChanged = true
end

local function RemoveSelectedQuest(questId)
    for index, id in ipairs(questOrder) do
        if id == questId then
            RemoveSelection(index)
            return
        end
    end
end

local function SortQuestOrder(measureDistance)
    local distances, previousOrder = {}, {}
    for index, questId in ipairs(questOrder) do
        local quest = selectedQuests[questId].quest
        local measurement = quest and measureDistance(quest)
        distances[questId] = measurement and measurement.yards or math.huge
        previousOrder[questId] = index
    end
    table.sort(questOrder, function(a, b)
        if distances[a] == distances[b] then return previousOrder[a] < previousOrder[b] end
        return distances[a] < distances[b]
    end)
    page = 1
end

local function RefreshSelected(measureDistance)
    if InCombatLockdown() then return end
    local watchBags = false
    for questId in pairs(pendingQuestUpdates) do
        if selectedQuests[questId] and type(trackerData.RefreshQuest) == "function" then
            trackerData.RefreshQuest(questId)
        end
        pendingQuestUpdates[questId] = nil
    end
    for index = #questOrder, 1, -1 do
        local questId = questOrder[index]
        local quest = trackerData.GetQuest(questId)
        local state = quest and QuestState(quest)
        if (not quest and type(trackerData.ContainsQuest) == "function" and not trackerData.ContainsQuest(questId))
            or (type(tracker.IsTrackedByQuestie) == "function" and not tracker.IsTrackedByQuestie(questId))
            or (quest and not CanSelectQuest(quest, state)) then
            RemoveSelection(index)
        else
            local entry = selectedQuests[questId]
            local signature = quest and (quest.layoutSignature or quest.Objectives)
            local enrichment = quest and quest.enrichment
            local loaded = quest and quest.objectivesLoaded
            if not entry.targets or entry.bagDirty or entry.quest ~= quest or entry.state ~= state or entry.loaded ~= loaded
                or entry.signature ~= signature or entry.enrichment ~= enrichment or measureDistance then
                entry.quest, entry.state, entry.signature, entry.enrichment = quest, state, signature, enrichment
                entry.loaded = loaded
                if quest then
                    entry.targets, entry.requiredItems = addon.GetTargets(quest, questieDB, _G.Questie and _G.Questie.ICON_TYPE_TALK,
                        blockedSpawns, state == 1)
                else
                    entry.targets, entry.requiredItems = {}, nil
                end
                entry.bagState = entry.requiredItems and addon.RequiredItemsState(entry.requiredItems)
                entry.bagDirty = nil
                selectionChanged = true
            end
            if entry.requiredItems then watchBags = true end
        end
    end
    if watchBags ~= events:IsEventRegistered("BAG_UPDATE_DELAYED") then
        if watchBags then events:RegisterEvent("BAG_UPDATE_DELAYED")
        else events:UnregisterEvent("BAG_UPDATE_DELAYED") end
    end

    if measureDistance and #questOrder > 1 then
        SortQuestOrder(measureDistance)
        selectionChanged = true
    end
    if not selectionChanged then return end
    selectionChanged = false
    UpdateChecks()
    if #questOrder == 0 then
        wipe(pages)
        targetCount = 0
        if panel then
            SelectTarget(nil)
            StopDrag(true)
            HideTargetButtons(1)
            panel:Hide()
        end
        events:UnregisterEvent("PLAYER_TARGET_CHANGED")
        events:UnregisterEvent("RAID_TARGET_UPDATE")
        page = 1
        return
    end

    BuildPages()
    local keep, firstQuestId
    local entry = currentQuestId and selectedQuests[currentQuestId]
    if currentTarget and entry then
        local key = currentTarget.Id or currentTarget.SourceId or currentTarget.Name
        for _, target in ipairs(entry.targets) do
            if target.Kind == currentTarget.Kind and (target.Id or target.SourceId or target.Name) == key then
                keep = target
                break
            end
        end
    end
    if not keep then
        for _, questId in ipairs(questOrder) do
            local first = selectedQuests[questId].targets[1]
            if first then
                keep, firstQuestId = first, questId
                break
            end
        end
    end

    MakeToolbar()
    SelectTarget(keep, firstQuestId or (keep and currentQuestId))
    RenderToolbar()
    if targetCount > 0 then
        events:RegisterEvent("PLAYER_TARGET_CHANGED")
        events:RegisterEvent("RAID_TARGET_UPDATE")
    else
        events:UnregisterEvent("PLAYER_TARGET_CHANGED")
        events:UnregisterEvent("RAID_TARGET_UPDATE")
    end
    panel:Show()
end

local function ToggleSelection(questId)
    if InCombatLockdown() then
        Say("脱离战斗后可以勾选或取消任务目标。")
        return
    end
    if selectedQuests[questId] then
        RemoveSelectedQuest(questId)
    else
        selectedQuests[questId] = {}
        questOrder[#questOrder + 1] = questId
        selectionChanged = true
    end
    RefreshSelected()
end

local function GetRowButton(line)
    local button = rowButtons[line]
    if button then return button end

    button = CreateFrame("Button", nil, line)
    button:SetSize(9, 9)
    button:SetFrameLevel(line:GetFrameLevel() + 1)
    button:SetHitRectInsets(-1, 0, -2, -2)
    button:RegisterForClicks("LeftButtonUp")
    local rim = Paint(button, "BACKGROUND", 0.43, 0.67, 0.66)
    rim:SetAllPoints()
    local fill = Paint(button, "BORDER", 0.08, 0.15, 0.18)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    button.check = button:CreateTexture(nil, "ARTWORK")
    button.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    button.check:SetSize(13, 13)
    button.check:SetPoint("CENTER")
    button.check:SetVertexColor(0.38, 0.95, 0.78)
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
    button:GetHighlightTexture():SetVertexColor(0.16, 0.25, 0.24, 0.5)
    button:SetScript("OnEnter", function(self)
        Tip(self, "任务目标", selectedQuests[self.questId] and "取消勾选这条任务。"
            or "勾选这条任务。可以同时勾选多条。")
    end)
    button:SetScript("OnLeave", HideTip)
    button:SetScript("OnClick", function(self)
        if self.questId and line.mode == "quest" and line.Quest and self.questId == line.Quest.Id then
            ToggleSelection(self.questId)
        end
    end)
    rowButtons[line] = button
    return button
end

local function SyncRows()
    if ensureDistanceButton then ensureDistanceButton() end
    rowCount = 0
    for line, button in pairs(rowButtons) do
        if line.mode ~= "quest" or not line.Quest or not CanSelectQuest(line.Quest, QuestState(line.Quest)) or not line:IsShown() then
            button.questId = nil
            button:Hide()
        end
    end
    linePool.ForEachQuestTitleLine(function(line)
        if line:IsShown() and line.Quest and type(line.Quest.Id) == "number" and CanSelectQuest(line.Quest, QuestState(line.Quest)) then
            rowCount = rowCount + 1
            local button = GetRowButton(line)
            button.questId = line.Quest.Id
            local fontSize = line.label and select(2, line.label:GetFont()) or 14
            if button.fontSize ~= fontSize then
                button.fontSize = fontSize
                button:ClearAllPoints()
                button:SetPoint("RIGHT", line, "TOPLEFT", -1, -fontSize / 2)
            end
            button:Show()
        end
    end)
    UpdateChecks()
    if #questOrder > 0 or selectionChanged then RefreshSelected() end
end

local scheduled
local function Flush()
    scheduled = nil
    if InCombatLockdown() then return end
    local started = debugprofilestop and debugprofilestop()
    SyncRows()
    refreshCount = refreshCount + 1
    if started then refreshPeakMs = math.max(refreshPeakMs or 0, debugprofilestop() - started) end
end

local function Schedule()
    if scheduled or InCombatLockdown() then return end
    scheduled = true
    C_Timer.After(0, Flush)
end

local function Setup()
    if not loader or type(loader.ImportModule) ~= "function" then return end
    tracker = loader:ImportModule("QuestieTracker")
    trackerData = loader:ImportModule("TrackerData")
    questieDB = loader:ImportModule("QuestieDB")
    local corrections = loader:ImportModule("QuestieCorrections")
    blockedSpawns = type(corrections) == "table" and type(corrections.questNPCBlacklist) == "table" and corrections.questNPCBlacklist or nil
    local pool = loader:ImportModule("TrackerLinePool")
    if type(pool) ~= "table" or type(trackerData) ~= "table" or type(tracker) ~= "table"
        or type(pool.ForEachQuestTitleLine) ~= "function" or type(pool.HideUnusedLines) ~= "function"
        or type(pool.UpdateQuestLines) ~= "function" or type(trackerData.GetQuest) ~= "function" then
        return
    end
    linePool = pool
    ensureDistanceButton = addon.SetupDistanceRefresh(loader, tracker, pool, RefreshSelected)
    hooksecurefunc(pool, "HideUnusedLines", Schedule)
    hooksecurefunc(pool, "UpdateQuestLines", function(questId)
        if selectedQuests[questId] then Schedule() end
    end)
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("QUEST_REMOVED")
    events:RegisterEvent("QUEST_TURNED_IN")
    events:RegisterEvent("GOSSIP_SHOW")
    events:RegisterEvent("MERCHANT_SHOW")
    events:RegisterEvent("QUEST_COMPLETE")
    Schedule()
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        teamMarkersEnabled = Settings().teamMarkers ~= false
        Setup()
    elseif event == "PLAYER_REGEN_DISABLED" then
        StopDrag(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if teamMarkersEnabled ~= (Settings().teamMarkers ~= false) then
            teamMarkersEnabled = Settings().teamMarkers ~= false
            selectionChanged = true
        end
        Schedule()
    elseif event == "PLAYER_TARGET_CHANGED" or event == "RAID_TARGET_UPDATE" then
        ScheduleIconRefresh()
    elseif event == "BAG_UPDATE_DELAYED" then
        local dirty
        for _, entry in pairs(selectedQuests) do
            if not entry.bagDirty and entry.requiredItems and entry.bagState ~= addon.RequiredItemsState(entry.requiredItems) then
                entry.bagDirty, dirty = true, true
            end
        end
        if dirty then Schedule() end
    elseif event == "QUEST_REMOVED" or event == "QUEST_TURNED_IN" then
        if type(unit) == "number" then pendingQuestUpdates[unit] = nil end
        if selectedQuests[unit] then RemoveSelectedQuest(unit); Schedule() end
    elseif #questOrder > 0 then
        local npc = UnitExists("npc")
        local token = not (issecretvalue and issecretvalue(npc)) and npc and "npc" or "target"
        local dirty
        for questId, entry in pairs(selectedQuests) do
            for _, target in ipairs(entry.targets or {}) do
                if (target.Contact or target.TurnIn) and addon.MatchesTarget(target, token) then
                    pendingQuestUpdates[questId], dirty = true, true
                    break
                end
            end
        end
        if dirty then Schedule() end
    end
end)

SLASH_QUESTIEMOBFOCUS1 = "/qmf"
SlashCmdList.QUESTIEMOBFOCUS = function(msg)
    msg = (msg or ""):match("^%s*(.-)%s*$")
    if msg == "标记 开" or msg == "标记 关" then
        Settings().teamMarkers = msg == "标记 开"
        if InCombatLockdown() then
            Say("团队打标设置将在脱战后生效。")
        else
            teamMarkersEnabled = Settings().teamMarkers
            if panel and panel:IsShown() then RenderToolbar() end
            Say(teamMarkersEnabled and "已开启团队打标。" or "已关闭团队打标。")
        end
    elseif msg == "reset" then
        if InCombatLockdown() then Say("脱战后可以重置面板位置。"); return end
        local saved = Settings()
        saved.x, saved.y = nil, nil
        if panel then ApplyPosition() end
        Say("任务目标面板位置已重置。")
    elseif not linePool then
        Say("当前 Questie 版本的追踪器接口不可用。")
    elseif #questOrder > 0 then
        if InCombatLockdown() then Say("脱离战斗后可以清除勾选。"); return end
        wipe(selectedQuests)
        wipe(questOrder)
        selectionChanged = true
        RefreshSelected()
    else
        Say("点任务标题左侧的小方框定位目标。")
    end
end
