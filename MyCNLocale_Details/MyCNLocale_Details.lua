if GetLocale() ~= "zhCN" then return end

local function ApplyDetailsLocale()
    if not LibStub then return end
    local AceLocale = LibStub("AceLocale-3.0", true)
    if not AceLocale then return end
    local L = AceLocale:GetLocale("Details", true)
    if type(L) ~= "table" then return end
    L["LE_EXPANSION_CLASSIC"] = "经典旧世"
    L["LE_EXPANSION_BURNING_CRUSADE"] = "燃烧的远征"
    L["LE_EXPANSION_WRATH_OF_THE_LICH_KING"] = "巫妖王之怒"
    L["LE_EXPANSION_CATACLYSM"] = "大地的裂变"
    L["LE_EXPANSION_MISTS_OF_PANDARIA"] = "熊猫人之谜"
    L["LE_EXPANSION_WARLORDS_OF_DRAENOR"] = "德拉诺之王"
    L["LE_EXPANSION_LEGION"] = "军团再临"
    L["LE_EXPANSION_BATTLE_FOR_AZEROTH"] = "争霸艾泽拉斯"
    L["LE_EXPANSION_SHADOWLANDS"] = "暗影国度"
    L["LE_EXPANSION_DRAGONFLIGHT"] = "巨龙时代"
    L["LE_EXPANSION_WAR_WITHIN"] = "地心之战"
    L["LE_EXPANSION_MIDNIGHT"] = "至暗之夜"
    L["STRING_ATTRIBUTE_DAMAGE_MYSPELLS"] = "伤害法术"
    L["STRING_ATTRIBUTE_HEAL_MYSPELLS"] = "治疗法术"
    L["STRING_ATTRIBUTE_HEAL_POTIONS"] = "药水"
    L["STRING_OPTIONS_LASTNAME"] = "隐藏姓氏/后缀"
    L["STRING_OPTIONS_PROFILE_KEEPSIZES"] = "保持组合窗口各自尺寸"
    L["STRING_OPTIONS_PROFILE_KEEPSIZES_DESC"] = "组合在一起的窗口保留各自的宽高，而不是统一跟随主窗口大小。不同尺寸的窗口会居中对齐，位置可能略有偏移。需要启用“保存尺寸和位置”。"
end

ApplyDetailsLocale()
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
    ApplyDetailsLocale()
    self:UnregisterAllEvents()
end)
