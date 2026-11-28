if GetLocale() ~= "zhCN" then return end

local function ApplyEasyMarksLocale()
    _G["BINDING_HEADER_EASYMARKSFOREVER"] = "EasyMarks 标记轮盘"
    _G["HEADER_EASYMARKSFOREVER"] = "EasyMarks 标记轮盘"
    _G["BINDING_NAME_CLICK EasyMarksForeverToggle:LeftButton"] = "切换目标标记轮盘（战斗中可用）"
    _G["BINDING_NAME_CLICK EasyMarksForeverMouseover:LeftButton"] = "选中鼠标指向目标并打开轮盘（战斗中可用）"
    _G["BINDING_NAME_CLICK EasyMarksForeverWorldToggle:LeftButton"] = "切换地面世界标记轮盘（战斗中可用）"
end

ApplyEasyMarksLocale()

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 ~= "EasyMarksForever" and arg1 ~= "Blizzard_Settings" then
        return
    end
    ApplyEasyMarksLocale()
end)
