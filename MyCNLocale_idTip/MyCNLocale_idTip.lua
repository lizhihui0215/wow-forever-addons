-- 把 idTip 的「SpellID」标签换成中文「法术ID」
-- 做法：关掉 idTip 自己的 spell 显示开关（只写 idTipConfig，不改文件），
--       由本模块在 tooltip 上补一行中文「法术ID」。

local ADDON = ...

local SP_LABEL = "法术ID"

local function report(msg)
    if _G.AddonDebugBoardLog then
        pcall(_G.AddonDebugBoardLog, "MyCNLocale_idTip", tostring(msg))
    end
end

-- 让 idTip 别再输出英文 SpellID
local function takeOverIdTipSpell()
    if type(idTipConfig) ~= "table" then return false end
    idTipConfig.spellEnabled = false
    return true
end

-- 去重：最近若干行已经有「法术ID」就不再重复加
local function hasSpellLine(tt)
    local name = tt.GetName and tt:GetName()
    if not name then return false end
    local n = (tt.NumLines and tt:NumLines()) or 0
    for i = n, math.max(1, n - 10), -1 do
        local fs = _G[name .. "TextLeft" .. i]
        if fs and fs.GetText and fs:GetText() == SP_LABEL then return true end
    end
    return false
end

local function addSpellID(tt, id)
    if not tt or not id then return end
    if not tt.AddDoubleLine then return end
    if hasSpellLine(tt) then return end
    tt:AddDoubleLine(SP_LABEL, tostring(id), 1, 1, 1, 1, 1, 1)
    if tt.IsShown and tt:IsShown() and tt.Show then pcall(tt.Show, tt) end
end

local hooked = false
local function installHook()
    if hooked then return end
    local viaProcessor = false
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
       and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Spell then
        local ok = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Spell,
            function(tt, data)
                if data and data.id then
                    local ok2, err = pcall(addSpellID, tt, data.id)
                    if not ok2 then report("addSpellID: " .. tostring(err)) end
                end
            end)
        viaProcessor = ok
    end
    -- 老客户端兜底：GameTooltip 的 OnTooltipSetSpell
    if not viaProcessor and GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetSpell", function(self)
            local ok, spellName, spellID = pcall(self.GetSpell, self)
            if ok and spellID then
                local ok2, err = pcall(addSpellID, self, spellID)
                if not ok2 then report("addSpellID(fallback): " .. tostring(err)) end
            end
        end)
    end
    hooked = true
    if not viaProcessor then report("未找到 TooltipDataProcessor，走 OnTooltipSetSpell 兜底") end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == "idTip" then
            local ok, err = pcall(takeOverIdTipSpell)
            if not ok then report("takeOver: " .. tostring(err)) end
        end
        return
    end
    -- PLAYER_LOGIN：SavedVariables 都已就绪，再确保一次并装钩子
    local ok, err = pcall(takeOverIdTipSpell)
    if not ok then report("takeOver(login): " .. tostring(err)) end
    local ok2, err2 = pcall(installHook)
    if not ok2 then report("installHook: " .. tostring(err2)) end
end)
