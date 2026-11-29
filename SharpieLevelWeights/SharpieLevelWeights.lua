-- SharpieLevelWeights v1.0.0
-- 目的：把 SharpiesGearJudge 的「练级档」权重拉回练级实际。
-- 主插件的练级权重来自 SimStudio 的满级站桩 DPS 曲线，护甲只值 0.032/点、
-- 敏捷却给 2.02/点、抗性 0 分 —— 结果「-129 护甲 +7 智力」被判成提升。
-- 本模块只在运行时改内存里的 MSC.CurrentClass.LevelingWeights，不碰任何原文件；
-- /sgjw off 可一键还原。
--
-- 默认倍率（52 级惩戒练级档 → 实际值）：
--   护甲 0.032 × 4.0  = 0.128
--   敏捷 2.021 × 0.15 = 0.303
--   耐力 0.800 × 1.25 = 1.000
--   智力 1.272 × 0.80 = 1.018
--   火抗 0        + 2.0 分/点（原件没有，直接补上）
--   力量不变（2.118）

local defaults = {
    enabled = true,
    armor   = 4.0,   -- 护甲倍率
    agi     = 0.15,  -- 敏捷倍率
    stam    = 1.25,  -- 耐力倍率
    intel   = 0.80,  -- 智力倍率
    fire    = 2.0,   -- 火焰抗性：每点固定分值（绝对值，不是倍率）
}

local STATS = {
    armor = "ITEM_MOD_ARMOR_SHORT",
    agi   = "ITEM_MOD_AGILITY_SHORT",
    stam  = "ITEM_MOD_STAMINA_SHORT",
    intel = "ITEM_MOD_INTELLECT_SHORT",
    fire  = "ITEM_MOD_FIRE_RESISTANCE_SHORT",
}

local DB
local originals = setmetatable({}, { __mode = "k" })
local applied = false

local function Out(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccff[练级权重]|r " .. tostring(msg))
end

local function InitDB()
    if type(SharpieLevelWeightsDB) ~= "table" then SharpieLevelWeightsDB = {} end
    DB = SharpieLevelWeightsDB
    for k, v in pairs(defaults) do
        if type(DB[k]) ~= type(v) or (type(v) == "number" and not (DB[k] >= 0 and DB[k] < math.huge)) then
            DB[k] = v
        end
    end
end

local function WeightsTable()
    local MSC = _G.MSC
    if not MSC or not MSC.CurrentClass then return nil end
    return MSC.CurrentClass.LevelingWeights
end

local function InvalidateScores()
    local MSC = _G.MSC
    if MSC and MSC.BumpScoringRevision then MSC:BumpScoringRevision() end
end

local function Apply()
    local w = WeightsTable()
    if not w then return false end
    if not DB or not DB.enabled then return true end

    local bands = 0
    for key, weights in pairs(w) do
        if type(key) == "string" and key:find("^Leveling") and type(weights) == "table" then
            bands = bands + 1
            local o = originals[weights] or {}
            originals[weights] = o
            for field, statKey in pairs(STATS) do
                if o[field] == nil then o[field] = weights[statKey] or false end
                if field ~= "fire" then
                    weights[statKey] = (o[field] or 0) * DB[field]
                end
            end
            weights[STATS.fire] = DB.fire
        end
    end
    applied = bands > 0
    if bands > 0 then
        InvalidateScores()
        Out(string.format("已矫正 %d 个练级档（护甲×%.2f 敏捷×%.2f 耐力×%.2f 智力×%.2f 火抗 %.1f/点）",
            bands, DB.armor, DB.agi, DB.stam, DB.intel, DB.fire))
    end
    return applied
end

local function Revert()
    local changed = next(originals) ~= nil
    for weights, o in pairs(originals) do
        for field, statKey in pairs(STATS) do
            weights[statKey] = o[field] or nil
        end
        originals[weights] = nil
    end
    applied = false
    if changed then InvalidateScores() end
end

-- 主插件在 PLAYER_LOGIN 里 ForceInit，我们要等它把 CurrentClass 定下来再改。
local driver = CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
local pending = false
local function ApplyAfterLogin()
    pending = false
    if applied or Apply() then driver:UnregisterAllEvents() end
end
driver:SetScript("OnEvent", function()
    if not DB then InitDB() end
    if pending then return end
    if C_Timer and C_Timer.After then
        pending = true
        C_Timer.After(0.4, ApplyAfterLogin)
    else
        ApplyAfterLogin()
    end
end)

-- ---------------------------------------------------------------
local function Status()
    local w = WeightsTable()
    if not w then
        Out("还没拿到主插件权重表（可能不是 SharpiesGearJudge 在跑，或尚未登录完成）")
        return
    end
    Out(string.format("开关=%s  护甲×%.2f  敏捷×%.2f  耐力×%.2f  智力×%.2f  火抗 %.1f/点  已应用=%s",
        tostring(DB.enabled), DB.armor, DB.agi, DB.stam, DB.intel, DB.fire, tostring(applied)))
    local lvl = UnitLevel("player") or 0
    local band = (lvl <= 10 and "Leveling_1_10") or (lvl <= 20 and "Leveling_11_20")
        or (lvl <= 40 and "Leveling_21_40") or (lvl <= 51 and "Leveling_41_51") or "Leveling_Ret_52_59"
    local t = w[band]
    if t then
        Out(string.format("当前档 %s → 护甲 %.3f  敏捷 %.3f  耐力 %.3f  智力 %.3f  火抗 %.2f  力量 %.3f",
            band, t[STATS.armor] or 0, t[STATS.agi] or 0, t[STATS.stam] or 0,
            t[STATS.intel] or 0, t[STATS.fire] or 0, t["ITEM_MOD_STRENGTH_SHORT"] or 0))
    else
        Out("找不到当前档 " .. band)
    end
end

SLASH_SGJW1 = "/sgjw"
SlashCmdList["SHARPIE_LEVEL_WEIGHTS"] = function(msg)
    if not DB then InitDB() end
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")

    if msg == "" or msg == "status" then
        Status()
        return
    elseif msg == "on" then
        DB.enabled = true
        if not Apply() then Out("等主插件就绪后再试 /sgjw on") end
    elseif msg == "off" then
        DB.enabled = false
        Revert()
        Out("已还原为主插件原始权重")
    elseif msg == "reset" then
        for k, v in pairs(defaults) do DB[k] = v end
        Apply()
        Out("参数已重置为默认并重新应用")
    else
        local key, val = msg:match("^(%a+)%s+([%d%.]+)$")
        local value = tonumber(val)
        if key and STATS[key] and value and value < math.huge then
            DB[key] = value
            Apply()
            Out(key .. " 设为 " .. val)
            return
        end
        Out("用法：/sgjw | on|off | reset | armor 4 | agi 0.15 | stam 1.25 | intel 0.8 | fire 2")
    end
end
