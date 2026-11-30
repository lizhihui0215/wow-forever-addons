local _, addon = ...

-- SetPortraitTexture can produce a dynamic texture. Retain the texture itself
-- so its portrait survives changing targets or rebuilding the button page.
local cache = {}
local MAX_PORTRAITS = 30
local access = 0

function addon.ReleasePortrait(button)
    local entry = button.cachedPortrait
    if not entry then return end
    entry.texture:Hide()
    entry.button, button.cachedPortrait = nil, nil
end

local function FindRecord(key)
    local oldest
    for _, entry in ipairs(cache) do
        if not entry.button then
            if entry.key == key then return entry end
            if not oldest or entry.used < oldest.used then oldest = entry end
        end
    end
    return nil, oldest
end

function addon.DrawPortrait(button, key, guid)
    local entry = button.cachedPortrait
    if entry and entry.key ~= key then
        addon.ReleasePortrait(button)
        entry = nil
    end

    if not entry and not InCombatLockdown() then
        local available, oldest = FindRecord(key)
        entry = available
        if not entry and guid and SetPortraitTexture then
            if #cache < MAX_PORTRAITS then
                entry = {texture = button:CreateTexture(nil, "ARTWORK")}
                cache[#cache + 1] = entry
            else
                entry = oldest
            end
            if entry then entry.key, entry.guid = key, nil end
        end
        if entry then
            if entry.anchor ~= button then
                entry.texture:SetParent(button)
                entry.texture:ClearAllPoints()
                entry.texture:SetAllPoints(button.icon)
                entry.texture:SetTexCoord(0, 1, 0, 1)
                entry.anchor = button
            end
            entry.button, button.cachedPortrait = button, entry
        end
    end

    if entry then
        if guid and SetPortraitTexture and entry.guid ~= guid then
            SetPortraitTexture(entry.texture, "target")
            entry.guid = guid
        end
        access = access + 1
        entry.used = access
        entry.texture:Show()
        button.icon:Hide()
        button.livePortraitGuid, button.livePortraitKey = nil, nil
        return true
    end

    button.icon:Show()
    if not guid or not SetPortraitTexture then return button.livePortraitKey == key end
    if button.livePortraitGuid ~= guid then
        SetPortraitTexture(button.icon, "target")
        button.icon:SetTexCoord(0, 1, 0, 1)
        button.livePortraitGuid, button.livePortraitKey = guid, key
    end
    return true
end
