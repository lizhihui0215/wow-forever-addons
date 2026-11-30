local _, addon = ...

function addon.CreateTargetDiamond(size)
    local marker = CreateFrame("Frame", nil, UIParent)
    marker:SetFrameStrata("HIGH")
    marker:SetSize(size, size)
    marker:EnableMouse(false)

    local rim = marker:CreateTexture(nil, "BACKGROUND")
    rim:SetColorTexture(0.07, 0.10, 0.13)
    rim:SetAllPoints()
    rim:SetRotation(math.pi / 4)

    local fill = marker:CreateTexture(nil, "ARTWORK")
    fill:SetColorTexture(0.35, 0.92, 0.80)
    fill:SetSize(size - 4, size - 4)
    fill:SetPoint("CENTER")
    fill:SetRotation(math.pi / 4)
    marker:Hide()
    return marker
end

if not C_NamePlate or type(C_NamePlate.GetNamePlateForUnit) ~= "function" then return end

local events = CreateFrame("Frame")
local marker, currentPlate, plateUnit
local queued, reportedAnchorError

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function HideMarker()
    if currentPlate then
        marker:Hide()
        marker:ClearAllPoints()
    end
    currentPlate, plateUnit = nil, nil
end

local function UpdateMarker()
    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if not plate or (plate.IsForbidden and plate:IsForbidden()) or not plate:IsShown() then
        HideMarker()
        return
    end
    local unit = plate.namePlateUnitToken
    if plate == currentPlate then
        plateUnit = not IsSecret(unit) and unit or nil
        return
    end

    HideMarker()
    marker = marker or addon.CreateTargetDiamond(16)
    local ok, err = pcall(marker.SetPoint, marker, "BOTTOM", plate, "TOP", 0, 2)
    if not ok then
        if not reportedAnchorError and AddonDebugBoardLog then
            reportedAnchorError = true
            AddonDebugBoardLog("QuestieMobFocus", tostring(err))
        end
        return
    end
    plateUnit = not IsSecret(unit) and unit or nil
    currentPlate = plate
    marker:Show()
end

local function QueueUpdate()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = nil
        UpdateMarker()
    end)
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_TARGET_CHANGED")
events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        local exists = UnitExists("target")
        if not currentPlate and (IsSecret(exists) or exists) then QueueUpdate() end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if not currentPlate then return end
        if not plateUnit or IsSecret(unit) then
            QueueUpdate()
        elseif unit == plateUnit then
            HideMarker()
            QueueUpdate()
        end
    else
        UpdateMarker()
    end
end)
