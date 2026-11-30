local ADDON, addon = ...
local loader = _G.QuestieLoader
local events = CreateFrame("Frame")
local rowButtons = {}
local plateMarkers, visibleMarkers = {}, {}
local tracker, trackerData, linePool, questieDB, blockedSpawns
local ensureDistanceButton
local selectedQuests, questOrder = {}, {}
local selectionChanged, currentTarget, currentQuestId
local targetButtons, groupLabels, pages = {}, {}, {}
local panel, toolbarTitle, previousPage, nextPage, pageText
local page, targetCount = 1, 0
local ICON_SIZE, GAP, PADDING, TITLE_HEIGHT = 30, 5, 7, 23
local COLUMNS, PAGE_ROWS = 6, 8
local PANEL_WIDTH = PADDING * 2 + COLUMNS * ICON_SIZE + (COLUMNS - 1) * GAP
local GROUP_TITLE_HEIGHT = 16
local FALLBACK_ICON = "Interface\\Icons\\Ability_Hunter_SniperShot"
local NPC_ICON = 2056011
local RAID_MARK_TEXTURE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"
local MOB_MARKS = {8, 7, 6}
local NPC_MARKS = {1, 2, 3, 4}
local rowCount, refreshCount, refreshPeakMs = 0, 0, nil

_G.QuestieMobFocusStatus = function()
    if not linePool then return "追踪器接口未就绪" end
    return ("任务行 %d · 已勾选任务 %d · 可定位目标 %d · 刷新 %d 次%s"):format(
        rowCount, #questOrder, targetCount, refreshCount,
        refreshPeakMs and (" · 单次刷新峰值 %.3f ms"):format(refreshPeakMs) or "")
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

local function ClearPlateMarkers()
    for unit, marker in pairs(visibleMarkers) do
        marker:Hide()
        visibleMarkers[unit] = nil
    end
end

local function MatchesUnit(target, unit, unitId)
    if not unitId then return false end
    if target.Id then return unitId == target.Id end
    local name = UnitName(unit)
    return not (issecretvalue and issecretvalue(name)) and name == target.Name
end

local function ShowPlateMarker(unit)
    if not currentTarget or type(unit) ~= "string" or not MatchesUnit(currentTarget, unit, addon.GetCreatureId(UnitGUID(unit))) then return end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end

    local marker = plateMarkers[plate]
    if not marker then
        marker = addon.CreateTargetDiamond(12)
        marker:SetPoint("BOTTOM", plate, "TOP", 0, 4)
        plateMarkers[plate] = marker
    end
    visibleMarkers[unit] = marker
    marker:Show()
end

local function UpdatePlateMarkers()
    ClearPlateMarkers()
    if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then return end
    if not currentTarget then
        events:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
        events:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
        return
    end

    events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    if C_NamePlate.GetNamePlates then
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if not plate.IsForbidden or not plate:IsForbidden() then
                ShowPlateMarker(plate.namePlateUnitToken)
            end
        end
    end
end

local function SetWaypoint(target)
    if InCombatLockdown() or not target then return end
    if not (C_Map and C_Map.CanSetUserWaypointOnMap and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then
        Say("当前客户端无法设置地图导航点。")
        return
    end
    local mapId, x, y = addon.FindSpawn(target.Spawns, loader:ImportModule("ZoneDB"),
        loader:ImportModule("HBD"), C_Map.CanSetUserWaypointOnMap)
    if not mapId then
        Say("这个目标暂无可导航的坐标。")
        return
    end
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapId, x, y))
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    Say(("%s · 已标记位置 %.1f, %.1f"):format(target.Name, x * 100, y * 100))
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

local function StopDrag()
    if not panel or not panel.dragging or InCombatLockdown() then return end
    panel.dragging = nil
    panel:StopMovingOrSizing()
    panel:SetUserPlaced(false)
    local left, top = panel:GetLeft(), panel:GetTop()
    local screenLeft, screenTop = UIParent:GetLeft(), UIParent:GetTop()
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    if not (left and top and screenLeft and screenTop and width > 0 and height > 0) then return end
    _G.QuestieMobFocusDB = {
        x = math.max(0, math.min(1, (left - screenLeft) / width)),
        y = math.max(0, math.min(1, (screenTop - top) / height)),
    }
    ApplyPosition()
end

local function RefreshIcons()
    local unitId = addon.GetCreatureId(UnitGUID("target"))
    local raidMark = unitId and GetRaidTargetIndex and GetRaidTargetIndex("target")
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
            local matchesUnit = MatchesUnit(target, "target", unitId)
            local portrait = matchesUnit and SetPortraitTexture ~= nil
            local fallback = target.Contact and NPC_ICON or FALLBACK_ICON
            if portrait then
                SetPortraitTexture(button.icon, "target")
                button.icon:SetTexCoord(0, 1, 0, 1)
            elseif button.portrait ~= false or button.fallback ~= fallback then
                button.icon:SetTexture(fallback)
                button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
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
    local changed = (currentTarget and (currentTarget.Id or currentTarget.Name)) ~= (target and (target.Id or target.Name))
    currentTarget, currentQuestId = target, questId
    if changed then UpdatePlateMarkers() end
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
    panel:SetMovable(true)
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
    handle:SetScript("OnDragStart", function()
        if InCombatLockdown() then
            Say("脱战后可以拖动任务目标面板。")
            return
        end
        panel.dragging = true
        panel:StartMoving()
    end)
    handle:SetScript("OnDragStop", StopDrag)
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
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type1", "macro")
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
        if self.target then
            local help = "左键重新查找同名目标，并尝试为存活目标打上团队标记。未找到或只选到尸体时尝试恢复原目标。"
            if type(self.target.Spawns) == "table" and next(self.target.Spawns) then
                help = help .. "\n右键导航到已知位置（脱战）。"
            end
            if self.target.TurnIn then help = "交任务 NPC\n" .. help end
            if self.questName then help = "任务：" .. self.questName .. "\n" .. help end
            Tip(self, self.target.Name, help)
        end
    end)
    button:SetScript("OnLeave", HideTip)
    button:SetScript("PostClick", function(self, mouseButton, down)
        if not self.target or down then return end
        if mouseButton == "LeftButton" then
            SelectTarget(self.target, self.questId)
            ScheduleIconRefresh()
        elseif mouseButton == "RightButton" and not InCombatLockdown() then
            SelectTarget(self.target, self.questId)
            ScheduleIconRefresh()
            SetWaypoint(self.target)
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
            button.targetName, button.marker = nil, nil
            button:SetAttribute("macrotext1", nil)
            button:Hide()
        end
    end
end

local function GetGroupLabel(index)
    if not groupLabels[index] then
        local label = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label:SetWidth(PANEL_WIDTH - PADDING * 2)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        groupLabels[index] = label
    end
    return groupLabels[index]
end

local function RenderTarget(slot, target, questId, questName, index, x, y)
    local button = GetTargetButton(slot)
    if button.x ~= x or button.y ~= y then
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", x, -y)
        button.x, button.y = x, y
    end
    button.target, button.questId, button.questName = target, questId, questName
    if button.targetName ~= target.Name or button.marker ~= index then
        -- The click-time reaction decides whether to use a monster or an NPC marker.
        local hostileMark = MOB_MARKS[index % #MOB_MARKS + 1]
        local npcMark = NPC_MARKS[index % #NPC_MARKS + 1]
        local macro = ("/cleartarget\n/targetexact %s\n/tm [harm,nodead]!%d;[exists,nodead]!%d\n/targetlasttarget [noexists][dead]"):format(target.Name, hostileMark, npcMark)
        button:SetAttribute("macrotext1", macro)
        button.targetName, button.marker = target.Name, index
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

        local label = GetGroupLabel(groupIndex)
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", panel, "TOPLEFT", PADDING, -y)
        label:SetText(heading)
        label:Show()
        y = y + GROUP_TITLE_HEIGHT

        for index = 0, group.count - 1 do
            slot = slot + 1
            local x = PADDING + (index % COLUMNS) * (ICON_SIZE + GAP)
            local rowY = y + math.floor(index / COLUMNS) * (ICON_SIZE + GAP)
            RenderTarget(slot, entry.targets[group.first + index], group.questId, questName, group.offset + index, x, rowY)
        end
        y = y + math.ceil(group.count / COLUMNS) * (ICON_SIZE + GAP) + GAP
    end
    HideTargetButtons(slot + 1)
    for index = #groups + 1, #groupLabels do groupLabels[index]:Hide() end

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
        local offset = targetCount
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
            groups[#groups + 1] = {questId = questId, first = first, count = shown, offset = offset + first - 1}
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
    local finishers = addon.GetFinisherNPCs(quest)
    return finishers and next(finishers) ~= nil and type(questieDB) == "table" and type(questieDB.GetNPC) == "function"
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
            if not entry.targets or entry.quest ~= quest or entry.state ~= state
                or entry.signature ~= signature or entry.enrichment ~= enrichment then
                entry.quest, entry.state, entry.signature, entry.enrichment = quest, state, signature, enrichment
                entry.targets = quest and addon.GetTargets(quest, questieDB, _G.Questie and _G.Questie.ICON_TYPE_TALK,
                    blockedSpawns, state == 1) or {}
                selectionChanged = true
            end
        end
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
            StopDrag()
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
        local key = currentTarget.Id or currentTarget.Name
        for _, target in ipairs(entry.targets) do
            if (target.Id or target.Name) == key then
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
    Schedule()
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        Setup()
    elseif event == "PLAYER_REGEN_DISABLED" then
        StopDrag()
    elseif event == "PLAYER_REGEN_ENABLED" then
        StopDrag()
        Schedule()
    elseif event == "PLAYER_TARGET_CHANGED" or event == "RAID_TARGET_UPDATE" then
        ScheduleIconRefresh()
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        ShowPlateMarker(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local marker = visibleMarkers[unit]
        if marker then marker:Hide(); visibleMarkers[unit] = nil end
    elseif event == "QUEST_REMOVED" and selectedQuests[unit] then
        RemoveSelectedQuest(unit)
        Schedule()
    end
end)

SLASH_QUESTIEMOBFOCUS1 = "/qmf"
SlashCmdList.QUESTIEMOBFOCUS = function(msg)
    if (msg or ""):match("^%s*reset%s*$") then
        if InCombatLockdown() then Say("脱战后可以重置面板位置。"); return end
        _G.QuestieMobFocusDB = nil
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
