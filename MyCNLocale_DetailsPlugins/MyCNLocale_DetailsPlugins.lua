if GetLocale() ~= "zhCN" then return end

local TRANSLATIONS = {
    ["Details_Threat"] = {
        ["STRING_PLUGIN_NAME"] = "仇恨统计 (Tiny Threat)",
        ["STRING_SLASH_ANIMATE"] = "动画",
        ["STRING_SLASH_SPEED"] = "刷新速度",
        ["STRING_SLASH_AMOUNT"] = "数量",
        ["STRING_COMMAND_LIST"] = "可用命令：",
        ["STRING_SLASH_SPEED_DESC"] = "修改窗口刷新间隔（秒），允许范围 0.1 到 3.0",
        ["STRING_SLASH_SPEED_CHANGED"] = "刷新速度已修改为 ",
        ["STRING_SLASH_SPEED_CURRENT"] = "当前刷新速度为 ",
    },
    ["Details_EncounterDetails"] = {
        ["STRING_PLUGIN_NAME"] = "首领战详情",
        ["STRING_WINDOW_TITLE"] = "Details! 首领战详情",
        ["STRING_TOTAL_DAMAGE"] = "总伤害",
        ["STRING_TOTAL_HEAL"] = "总治疗",
        ["STRING_SHOW_ALL_DATA"] = "显示全程数据",
        ["STRING_SHOW_PHASE_DATA"] = "仅显示当前阶段详情",
        ["STRING_NOT IMPLEMENTED"] = "尚未实现",
        ["STRING_DIED"] = "死亡",
        ["STRING_MELEE_DAMAGE"] = "近战伤害",
        ["STRING_DAMAGE_TAKEN_REPORT"] = "承受伤害统计：",
        ["STRING_ABILITY_DAMAGE"] = "技能伤害",
        ["STRING_DAMAGE_TAKEN"] = "承受伤害",
        ["STRING_TOOK_DAMAGE_FROM"] = "伤害来源：",
        ["STRING_INTERRUPT_BY"] = "打断者：",
        ["STRING_DISPELLED_BY"] = "驱散者：",
        ["STRING_DEAD_LOG"] = "阵亡前数秒记录：",
        ["STRING_CURRENT"] = "当前",
        ["STRING_TRY"] = "战斗",
        ["STRING_DAMAGE_AT"] = "承受伤害",
        ["STRING_INFLICTED_BY"] = "造成伤害者：",
        ["STRING_INFLICTED"] = "造成伤害",
        ["STRING_ADDS"] = "小怪",
        ["STRING_INTERRUPTS"] = "打断",
        ["STRING_INTERRUPTS_OF"] = "打断目标：",
        ["STRING_DISPELLS_OF"] = "驱散目标：",
        ["STRING_DISPELLS"] = "驱散",
        ["STRING_DEATH_LOG"] = "死亡记录",
        ["STRING_FIGHT_SUMMARY"] = "战斗摘要",
        ["STRING_FIGHT_GRAPHIC"] = "图表与阶段",
        ["STRING_FIGHT_EMOTES"] = "首领喊话/表情",
        ["STRING_FIGHT_SPELLS"] = "首领技能与光环",
        ["STRING_TOOLTIP"] = "打开首领战详情窗口",
        ["STRING_LAST_COOLDOWN"] = "最后使用的减伤/大技能",
        ["STRING_NOLAST_COOLDOWN"] = "未使用大技能",
        ["STRING_BOSS_NOT_REGISTRED"] = "该首领战尚未在 Details! 中注册。\n请确认已在选人界面的插件列表中启用对应副本模块。",
        ["STRING_HOLDSHIFT"] = "按住 SHIFT 查看技能说明",
        ["STRING_ADDS_HELP"] = "鼠标悬停 |cFF00FF00向上箭头|r\n查看承受伤害，|cFFFF0000向下箭头|r\n查看造成伤害。|cFFFFFF00点击箭头|r：\n通报提示框中的数据。",
        ["STRING_INTERRIPT_HELP"] = "|cFFFFFF00点击|r进度条：打开通报窗口。\n右侧显示成功打断次数与总施法次数。",
        ["STRING_DISPELL_HELP"] = "\n|cFFFFFF00点击|r进度条：打开通报窗口。",
        ["STRING_DEATHS_HELP"] = "\n|cFFFFFF00点击|r进度条：打开通报窗口。",
        -- Mechanic types
        ["STRING_HEAL"] = "治疗",
        ["STRING_LOWDPS"] = "DPS不足",
        ["STRING_LOWHEAL"] = "治疗不足",
        ["STRING_VOIDZONE"] = "躲避黑水/技能区域",
        ["STRING_DISPELL"] = "驱散",
        ["STRING_INTERRUPT"] = "打断",
        ["STRING_POSITIONING"] = "站位",
        ["STRING_RUNAWAY"] = "远离",
        ["STRING_TANKSWITCH"] = "换坦",
        ["STRING_MECHANIC"] = "机制",
        ["STRING_CROWDCONTROL"] = "控制",
        ["STRING_TANKCOOLDOWN"] = "坦克减伤",
        ["STRING_KILLADD"] = "转火小怪",
        ["STRING_SPREADOUT"] = "分散",
        ["STRING_STOPCAST"] = "停手/停读条",
        ["STRING_FACING"] = "面向",
        ["STRING_STACK"] = "集合",
    },
    ["Details_Vanguard"] = {
        ["STRING_PLUGIN_NAME"] = "坦克监控 (Vanguard)",
        ["STRING_HEALVSDAMAGETOOLTIP"] = "预期治疗：未来数秒内预计受到的治疗量。\n预期伤害：Vanguard 根据近几秒平均承伤推算。\n\n|cff33CC00*点击查看更多信息。",
        ["STRING_AVOIDVSHITSTOOLTIP"] = "近几秒内躲闪/招架与实际被击中次数的对比。\n\n|cff33CC00*点击查看更多信息。",
        ["STRING_DAMAGESCROLL"] = "最近一次受到的伤害数值。",
        ["STRING_REPORT"] = "Details 坦克监控报告",
        ["STRING_REPORT_AVOIDANCE"] = "免伤统计：",
        ["STRING_REPORT_AVOIDANCE_TOOLTIP"] = "发送免伤统计报告",
        ["STRING_HEALRECEIVED"] = "受到治疗",
        ["STRING_HPS"] = "每秒受疗 (RHPS)",
        ["STRING_HITS"] = "被击中次数",
        ["STRING_DODGE"] = "躲闪",
        ["STRING_PARRY"] = "招架",
        ["STRING_DAMAGETAKEN"] = "承受伤害",
        ["STRING_DTPS"] = "每秒承伤 (DTPS)",
        ["STRING_DEBUFF"] = "减益 (Debuff)",
        ["STRING_DURATION"] = "持续时间",
    },
}

local function PatchAceLocales()
    local AceLocale = LibStub and LibStub("AceLocale-3.0", true)
    if not AceLocale then return end
    for app, dict in pairs(TRANSLATIONS) do
        local loc = AceLocale:GetLocale(app, true)
        if type(loc) == "table" then
            for k, v in pairs(dict) do
                rawset(loc, k, v)
            end
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" or (event == "ADDON_LOADED" and name and name:find("^Details")) then
        PatchAceLocales()
    end
end)
