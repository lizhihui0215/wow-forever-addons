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

local events = CreateFrame("Frame")
local marker, currentPlate, plateUnit
local inDungeon, queued, reportedAnchorError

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
    local attackable = UnitCanAttack("player", "target")
    local dead = UnitIsDeadOrGhost("target")
    if IsSecret(attackable) or not attackable or (not IsSecret(dead) and dead) then
        HideMarker()
        return
    end

    local plate = C_NamePlate.GetNamePlateForUnit("target")
    if not plate or (plate.IsForbidden and plate:IsForbidden()) or not plate:IsShown() then
        HideMarker()
        return
    end
    if plate == currentPlate then return end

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
    local unit = plate.namePlateUnitToken
    plateUnit = not IsSecret(unit) and unit or nil
    currentPlate = plate
    marker:Show()
end

local function QueueUpdate()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = nil
        if inDungeon then UpdateMarker() end
    end)
end

local function UpdateInstance()
    local _, instanceType = IsInInstance()
    inDungeon = (instanceType == "party" or instanceType == "raid")
        and C_NamePlate and type(C_NamePlate.GetNamePlateForUnit) == "function"
    if inDungeon then
        events:RegisterEvent("PLAYER_TARGET_CHANGED")
        events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
        events:RegisterUnitEvent("UNIT_FLAGS", "target")
        UpdateMarker()
    else
        events:UnregisterEvent("PLAYER_TARGET_CHANGED")
        events:UnregisterEvent("NAME_PLATE_UNIT_ADDED")
        events:UnregisterEvent("NAME_PLATE_UNIT_REMOVED")
        events:UnregisterEvent("UNIT_FLAGS")
        HideMarker()
    end
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_ENTERING_WORLD" then
        UpdateInstance()
    elseif inDungeon then
        if event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
            if event == "NAME_PLATE_UNIT_REMOVED" and not IsSecret(unit) and unit == plateUnit then HideMarker() end
            QueueUpdate()
        else
            UpdateMarker()
        end
    end
end)
