-- MyCNLocale: Standalone non-invasive localization hub for WoW Forever (1.60.1)
local addonName, ns = ...
local Hub = {}
_G.MyCNLocale = Hub

local issecret = _G.issecretvalue
local hookedObjects = setmetatable({}, { __mode = "k" })
local inSetText = setmetatable({}, { __mode = "k" })
local lastSeen = setmetatable({}, { __mode = "k" })

-- Fast, zero-allocation text translator (safe for 1.60.1 secret strings)
function Hub.TranslateText(text, exactMap, prefixMap)
    if issecret and issecret(text) then return nil end
    if type(text) ~= "string" or text == "" then return nil end
    if exactMap then
        local hit = exactMap[text]
        if hit then return hit end
    end
    if prefixMap then
        for i = 1, #prefixMap do
            local rule = prefixMap[i]
            local newText, count = text:gsub(rule[1], rule[2])
            if count and count > 0 then
                return newText
            end
        end
    end
    return nil
end

local function ApplyOnce(obj, exactMap, prefixMap)
    if not obj or not obj.GetText or not obj.SetText then return end
    if obj.IsForbidden and obj:IsForbidden() then return end
    local cur = obj:GetText()
    if issecret and issecret(cur) then return end
    if type(cur) ~= "string" or cur == "" then return end
    -- Fast path: skip unchanged FontStrings in O(1) without running regex rules
    if lastSeen[obj] == cur then return end
    local rep = Hub.TranslateText(cur, exactMap, prefixMap)
    if rep and rep ~= cur then
        inSetText[obj] = true
        obj:SetText(rep)
        inSetText[obj] = nil
        lastSeen[obj] = rep
    else
        lastSeen[obj] = cur
    end
end

-- Optional one-time taint-safe SetText hook (use only on small dynamic frames like Tutorial/BuyEmAll)
local function EnsureSetTextHook(obj, exactMap, prefixMap)
    if not obj or type(obj.SetText) ~= "function" then return end
    if obj.IsForbidden and obj:IsForbidden() then return end
    local entry = hookedObjects[obj]
    if entry then
        entry.exact = exactMap
        entry.prefix = prefixMap
        return
    end
    entry = { exact = exactMap, prefix = prefixMap }
    hookedObjects[obj] = entry
    if type(hooksecurefunc) == "function" then
        hooksecurefunc(obj, "SetText", function(self, newText)
            if inSetText[self] then return end
            if issecret and issecret(newText) then return end
            if type(newText) ~= "string" or newText == "" then return end
            if lastSeen[self] == newText then return end
            local rep = Hub.TranslateText(newText, entry.exact, entry.prefix)
            if rep and rep ~= newText then
                inSetText[self] = true
                self:SetText(rep)
                inSetText[self] = nil
                lastSeen[self] = rep
            else
                lastSeen[self] = newText
            end
        end)
    end
end

-- Recursively walk a frame's regions and child frames to translate visible UI text
-- Pass hookSetText=true ONLY for small, frequently-refreshed popups (not large scroll lists)
function Hub.TranslateFrame(frame, exactMap, prefixMap, depth, hookSetText)
    if not frame or (depth or 0) > 8 then return end
    if frame.IsForbidden and frame:IsForbidden() then return end

    if frame.GetText and frame.SetText then
        ApplyOnce(frame, exactMap, prefixMap)
        if hookSetText then EnsureSetTextHook(frame, exactMap, prefixMap) end
    end

    if frame.GetRegions then
        local n = select("#", frame:GetRegions())
        for i = 1, n do
            local r = select(i, frame:GetRegions())
            if r and r.GetObjectType and r:GetObjectType() == "FontString" then
                ApplyOnce(r, exactMap, prefixMap)
                if hookSetText then EnsureSetTextHook(r, exactMap, prefixMap) end
            end
        end
    end

    if frame.GetChildren then
        local n = select("#", frame:GetChildren())
        for i = 1, n do
            local c = select(i, frame:GetChildren())
            if c then
                Hub.TranslateFrame(c, exactMap, prefixMap, (depth or 0) + 1, hookSetText)
            end
        end
    end
end
