-- MyCNLocale: Standalone non-invasive localization hub for WoW Forever (1.60.1)
local addonName, ns = ...
local Hub = {}
_G.MyCNLocale = Hub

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
            local newText, count = text:gsub(rule[1], rule[2])
            if count and count > 0 then
                return newText
            end
        end
    end
    return nil
end

-- Recursively walk a frame's regions and child frames to translate visible UI text
function Hub.TranslateFrame(frame, exactMap, prefixMap, depth)
    if not frame or (depth or 0) > 8 then return end
    if frame.IsForbidden and frame:IsForbidden() then return end

    if frame.GetText and frame.SetText then
        local ok, cur = pcall(frame.GetText, frame)
        if ok and type(cur) == "string" then
            local rep = Hub.TranslateText(cur, exactMap, prefixMap)
            if rep and rep ~= cur then
                pcall(frame.SetText, frame, rep)
            end
        end
    end

    if frame.GetRegions then
        local ok, regions = pcall(function() return { frame:GetRegions() } end)
        if ok and regions then
            for _, r in ipairs(regions) do
                if r and r.GetObjectType and r:GetObjectType() == "FontString" then
                    local ok2, cur = pcall(r.GetText, r)
                    if ok2 and type(cur) == "string" then
                        local rep = Hub.TranslateText(cur, exactMap, prefixMap)
                        if rep and rep ~= cur then
                            pcall(r.SetText, r, rep)
                        end
                    end
                end
            end
        end
    end

    if frame.GetChildren then
        local ok, children = pcall(function() return { frame:GetChildren() } end)
        if ok and children then
            for _, c in ipairs(children) do
                Hub.TranslateFrame(c, exactMap, prefixMap, (depth or 0) + 1)
            end
        end
    end
end
