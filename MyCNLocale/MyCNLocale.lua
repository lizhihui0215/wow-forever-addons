-- MyCNLocale: Standalone non-invasive localization hub for WoW Forever (1.60.1)
local addonName, ns = ...
local Hub = {}
_G.MyCNLocale = Hub

local issecret = _G.issecretvalue
local select = select
local type = type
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
    if prefixMap and text:find("%a") then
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

local function ApplyText(obj, text, exactMap, prefixMap)
    if inSetText[obj] or (issecret and issecret(text)) then return end
    if type(text) ~= "string" or text == "" then return end
    local cached = lastSeen[obj]
    local rep
    if cached and cached.exact == exactMap and cached.prefix == prefixMap then
        if cached.result == text then return end
        if cached.text == text then rep = cached.result end
    end
    if rep == nil then rep = Hub.TranslateText(text, exactMap, prefixMap) or text end
    if rep ~= text then
        inSetText[obj] = true
        local ok, err = pcall(obj.SetText, obj, rep)
        inSetText[obj] = nil
        if not ok then
            if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog(addonName, tostring(err)) end
            return
        end
    end
    cached = cached or {}
    cached.exact, cached.prefix, cached.text, cached.result = exactMap, prefixMap, text, rep
    lastSeen[obj] = cached
end

local function ApplyOnce(obj, exactMap, prefixMap)
    if not obj or not obj.GetText or not obj.SetText then return end
    if obj.IsForbidden and obj:IsForbidden() then return end
    ApplyText(obj, obj:GetText(), exactMap, prefixMap)
end

-- Optional one-time taint-safe SetText hook (use only on small dynamic frames like Tutorial/BuyEmAll)
local function EnsureSetTextHook(obj, exactMap, prefixMap)
    if not obj or type(obj.SetText) ~= "function" or type(hooksecurefunc) ~= "function" then return end
    if obj.IsForbidden and obj:IsForbidden() then return end
    local entry = hookedObjects[obj]
    if entry then
        entry.exact = exactMap
        entry.prefix = prefixMap
        return
    end
    entry = { exact = exactMap, prefix = prefixMap }
    hookedObjects[obj] = entry
    hooksecurefunc(obj, "SetText", function(self, newText)
        if self.IsForbidden and self:IsForbidden() then return end
        ApplyText(self, newText, entry.exact, entry.prefix)
    end)
end

-- O(N) zero-table vararg walkers (calls GetRegions/GetChildren once per frame instead of N+1 times)
local function WalkRegions(exactMap, prefixMap, hookSetText, ...)
    for i = 1, select("#", ...) do
        local r = select(i, ...)
        if r and r.GetObjectType and r:GetObjectType() == "FontString" then
            ApplyOnce(r, exactMap, prefixMap)
            if hookSetText then EnsureSetTextHook(r, exactMap, prefixMap) end
        end
    end
end

local function WalkChildren(exactMap, prefixMap, nextDepth, hookSetText, ...)
    for i = 1, select("#", ...) do
        local c = select(i, ...)
        if c then
            Hub.TranslateFrame(c, exactMap, prefixMap, nextDepth, hookSetText)
        end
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
        WalkRegions(exactMap, prefixMap, hookSetText, frame:GetRegions())
    end

    if frame.GetChildren then
        WalkChildren(exactMap, prefixMap, (depth or 0) + 1, hookSetText, frame:GetChildren())
    end
end
