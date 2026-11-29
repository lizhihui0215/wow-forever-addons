-- MyCNLocale: Standalone non-invasive localization hub for WoW Forever (1.60.1)
local addonName, ns = ...
local Hub = {}
_G.MyCNLocale = Hub

local hookedObjects = setmetatable({}, { __mode = "k" })
local inSetText = setmetatable({}, { __mode = "k" })

-- Safely translate a single FontString or Button text using exact dict or prefix rules
function Hub.TranslateText(text, exactMap, prefixMap)
    if issecretvalue and issecretvalue(text) then return nil end
    if type(text) ~= "string" then return nil end
    local okEmpty, isEmpty = pcall(function() return text == "" end)
    if not okEmpty or isEmpty then return nil end
    if exactMap and exactMap[text] then
        return exactMap[text]
    end
    if prefixMap then
        for _, rule in ipairs(prefixMap) do
            local okSub, newText, count = pcall(string.gsub, text, rule[1], rule[2])
            if okSub and count and count > 0 then
                return newText
            end
        end
    end
    return nil
end

local function ApplyOnce(obj, exactMap, prefixMap)
    if not obj or not obj.GetText or not obj.SetText then return end
    if obj.IsForbidden and obj:IsForbidden() then return end
    local ok, cur = pcall(obj.GetText, obj)
    if not ok or type(cur) ~= "string" then return end
    if issecretvalue and issecretvalue(cur) then return end
    local rep = Hub.TranslateText(cur, exactMap, prefixMap)
    if rep then
        local okDiff, diff = pcall(function() return rep ~= cur end)
        if okDiff and diff then
            inSetText[obj] = true
            pcall(obj.SetText, obj, rep)
            inSetText[obj] = nil
        end
    end
end

-- Attach a one-time taint-safe SetText hook so future dynamic updates translate in the exact same frame (zero flicker)
local function EnsureSetTextHook(obj, exactMap, prefixMap, skipHook)
    if skipHook or not obj or type(obj.SetText) ~= "function" then return end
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
        pcall(hooksecurefunc, obj, "SetText", function(self, newText)
            if inSetText[self] then return end
            if issecretvalue and issecretvalue(newText) then return end
            if type(newText) ~= "string" then return end
            local rep = Hub.TranslateText(newText, entry.exact, entry.prefix)
            if rep then
                local okDiff, diff = pcall(function() return rep ~= newText end)
                if okDiff and diff then
                    inSetText[self] = true
                    pcall(self.SetText, self, rep)
                    inSetText[self] = nil
                end
            end
        end)
    end
end

-- Recursively walk a frame's regions and child frames to translate visible UI text
function Hub.TranslateFrame(frame, exactMap, prefixMap, depth, skipHook)
    if not frame or (depth or 0) > 8 then return end
    if frame.IsForbidden and frame:IsForbidden() then return end
    -- Shared GameTooltip should be translated on demand without permanent per-addon SetText hooks
    if skipHook == nil and frame == _G.GameTooltip then skipHook = true end

    if frame.GetText and frame.SetText then
        ApplyOnce(frame, exactMap, prefixMap)
        EnsureSetTextHook(frame, exactMap, prefixMap, skipHook)
    end

    if frame.GetRegions then
        local ok, regions = pcall(function() return { frame:GetRegions() } end)
        if ok and regions then
            for _, r in ipairs(regions) do
                if r and r.GetObjectType and r:GetObjectType() == "FontString" then
                    ApplyOnce(r, exactMap, prefixMap)
                    EnsureSetTextHook(r, exactMap, prefixMap, skipHook)
                end
            end
        end
    end

    if frame.GetChildren then
        local ok, children = pcall(function() return { frame:GetChildren() } end)
        if ok and children then
            for _, c in ipairs(children) do
                Hub.TranslateFrame(c, exactMap, prefixMap, (depth or 0) + 1, skipHook)
            end
        end
    end
end
