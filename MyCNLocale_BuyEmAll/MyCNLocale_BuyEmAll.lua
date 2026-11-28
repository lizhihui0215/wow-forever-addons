if GetLocale() ~= "zhCN" then return end

local Hub = _G.MyCNLocale

local EXACT = {
    ["BuyEmAllForeverFix"] = "批量购买助手",
    ["Stack"] = "一组",
    ["Max"] = "最大",
    ["Buy"] = "购买",
    ["Cancel"] = "取消",
}

local PREFIX = {
    { "^Cost: ", "总花费：" },
    { "^Max: (%d+)%s+Stack: (%d+)%s+Bundle: (%d+)$", "最多可买：%1   每组：%2   每份：%3" },
    { "^Max: (%d+)%s+Stack: (%d+)$", "最多可买：%1   每组：%2" },
}

local function ApplyBuyEmAllLocale()
    if StaticPopupDialogs and StaticPopupDialogs["BUYEMALLFOREVERFIX_CONFIRM"] then
        StaticPopupDialogs["BUYEMALLFOREVERFIX_CONFIRM"].text = "确认购买 %s 吗？\n\n总花费：%s"
    end
    local frame = _G.BuyEmAllForeverFixFrame
    if frame and not frame._cnHooked then
        frame._cnHooked = true
        Hub.TranslateFrame(frame, EXACT, PREFIX)
        frame:HookScript("OnShow", function(self)
            C_Timer.After(0, function() Hub.TranslateFrame(self, EXACT, PREFIX) end)
        end)
        -- Also translate dynamically when the user types a new quantity
        for _, c in ipairs({ frame:GetChildren() }) do
            if c and c.GetObjectType and c:GetObjectType() == "EditBox" then
                c:HookScript("OnTextChanged", function()
                    C_Timer.After(0, function() Hub.TranslateFrame(frame, EXACT, PREFIX) end)
                end)
            end
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
    ApplyBuyEmAllLocale()
    self:UnregisterAllEvents()
end)
