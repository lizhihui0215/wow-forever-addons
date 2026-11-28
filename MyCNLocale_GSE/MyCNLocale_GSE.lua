if GetLocale() ~= "zhCN" then return end

local function ApplyGSELocale()
    if not LibStub then return end
    local AceLocale = LibStub("AceLocale-3.0", true)
    if not AceLocale then return end
    local L = AceLocale:GetLocale("GSE", true)
    if type(L) ~= "table" then return end
    L["GSE\nAction Bar\n%d"] = "GSE\n动作条\n%d"
    L["%d corrupt sequence(s) found \226\128\148 showing resolution options."] = "发现 %d 个损坏的序列 — 正在显示修复选项。"
    L["GSE Developer Debug settings are active.\n\nActive: %s\n\nThese settings can create heavy logging during gameplay or loading."] = "GSE 开发者调试设置已开启。\n\n当前启用：%s\n\n这些设置可能在游戏或加载期间产生大量日志。"
end

ApplyGSELocale()
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
    ApplyGSELocale()
    self:UnregisterAllEvents()
end)
