local _, addon = ...

local POPUP = "QUESTIE_MOB_FOCUS_RECRUIT_CHANNELS"
local DEFAULT_CHANNELS = "1, 3, 5"
local TEMPLATE_POPUP = "QUESTIE_MOB_FOCUS_RECRUIT_TEMPLATE"
local DEFAULT_TEMPLATE = "{任务链接} 找人一起做任务，愿意帮忙的请密我组队，谢谢！"
local VARIABLES = {["任务链接"] = true, ["任务名"] = true, ["区域"] = true, ["进度"] = true}

local function ParseChannels(text)
    local channels, seen = {}, {}
    text = text:gsub("，", ","):gsub("、", ","):gsub("；", ",")
    for token in text:gmatch("[^,%s;]+") do
        local id = tonumber(token:match("^/?(%d+)$") or "")
        if not id or id < 1 or id > 999 then return nil end
        if not seen[id] then
            channels[#channels + 1] = id
            seen[id] = true
        end
    end
    return channels
end

local function ChannelText(settings)
    local channels = settings().recruitChannels
    return type(channels) == "string" and channels or DEFAULT_CHANNELS
end

local function EditBox(dialog)
    return dialog.EditBox or dialog.editBox or _G[dialog:GetName() .. "EditBox"]
end

local function OpenChannels(settings, say)
    if not StaticPopupDialogs[POPUP] then
        StaticPopupDialogs[POPUP] = {
            text = "设置任务喊人频道\n默认 " .. DEFAULT_CHANNELS .. "。保存后按角色记住，留空可停用。",
            button1 = SAVE or "保存",
            button2 = CANCEL or "取消",
            hasEditBox = true,
            editBoxWidth = 200,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            OnShow = function(dialog)
                local box = EditBox(dialog)
                if not box then return end
                box:SetText(ChannelText(settings))
                box:HighlightText()
                box:SetFocus()
            end,
            OnAccept = function(dialog)
                local box = EditBox(dialog)
                if not box then return end
                local channels = ParseChannels(box:GetText())
                if not channels then
                    say("请填写频道编号，例如 1, 3, 5。")
                    return
                end
                local value = table.concat(channels, ", ")
                settings().recruitChannels = value
                say(value ~= "" and ("已保存喊人频道 " .. value .. "。") or "已停用喊人频道。")
            end,
        }
    end
    StaticPopup_Show(POPUP)
end

local function Nonempty(text)
    return type(text) == "string" and text ~= "" and text or nil
end

local function QuestTemplates(saved)
    return type(saved.recruitQuestTemplates) == "table" and saved.recruitQuestTemplates or nil
end

local function TemplateText(saved, questId)
    local quests = QuestTemplates(saved)
    local custom = questId and quests and Nonempty(quests[questId])
    return custom or Nonempty(saved.recruitTemplate) or DEFAULT_TEMPLATE, not not custom
end

local function SaveTemplate(text, saved, questId, say)
    text = text:match("^%s*(.-)%s*$")
    local unsupported
    local plain = text:gsub("{([^{}]*)}", function(variable)
        if not VARIABLES[variable] then unsupported = true end
        return ""
    end)
    if unsupported or plain:find("[{}]") then
        say("只支持 {任务链接}、{任务名}、{区域}、{进度} 这四个变量。")
        return
    end

    local value = Nonempty(text)
    if questId then
        local quests = QuestTemplates(saved)
        if value or quests then
            quests = quests or {}
            quests[questId] = value
            saved.recruitQuestTemplates = quests
        end
        say(value and "已保存这条任务的喊话。" or "这条任务已恢复使用通用喊话。")
    else
        saved.recruitTemplate = value
        say(value and "已保存通用喊话。" or "已恢复内置默认喊话。")
    end
end

local function OpenTemplate(settings, say, questId, questName)
    if not StaticPopupDialogs[TEMPLATE_POPUP] then
        StaticPopupDialogs[TEMPLATE_POPUP] = {
            text = "%s\n变量：{任务链接} {任务名} {区域} {进度}\n%s",
            button1 = SAVE or "保存",
            button2 = CANCEL or "取消",
            hasEditBox = true,
            editBoxWidth = 300,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            OnShow = function(dialog, context)
                local box = EditBox(dialog)
                context = context or dialog.data
                if not box or not context then return end
                local template = TemplateText(settings(), context.questId)
                box:SetText(template)
                box:HighlightText()
                box:SetFocus()
            end,
            OnAccept = function(dialog, context)
                local box = EditBox(dialog)
                context = context or dialog.data
                if box and context then SaveTemplate(box:GetText(), settings(), context.questId, say) end
            end,
        }
    end
    StaticPopup_Show(TEMPLATE_POPUP, questName or "通用喊话",
        questId and "留空保存后使用通用喊话。" or "留空保存后恢复内置默认喊话。",
        {questId = questId})
end

local function ReadQuestLink(questId)
    local getLink = (C_QuestLog and C_QuestLog.GetQuestLink) or GetQuestLink
    if type(getLink) ~= "function" then return end
    local ok, value = pcall(getLink, questId)
    if ok then
        if not (issecretvalue and issecretvalue(value))
            and type(value) == "string" and value:find("|Hquest:", 1, true) then return value end
    elseif AddonDebugBoardLog then
        AddonDebugBoardLog("QuestieMobFocus", tostring(value))
    end
end

local function ChatText(text)
    return (text:gsub("%c", " "):gsub("|", "||"))
end

local function RecruitmentMessage(button, template)
    local name = ChatText(button.questName)
    local zone = button.questZone
    if (issecretvalue and issecretvalue(zone)) or not Nonempty(zone) then zone = "未知区域" end
    local plainLink = "【" .. name .. "】"
    local values = {
        ["任务名"] = name, ["任务链接"] = plainLink, ["区域"] = ChatText(zone),
        ["进度"] = button.questReady and "可交付" or "进行中",
    }
    if template:find("{任务链接}", 1, true) then values["任务链接"] = ReadQuestLink(button.questId) or plainLink end
    local text = ChatText(template):gsub("{([^{}]+)}", values)
    if #text > 255 and values["任务链接"] ~= plainLink then
        values["任务链接"] = plainLink
        text = ChatText(template):gsub("{([^{}]+)}", values)
    end
    if #text > 255 then return nil end
    return text
end

local function OpenRecruitMenu(button, settings, say)
    local questId, questName = button.questId, button.questName
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        if IsShiftKeyDown and IsShiftKeyDown() then
            OpenTemplate(settings, say)
        elseif questId and IsControlKeyDown and IsControlKeyDown() then
            OpenTemplate(settings, say, questId, questName)
        else
            OpenChannels(settings, say)
        end
        return
    end
    MenuUtil.CreateContextMenu(button, function(_, menu)
        menu:CreateTitle("喊人设置")
        menu:CreateButton("设置频道", function() OpenChannels(settings, say) end)
        menu:CreateButton("编辑通用喊话", function() OpenTemplate(settings, say) end)
        if questId then
            menu:CreateButton("编辑这条任务的喊话", function() OpenTemplate(settings, say, questId, questName) end)
        end
    end)
end

local function Recruit(button, settings, say)
    local channels = ParseChannels(ChannelText(settings))
    if not channels or #channels == 0 then OpenChannels(settings, say); return end
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
        say("游戏当前限制发送频道消息，请稍后再试。")
        return
    end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if type(send) ~= "function" or type(GetChannelName) ~= "function" then
        say("当前客户端无法发送频道消息。")
        return
    end
    local template = TemplateText(settings(), button.questId)
    local message = RecruitmentMessage(button, template)
    if not message then
        say("喊话超过游戏的消息长度，请右键缩短模板。")
        return
    end
    local sent, skipped, rejected = {}, {}, {}
    for _, id in ipairs(channels) do
        local channel, name = GetChannelName(id)
        if type(channel) == "number" and channel == id and type(name) == "string" and name ~= "" then
            local ok, result = pcall(send, message, "CHANNEL", nil, channel)
            if ok and result ~= false then
                sent[#sent + 1] = "/" .. id .. " " .. name
            else
                if not ok and AddonDebugBoardLog then AddonDebugBoardLog("QuestieMobFocus", tostring(result)) end
                rejected[#rejected + 1] = "/" .. id
            end
        else
            skipped[#skipped + 1] = "/" .. id
        end
    end
    if #sent > 0 then say("组队邀请已提交到 " .. table.concat(sent, "、") .. "。") end
    if #skipped > 0 then say("未加入频道 " .. table.concat(skipped, "、") .. "，已跳过。") end
    if #rejected > 0 then say("游戏未接受发到 " .. table.concat(rejected, "、") .. " 的消息。") end
end

function addon.CreateRecruitButton(parent, settings, say)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(44, 16)
    button:SetText("喊人")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", function(self, mouseButton)
        if mouseButton == "RightButton" then
            OpenRecruitMenu(self, settings, say)
        elseif mouseButton == "LeftButton" and self.questId and self.questName then
            Recruit(self, settings, say)
        end
    end)
    button:SetScript("OnEnter", function(self)
        local channels = ChannelText(settings)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("喊人一起做任务")
        GameTooltip:AddLine(channels ~= "" and ("左键发送到频道 " .. channels) or "左键先设置频道", 1, 1, 1)
        local _, custom = TemplateText(settings(), self.questId)
        GameTooltip:AddLine(custom and "当前使用本任务的喊话" or "当前使用通用喊话", 1, 1, 1)
        if MenuUtil and MenuUtil.CreateContextMenu then
            GameTooltip:AddLine("右键修改频道或喊话模板", 1, 1, 1)
        else
            GameTooltip:AddLine("右键设频道，Shift+右键编辑通用喊话，Ctrl+右键编辑本任务", 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end
