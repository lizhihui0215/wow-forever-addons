if GetLocale() ~= "zhCN" then return end

local MAP = {
    ["Growth layout"] = "按钮展开方向",
    ["Buttons per row"] = "每行按钮数量",
    ["Scale of the main button"] = "主按钮缩放",
    ["Scale of the collected buttons"] = "收纳图标缩放",
    ["Auto-close button container"] = "自动收起按钮栏",
    ["Automatically closes the button container when it's no longer being hovered."] = "鼠标移开图标容器后自动关闭。",
    ["Hide addon compartment frame"] = "隐藏暴雪原生插件收纳框",
    ["Reset position"] = "重置按钮位置",
    ["Left > Down"] = "向左 → 向下",
    ["Left > Up"] = "向左 → 向上",
    ["Down > Left"] = "向下 → 向左",
    ["Down > Right"] = "向下 → 向右",
    ["Right > Down"] = "向右 → 向下",
    ["Right > Up"] = "向右 → 向上",
    ["Up > Left"] = "向上 → 向左",
    ["Up > Right"] = "向上 → 向右",
}

local function ApplyMBBLocale()
    if not Settings or not Settings.GetCategory then return end
    local cat = Settings.GetCategory("MinimapButtonButton")
    if not cat then return end
    local layout = SettingsPanel and SettingsPanel.GetLayout and SettingsPanel:GetLayout(cat)
    if not layout or not layout.GetInitializers then return end
    for _, init in ipairs(layout:GetInitializers()) do
        if init.data then
            if MAP[init.data.name] then init.data.name = MAP[init.data.name] end
            if MAP[init.data.tooltip] then init.data.tooltip = MAP[init.data.tooltip] end
            if MAP[init.data.buttonText] then init.data.buttonText = MAP[init.data.buttonText] end
            if init.data.setting and init.data.setting.name and MAP[init.data.setting.name] then
                init.data.setting.name = MAP[init.data.setting.name]
            end
            if type(init.data.options) == "function" and not init.data._cnWrapped then
                local origOpt = init.data.options
                init.data.options = function(...)
                    local res = origOpt(...)
                    if type(res) == "table" then
                        for _, opt in ipairs(res) do
                            if type(opt) == "table" and MAP[opt.label] then
                                opt.label = MAP[opt.label]
                            end
                        end
                    end
                    return res
                end
                init.data._cnWrapped = true
            end
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
    C_Timer.After(0.5, ApplyMBBLocale)
    self:UnregisterAllEvents()
end)
