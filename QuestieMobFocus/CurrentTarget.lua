local _, addon = ...

local function CreateTargetDiamond(size, isSelected)
    local marker = CreateFrame("Frame", nil, UIParent)
    marker:SetFrameStrata("HIGH")
    marker:SetSize(size, size)
    marker:EnableMouse(false)

    local rim = marker:CreateTexture(nil, "BACKGROUND")
    local fill = marker:CreateTexture(nil, "ARTWORK")
    local fillSize = size - 4
    if isSelected then
        rim:SetColorTexture(0.04, 0.06, 0.14)
        local outline = marker:CreateTexture(nil, "BORDER")
        outline:SetColorTexture(0.91, 0.27, 0.24)
        outline:SetSize(fillSize, fillSize)
        outline:SetPoint("CENTER")
        outline:SetRotation(math.pi / 4)
        fill:SetColorTexture(1, 0.87, 0.42)
        fillSize = fillSize - 3

        local glow = marker:CreateTexture(nil, "BACKGROUND", nil, -1)
        glow:SetTexture("Interface\\Cooldown\\star4")
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(1, 0.72, 0.20)
        glow:SetSize(size * 1.9, size * 1.9)
        glow:SetPoint("CENTER")

        local pulse = glow:CreateAnimationGroup()
        pulse:SetLooping("BOUNCE")
        local fade = pulse:CreateAnimation("Alpha")
        fade:SetFromAlpha(0.60)
        fade:SetToAlpha(0.20)
        fade:SetDuration(0.95)
        fade:SetSmoothing("IN_OUT")
        marker:SetScript("OnShow", function() pulse:Play() end)
        marker:SetScript("OnHide", function() pulse:Stop() end)
    else
        rim:SetColorTexture(0.07, 0.10, 0.13)
        fill:SetColorTexture(0.35, 0.92, 0.80)
    end
    rim:SetAllPoints()
    rim:SetRotation(math.pi / 4)
    fill:SetSize(fillSize, fillSize)
    fill:SetPoint("CENTER")
    fill:SetRotation(math.pi / 4)
    marker:Hide()
    return marker
end

if not C_NamePlate or type(C_NamePlate.GetNamePlateForUnit) ~= "function" then return end

local events = CreateFrame("Frame")
local questMarkers, markedUnits, freeMarkers = {}, {}, {}
local selectedPlate, selectedUnit, selectedMarker, questTarget
local queued, reportedAnchorError

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function IsVisible(plate)
    return plate and not IsSecret(plate) and not (plate.IsForbidden and plate:IsForbidden()) and plate:IsShown()
end

local function AnchorMarker(marker, plate, offset)
    local ok, err = pcall(marker.SetPoint, marker, "BOTTOM", plate, "TOP", 0, offset)
    if not ok then
        marker:ClearAllPoints()
        if not reportedAnchorError and AddonDebugBoardLog then
            reportedAnchorError = true
            AddonDebugBoardLog("QuestieMobFocus", tostring(err))
        end
    end
    return ok
end

local function RemoveQuestMarker(unit)
    local plate = markedUnits[unit]
    if not plate then return end
    local entry = questMarkers[plate]
    markedUnits[unit] = nil
    questMarkers[plate] = nil
    entry.marker:Hide()
    entry.marker:ClearAllPoints()
    freeMarkers[#freeMarkers + 1] = entry.marker
end

local function UpdateQuestPlate(unit, plate)
    if IsSecret(unit) or type(unit) ~= "string" then return end
    if not IsVisible(plate) then RemoveQuestMarker(unit); return end
    local entry = questMarkers[plate]
    if entry and entry.unit ~= unit then RemoveQuestMarker(entry.unit); entry = nil end
    if not questTarget or not addon.MatchesTarget(questTarget, unit) then
        RemoveQuestMarker(unit)
        return
    end
    if markedUnits[unit] ~= plate then RemoveQuestMarker(unit) end
    if not entry then
        local marker = table.remove(freeMarkers) or CreateTargetDiamond(12)
        if not AnchorMarker(marker, plate, 4) then
            freeMarkers[#freeMarkers + 1] = marker
            return
        end
        entry = {unit = unit, marker = marker}
        questMarkers[plate], markedUnits[unit] = entry, plate
    end
    entry.marker:SetShown(plate ~= selectedPlate)
end

local function UpdateSelectedPlate(excludedUnit)
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if not IsVisible(plate) then
        plate = nil
    elseif excludedUnit then
        local unit = plate.namePlateUnitToken
        if (plate == selectedPlate and selectedUnit == excludedUnit)
            or (not IsSecret(unit) and unit == excludedUnit) then plate = nil end
    end
    if selectedPlate == plate then return end

    local previous = selectedPlate and questMarkers[selectedPlate]
    selectedPlate, selectedUnit = nil, nil
    if selectedMarker then
        selectedMarker:Hide()
        selectedMarker:ClearAllPoints()
    end
    if previous then previous.marker:Show() end
    if not plate then return end

    selectedMarker = selectedMarker or CreateTargetDiamond(18, true)
    -- Leave room for the aura icons directly above the nameplate.
    if not AnchorMarker(selectedMarker, plate, 30) then return end
    selectedPlate = plate
    local unit = plate.namePlateUnitToken
    selectedUnit = not IsSecret(unit) and unit or nil
    local duplicate = questMarkers[plate]
    if duplicate then duplicate.marker:Hide() end
    selectedMarker:Show()
end

local function QueueSelectedUpdate()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = nil
        UpdateSelectedPlate()
    end)
end

local function RefreshQuestPlates()
    for unit in pairs(markedUnits) do RemoveQuestMarker(unit) end
    if not questTarget or not C_NamePlate.GetNamePlates then return end
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        if IsVisible(plate) then UpdateQuestPlate(plate.namePlateUnitToken, plate) end
    end
end

function addon.SetQuestPlateTarget(target)
    local changed = (questTarget and (questTarget.Id or questTarget.Name)) ~= (target and (target.Id or target.Name))
    questTarget = target
    if changed then RefreshQuestPlates() end
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_TARGET_CHANGED")
events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_ENTERING_WORLD" then
        UpdateSelectedPlate()
        RefreshQuestPlates()
    elseif event == "PLAYER_TARGET_CHANGED" then
        QueueSelectedUpdate()
    elseif not IsSecret(unit) and type(unit) == "string" then
        if event == "NAME_PLATE_UNIT_ADDED" then
            if questTarget then UpdateQuestPlate(unit, C_NamePlate.GetNamePlateForUnit(unit)) end
            if not selectedPlate then
                local exists = UnitExists("target")
                if IsSecret(exists) or exists then QueueSelectedUpdate() end
            end
        else
            RemoveQuestMarker(unit)
            if selectedPlate then
                if not selectedUnit or selectedUnit == unit then
                    UpdateSelectedPlate(unit)
                    QueueSelectedUpdate()
                end
            end
        end
    end
end)
