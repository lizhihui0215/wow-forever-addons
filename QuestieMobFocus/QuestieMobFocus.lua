local ADDON, addon = ...
local loader = _G.QuestieLoader
local events = CreateFrame("Frame")
local rowButtons = {}
local plateMarkers, visibleMarkers = {}, {}
local tracker, trackerData, linePool
local selectedQuestId, currentTarget, targetIndex
local targets = {}
local panel, targetButton, nextButton, mapButton, statusText
local rowCount, refreshCount, refreshPeakMs = 0, 0, nil

_G.QuestieMobFocusStatus = function()
    if not linePool then return "追踪器接口未就绪" end
    return ("任务行 %d · 已选任务 %s · 可定位目标 %d · 刷新 %d 次%s"):format(
        rowCount, tostring(selectedQuestId or "无"), selectedQuestId and #targets or 0, refreshCount,
        refreshPeakMs and (" · 单次刷新峰值 %.3f ms"):format(refreshPeakMs) or "")
end

local function Say(text)
    print("|cff5de3ce[Questie 找怪]|r " .. text)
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

local function ShowPlateMarker(unit)
    if not currentTarget or type(unit) ~= "string" or addon.GetCreatureId(UnitGUID(unit)) ~= currentTarget.Id then return end
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end

    local marker = plateMarkers[plate]
    if not marker then
        marker = CreateFrame("Frame", nil, UIParent)
        marker:SetFrameStrata("HIGH")
        marker:SetSize(12, 12)
        marker:SetPoint("BOTTOM", plate, "TOP", 0, 4)
        local rim = Paint(marker, "BACKGROUND", 0.07, 0.10, 0.13)
        rim:SetAllPoints()
        rim:SetRotation(math.pi / 4)
        local fill = Paint(marker, "ARTWORK", 0.35, 0.92, 0.80)
        fill:SetSize(8, 8)
        fill:SetPoint("CENTER")
        fill:SetRotation(math.pi / 4)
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

local function SetWaypoint()
    if InCombatLockdown() or not currentTarget then return end
    if not (C_Map and C_Map.CanSetUserWaypointOnMap and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then
        Say("当前客户端无法设置地图导航点。")
        return
    end
    local mapId, x, y = addon.FindSpawn(currentTarget.Spawns, loader:ImportModule("ZoneDB"),
        loader:ImportModule("HBD"), C_Map.CanSetUserWaypointOnMap)
    if not mapId then
        Say("这个目标暂无可导航的刷新点。")
        return
    end
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(mapId, x, y))
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    Say(("%s · 已标记刷新点 %.1f, %.1f"):format(currentTarget.Name, x * 100, y * 100))
end

local RenderTarget
local function MakeCard()
    if panel then return end
    panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    panel:SetSize(206, 75)
    panel:SetPoint("CENTER", UIParent, "CENTER", -120, 145)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    panel:SetBackdropColor(0.06, 0.09, 0.12, 0.96)
    panel:SetBackdropBorderColor(0.32, 0.50, 0.53, 1)
    local titleBar = CreateFrame("Frame", nil, panel)
    titleBar:SetPoint("TOPLEFT", 8, -5)
    titleBar:SetPoint("TOPRIGHT", -8, -5)
    titleBar:SetHeight(19)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        if not InCombatLockdown() then panel:StartMoving() end
    end)
    titleBar:SetScript("OnDragStop", function() panel:StopMovingOrSizing() end)
    local title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("LEFT", 1, 0)
    title:SetTextColor(0.46, 0.91, 0.82)
    title:SetText("找怪目标")

    targetButton = CreateFrame("Button", nil, panel, "SecureActionButtonTemplate")
    targetButton:SetPoint("TOPLEFT", 9, -27)
    targetButton:SetSize(188, 22)
    targetButton:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
    targetButton:GetHighlightTexture():SetVertexColor(0.11, 0.28, 0.27, 0.48)
    targetButton:RegisterForClicks("AnyUp", "AnyDown")
    targetButton:SetAttribute("type1", "macro")
    local icon = Paint(targetButton, "ARTWORK", 0.35, 0.92, 0.80)
    icon:SetSize(8, 8)
    icon:SetPoint("LEFT", 5, 0)
    icon:SetRotation(math.pi / 4)
    local name = targetButton:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    name:SetPoint("LEFT", 21, 0)
    name:SetPoint("RIGHT", -3, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    targetButton.nameLabel = name
    targetButton:SetScript("OnEnter", function(self)
        if currentTarget then Tip(self, currentTarget.Name, "点击尝试选中附近的同名怪物。") end
    end)
    targetButton:SetScript("OnLeave", HideTip)

    statusText = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("TOPLEFT", 10, -33)
    statusText:SetPoint("RIGHT", -10, 0)
    statusText:SetJustifyH("LEFT")

    mapButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    mapButton:SetPoint("BOTTOMRIGHT", -8, 5)
    mapButton:SetSize(52, 21)
    mapButton:SetText("地图")
    mapButton:SetScript("OnClick", SetWaypoint)
    mapButton:SetScript("OnEnter", function(self)
        Tip(self, "刷新点", "标记 Questie 记录的刷新点，可以通过游戏导航前往。")
    end)
    mapButton:SetScript("OnLeave", HideTip)

    nextButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    nextButton:SetPoint("RIGHT", mapButton, "LEFT", -3, 0)
    nextButton:SetSize(110, 21)
    nextButton:SetScript("OnClick", function()
        if InCombatLockdown() or #targets < 2 then return end
        targetIndex = targetIndex % #targets + 1
        RenderTarget(targets[targetIndex])
    end)
    panel:Hide()
end

RenderTarget = function(target, message)
    if target ~= currentTarget then
        currentTarget = target
        targetButton:SetAttribute("macrotext1", target and ("/targetexact " .. target.Name) or nil)
        UpdatePlateMarkers()
    end
    if target then
        targetButton.nameLabel:SetText(target.Name)
        nextButton:SetText(("切换目标 %d/%d"):format(targetIndex, #targets))
    else
        statusText:SetText(message or "这个任务暂无可定位的怪物。")
    end
    targetButton:SetShown(target ~= nil)
    statusText:SetShown(target == nil)
    mapButton:SetShown(target ~= nil and type(target.Spawns) == "table" and next(target.Spawns) ~= nil)
    nextButton:SetShown(target ~= nil and #targets > 1)
end

local function UpdateChecks()
    for _, button in pairs(rowButtons) do
        button.check:SetShown(button.questId ~= nil and button.questId == selectedQuestId)
    end
end

local function IsFinished(quest)
    local state = quest.IsComplete and quest:IsComplete()
    return quest.isComplete or state == 1 or state == -1
end

local function RefreshSelected()
    if InCombatLockdown() then return end
    local quest = selectedQuestId and trackerData.GetQuest(selectedQuestId)
    if selectedQuestId and (
        (type(trackerData.ContainsQuest) == "function" and not trackerData.ContainsQuest(selectedQuestId))
        or (type(tracker.IsTrackedByQuestie) == "function" and not tracker.IsTrackedByQuestie(selectedQuestId))
        or (quest and IsFinished(quest))
    ) then
        selectedQuestId = nil
        UpdateChecks()
    end
    if not selectedQuestId then
        if panel then
            RenderTarget(nil)
            panel:Hide()
        end
        return
    end

    MakeCard()
    targets = quest and addon.GetTargets(quest) or {}
    targetIndex = 1
    if currentTarget then
        for i, target in ipairs(targets) do
            if target.Id == currentTarget.Id then targetIndex = i; break end
        end
    end
    RenderTarget(targets[targetIndex], (not quest or quest.objectivesLoaded == false) and "正在等待读取任务目标…" or nil)
    panel:Show()
end

local function ChangeSelection(questId)
    if InCombatLockdown() then
        Say("脱离战斗后可以切换找怪任务。")
        return
    end
    if selectedQuestId == questId then questId = nil end
    selectedQuestId = questId
    if currentTarget then RenderTarget(nil) end
    UpdateChecks()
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
    button.check = Paint(button, "ARTWORK", 0.38, 0.95, 0.78)
    button.check:SetPoint("TOPLEFT", 2, -2)
    button.check:SetPoint("BOTTOMRIGHT", -2, 2)
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
    button:GetHighlightTexture():SetVertexColor(0.16, 0.25, 0.24, 0.5)
    button:SetScript("OnEnter", function(self)
        Tip(self, "任务找怪", self.questId == selectedQuestId and "再点一次取消找怪。"
            or "点选这条任务，同时只追踪一条。")
    end)
    button:SetScript("OnLeave", HideTip)
    button:SetScript("OnClick", function(self)
        if self.questId and line.mode == "quest" and line.Quest and self.questId == line.Quest.Id then
            ChangeSelection(self.questId)
        end
    end)
    rowButtons[line] = button
    return button
end

local function SyncRows()
    rowCount = 0
    for line, button in pairs(rowButtons) do
        if line.mode ~= "quest" or not line.Quest or IsFinished(line.Quest) or not line:IsShown() then
            button.questId = nil
            button:Hide()
        end
    end
    linePool.ForEachQuestTitleLine(function(line)
        if line:IsShown() and line.Quest and type(line.Quest.Id) == "number" and not IsFinished(line.Quest) then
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
    if selectedQuestId then RefreshSelected() end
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
    local pool = loader:ImportModule("TrackerLinePool")
    if type(pool) ~= "table" or type(trackerData) ~= "table" or type(tracker) ~= "table"
        or type(pool.ForEachQuestTitleLine) ~= "function" or type(pool.HideUnusedLines) ~= "function"
        or type(pool.UpdateQuestLines) ~= "function" or type(trackerData.GetQuest) ~= "function" then
        return
    end
    linePool = pool
    hooksecurefunc(pool, "HideUnusedLines", Schedule)
    hooksecurefunc(pool, "UpdateQuestLines", function(questId)
        if questId == selectedQuestId then Schedule() end
    end)
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("QUEST_REMOVED")
    Schedule()
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        Setup()
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        ShowPlateMarker(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local marker = visibleMarkers[unit]
        if marker then marker:Hide(); visibleMarkers[unit] = nil end
    elseif event == "PLAYER_REGEN_ENABLED" or unit == selectedQuestId then
        Schedule()
    end
end)

SLASH_QUESTIEMOBFOCUS1 = "/qmf"
SlashCmdList.QUESTIEMOBFOCUS = function()
    if not linePool then
        Say("当前 Questie 版本的追踪器接口不可用。")
    elseif selectedQuestId then
        ChangeSelection(nil)
    else
        Say("点任务标题左侧的小方框开始找怪。")
    end
end
