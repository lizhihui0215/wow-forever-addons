local _, playerClass = UnitClass("player")
if playerClass ~= "DRUID" then return end

local BEAR_FORM = 5487
local DIRE_BEAR_FORM = 9634
local BUTTON_NAME = "NativeBearMacroButton"
local ACCOUNT_MACRO_LIMIT = Constants and Constants.MacroConsts
    and Constants.MacroConsts.MAX_ACCOUNT_MACROS or MAX_ACCOUNT_MACROS or 120

local button
local pending
local refreshQueued
local activeMacroName
local activeFormIndex
local Refresh

local function Say(message)
    print("|cff82d9aa原生熊爪宏|r " .. message)
end

local function FindBearButton()
    local bar = StanceBar
    if not bar or not bar.actionButtons then return end

    for index = 1, GetNumShapeshiftForms() do
        local _, nameOrActive, _, spellOrCastable, alternateSpellID = GetShapeshiftFormInfo(index)
        local spellID = alternateSpellID or spellOrCastable
        if spellID == BEAR_FORM or spellID == DIRE_BEAR_FORM then
            local name = type(nameOrActive) == "string" and nameOrActive or C_Spell.GetSpellName(spellID)
            return bar.actionButtons[index], index, spellID, name
        end
    end
end

local function FindMacroBody(name, characterOnly)
    local accountCount, characterCount = GetNumMacros()
    local first, last = 1, accountCount
    if characterOnly then
        first, last = ACCOUNT_MACRO_LIMIT + 1, ACCOUNT_MACRO_LIMIT + characterCount
    end

    local body
    for index = first, last do
        local macroName, _, macroBody = GetMacroInfo(index)
        if macroName == name then
            if body ~= nil then return nil, "同一宏分类里有重名，请给选中的宏改个名字。" end
            body = macroBody or ""
        end
    end
    if not body or body == "" then return nil, "找不到这个宏，或者宏内容为空。" end
    return body
end

local function AssignCursorMacro()
    local kind, index = GetCursorInfo()
    if kind ~= "macro" or type(index) ~= "number" then return end

    local name = GetMacroInfo(index)
    if not name then return end
    local characterOnly = index > ACCOUNT_MACRO_LIMIT
    local body, reason = FindMacroBody(name, characterOnly)
    if not body then
        Say(reason)
        return
    end

    NativeBearMacroDB.macroName = name
    NativeBearMacroDB.characterOnly = characterOnly
    ClearCursor()
    Say("已绑定「" .. name .. "」。")
end

local function QueueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, function()
        refreshQueued = nil
        Refresh()
    end)
end

local function ShowTooltip(self)
    if not activeFormIndex then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetShapeshift(activeFormIndex)
    GameTooltip:AddLine("左键和熊形态快捷键 · " .. activeMacroName, 0.47, 0.89, 0.68)
    GameTooltip:AddLine("右键 · 直接切换形态", 0.86, 0.86, 0.86)
    GameTooltip:AddLine("脱战后可将 /macro 里的宏拖到这里。", 0.86, 0.86, 0.86, true)
    GameTooltip:Show()
end

local function CreateOverlay(parent)
    local overlay = CreateFrame("Button", BUTTON_NAME, parent,
        "SecureActionButtonTemplate,SecureHandlerShowHideTemplate")
    overlay:Hide()
    overlay:SetAllPoints(parent)
    overlay:SetFrameLevel(parent:GetFrameLevel() + 1)
    overlay:RegisterForClicks("AnyUp")
    overlay:SetAttribute("useOnKeyDown", false)
    overlay:SetAttribute("_onshow", [[
        local key1 = self:GetAttribute("form-key1")
        local key2 = self:GetAttribute("form-key2")
        if key1 then self:SetBindingClick(false, key1, self:GetName(), "LeftButton") end
        if key2 then self:SetBindingClick(false, key2, self:GetName(), "LeftButton") end
    ]])
    overlay:SetAttribute("_onhide", [[ self:ClearBindings() ]])
    overlay:SetScript("OnEnter", ShowTooltip)
    overlay:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    overlay:SetScript("OnReceiveDrag", function()
        if InCombatLockdown() then return end
        AssignCursorMacro()
        Refresh()
    end)
    overlay:SetScript("PreClick", function(self, mouseButton)
        if InCombatLockdown() or mouseButton ~= "LeftButton" or not GetCursorInfo() then return end
        self.receiving = true
        self:SetAttribute("*type1", nil)
        AssignCursorMacro()
    end)
    overlay:SetScript("PostClick", function(self)
        if not self.receiving then return end
        self.receiving = nil
        Refresh()
    end)
    return overlay
end

local function IsEditing()
    return (EditModeManagerFrame and EditModeManagerFrame:IsShown())
        or (KeybindFrames_InQuickKeybindMode and KeybindFrames_InQuickKeybindMode())
end

local unavailable
Refresh = function()
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = nil

    local native, index, spellID, spellName = FindBearButton()
    local oldBarLoaded = C_AddOns.IsAddOnLoaded("EditableStanceBar")
    unavailable = oldBarLoaded and "请停用 EditableStanceBar，再重载界面。"
        or ((not native or not spellName) and "等学会熊形态并显示原生姿态栏后即可使用。")
        or nil

    if unavailable or NativeBearMacroDB.disabled or IsEditing() then
        if button then button:Hide() end
        return
    end

    local name = NativeBearMacroDB.macroName
    local body = name and FindMacroBody(name, NativeBearMacroDB.characterOnly)
    if not body then
        name = "进入" .. spellName .. "，连按保持形态"
        body = string.format("/cast [noform:%d] %s", index, spellName)
    end
    activeMacroName, activeFormIndex = name, index

    button = button or CreateOverlay(native)
    if button:GetParent() ~= native then
        button:Hide()
        button:SetParent(native)
        button:ClearAllPoints()
        button:SetAllPoints(native)
        button:SetFrameLevel(native:GetFrameLevel() + 1)
    end
    button:SetAttribute("*type1", "macro")
    -- Use a saved copy of the selected native macro. Editing and sorting macros
    -- can change their indices. A previously configured click stays safe until refresh.
    button:SetAttribute("*macrotext1", body)
    button:SetAttribute("*type2", "spell")
    button:SetAttribute("*spell2", spellID)

    local key1, key2 = GetBindingKey("SHAPESHIFTBUTTON" .. index)
    if button:GetAttribute("form-key1") ~= key1 or button:GetAttribute("form-key2") ~= key2 then
        ClearOverrideBindings(button)
        button:SetAttribute("form-key1", key1)
        button:SetAttribute("form-key2", key2)
        if button:IsVisible() then
            if key1 then SetOverrideBindingClick(button, false, key1, BUTTON_NAME, "LeftButton") end
            if key2 then SetOverrideBindingClick(button, false, key2, BUTTON_NAME, "LeftButton") end
        end
    end
    button:Show()
end

SLASH_NATIVEBEARMACRO1 = "/bearmacro"
SlashCmdList.NATIVEBEARMACRO = function(message)
    local command = message:match("^%s*(.-)%s*$")
    if not NativeBearMacroDB then return end

    if command == "恢复" or command == "reset" then
        NativeBearMacroDB.disabled = nil
        NativeBearMacroDB.macroName = nil
        NativeBearMacroDB.characterOnly = nil
        Say("已选择默认进熊宏。")
    elseif command == "原生" or command == "off" then
        NativeBearMacroDB.disabled = true
        Say("已选择原生熊爪。")
    elseif command == "开启" or command == "on" then
        NativeBearMacroDB.disabled = nil
        Say("已开启。")
    end

    Refresh()
    if pending then
        Say("脱战后生效。")
    elseif unavailable then
        Say(unavailable)
    elseif command == "" then
        if NativeBearMacroDB.disabled then
            Say("当前使用原生熊爪。")
        elseif IsEditing() then
            Say("退出编辑模式或快速按键绑定后启用。")
        else
            Say("当前左键为「" .. activeMacroName .. "」。右键直接切换形态。")
            if NativeBearMacroDB.macroName and NativeBearMacroDB.macroName ~= activeMacroName then
                Say("之前选的宏已改名、被删除或无法使用。可以从 /macro 重新拖入。")
            end
        end
        Say("/bearmacro 原生 暂停，/bearmacro 开启 恢复使用，/bearmacro 恢复 重置默认宏。")
    end
end

local framesWatched = {}
local function WatchEditor(frame)
    if not frame or framesWatched[frame] then return end
    framesWatched[frame] = true
    frame:HookScript("OnShow", QueueRefresh)
    frame:HookScript("OnHide", QueueRefresh)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("UPDATE_MACROS")
events:RegisterEvent("UPDATE_BINDINGS")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        if type(NativeBearMacroDB) ~= "table" then NativeBearMacroDB = {} end
    elseif not NativeBearMacroDB or (event == "PLAYER_REGEN_ENABLED" and not pending) then
        return
    end
    if event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then
        WatchEditor(EditModeManagerFrame)
        WatchEditor(QuickKeybindFrame)
        if event == "ADDON_LOADED" then return end
    end
    QueueRefresh()
end)
