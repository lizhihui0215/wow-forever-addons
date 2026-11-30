local _, addon = ...

local POPUP = "QUESTIE_MOB_FOCUS_RECRUIT_CHANNELS"
local DEFAULT_CHANNELS = "1, 3, 5"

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

local function RecruitmentMessage(questId, questName)
    local link
    local getLink = (C_QuestLog and C_QuestLog.GetQuestLink) or GetQuestLink
    if questId and type(getLink) == "function" then
        local ok, value = pcall(getLink, questId)
        if ok then
            if not (issecretvalue and issecretvalue(value))
                and type(value) == "string" and value:find("|Hquest:", 1, true) then link = value end
        elseif AddonDebugBoardLog then
            AddonDebugBoardLog("QuestieMobFocus", tostring(value))
        end
    end

    local ending = "找人一起做任务，愿意帮忙的请密我组队，谢谢！"
    if link and #link + #ending + 1 <= 255 then return link .. " " .. ending end
    local name = questName:gsub("|", ""):gsub("%c", " ")
    local maximum = 255 - #ending - #"【】 "
    local limit = maximum + 1
    while name:byte(limit) and name:byte(limit) >= 128 and name:byte(limit) <= 191 do limit = limit - 1 end
    return "【" .. name:sub(1, limit - 1) .. "】 " .. ending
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
    local message = RecruitmentMessage(button.questId, button.questName)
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
            OpenChannels(settings, say)
        elseif mouseButton == "LeftButton" and self.questId and self.questName then
            Recruit(self, settings, say)
        end
    end)
    button:SetScript("OnEnter", function(self)
        local channels = ChannelText(settings)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("喊人一起做任务")
        GameTooltip:AddLine(channels ~= "" and ("左键发送到频道 " .. channels) or "左键先设置频道", 1, 1, 1)
        GameTooltip:AddLine("右键修改频道编号", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end
