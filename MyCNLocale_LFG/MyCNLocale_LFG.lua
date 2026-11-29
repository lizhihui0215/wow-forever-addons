if GetLocale() ~= "zhCN" then return end

local Hub = _G.MyCNLocale

local EXACT = {
    -- Top bar & filters
    ["All playstyles"] = "全部玩法风格",
    ["No playstyles"] = "无玩法风格",
    ["Delist"] = "取消招募",
    ["Delisted"] = "已取消招募",
    ["Class Filter"] = "职业筛选",
    ["Clear filters"] = "清除筛选",
    ["Clear All"] = "全部清除",
    ["Level range"] = "等级范围",
    ["Minimum level"] = "最低等级",
    ["Maximum level"] = "最高等级",
    ["Leave blank for no limit."] = "留空表示不限等级。",
    ["Minimum level must be at or below the maximum."] = "最低等级必须小于或等于最高等级。",
    -- Headers & roles
    ["Level"] = "等级",
    ["Role"] = "职责",
    ["Has"] = "已有",
    ["Needs"] = "需求",
    ["Filter Role"] = "筛选职责",
    ["All roles"] = "全部职责",
    ["Tank"] = "坦克",
    ["Healer"] = "治疗",
    ["DPS"] = "输出",
    ["Choose your role"] = "选择你的职责",
    ["Player roles"] = "玩家职责",
    ["Waiting for roles"] = "等待选择职责",
    ["No open roles"] = "无空缺职责",
    ["Activity"] = "活动",
    ["Activities"] = "活动列表",
    ["Category"] = "分类",
    ["Class"] = "职业",
    ["Location"] = "位置",
    ["Player location"] = "玩家位置",
    ["Location unavailable"] = "位置不可用",
    ["Check Locations"] = "查询位置",
    ["Player"] = "玩家",
    ["Solo Players"] = "单人玩家",
    ["Group"] = "队伍",
    ["Groups"] = "队伍列表",
    ["Group leader"] = "队长",
    ["Group information"] = "队伍信息",
    ["Player information"] = "玩家信息",
    ["Group details unavailable"] = "队伍详情不可用",
    ["Player details are unavailable."] = "玩家详情不可用。",
    ["No matching current listing is available. You can still respond below."] = "未找到匹配的当前招募信息，你仍可在下方回应此邀请。",
    ["No matching current listing is available. You can still choose your role and respond below."] = "未找到匹配的当前招募信息，你仍可在下方选择职责并回应此邀请。",
    ["Roster unavailable"] = "成员名单不可用",
    ["Dungeon Finder group"] = "地下城查找器队伍",
    ["Group Finder"] = "寻求组队",
    ["Looking for Group"] = "寻求组队",
    -- Listings & empty states
    ["No listings"] = "暂无招募",
    ["No listings found. Try another activity or refresh."] = "未找到招募，请切换活动或点击刷新。",
    ["No listings match your filters."] = "没有符合当前筛选条件的招募。",
    ["No loaded listings match these dungeons."] = "已加载的招募中无匹配这些副本的条目。",
    ["Matching details are unavailable during chat restrictions."] = "聊天受限时无法显示匹配详情。",
    ["Couldn't load listings. Click Refresh to try again."] = "无法加载招募列表，请点击刷新重试。",
    ["Unnamed listing"] = "未命名招募",
    ["Create listing"] = "创建招募",
    ["Refresh listings"] = "刷新列表",
    ["Searching…"] = "搜索中…",
    ["Waiting to refresh..."] = "等待刷新...",
    -- Bottom bar & actions
    ["Options"] = "设置选项",
    ["Addon options"] = "插件设置",
    ["Group Finder settings"] = "寻求组队设置",
    ["Whispers"] = "密语箱",
    ["Whisper"] = "密语",
    ["Invite"] = "邀请",
    ["Invite player"] = "邀请玩家",
    ["Accept"] = "接受",
    ["Decline"] = "拒绝",
    ["Close"] = "关闭",
    ["Close Group Finder"] = "关闭寻求组队",
    ["Move Group Finder"] = "移动寻求组队窗口",
    ["Enable"] = "启用",
    ["Disable"] = "禁用",
    ["Reset defaults"] = "恢复默认",
    ["Select all"] = "全选",
    ["Request to join"] = "申请加入",
    ["Reply"] = "回复",
    ["Reply…"] = "回复…",
    ["Reply unavailable"] = "无法回复",
    ["Sending…"] = "发送中…",
    ["Delete whisper"] = "删除密语",
    ["Remove whisper"] = "移除密语",
    ["Remove this conversation and its saved messages."] = "删除此对话及其保存的聊天记录。",
    ["Conversation"] = "对话",
    ["Message history"] = "历史消息",
    ["No messages yet."] = "暂无消息。",
    ["Note"] = "备注",
    ["Public note"] = "公开备注",
    ["Who"] = "查询",
    ["Unknown"] = "未知",
    ["Unknown player"] = "未知玩家",
    ["Unavailable"] = "不可用",
    ["Unavailable when in a group."] = "在队伍中时不可用。",
    -- Playstyles
    ["Playstyle"] = "玩法风格",
    ["New Player Friendly"] = "新手友好",
    ["Learning"] = "开荒学习",
    ["Relaxed"] = "休闲轻松",
    ["Serious"] = "效率认真",
    ["Expert"] = "老手速推",
    ["Auto match"] = "自动匹配",
    ["Automatic"] = "自动",
    -- Languages
    ["Search languages"] = "搜索语言",
    ["Default languages"] = "默认语言",
    ["No languages selected."] = "未选择任何语言。",
    ["Choose at least one search language."] = "请至少选择一种搜索语言。",
    ["Click Refresh to apply your selected languages."] = "点击刷新以应用所选语言。",
    ["Selected by the game's default language settings."] = "按游戏默认语言设置自动勾选。",
    ["Chinese (Simplified)"] = "简体中文",
    ["Chinese (Traditional)"] = "繁体中文",
    ["English"] = "英语",
    ["Korean"] = "韩语",
    ["Russian"] = "俄语",
    ["German"] = "德语",
    ["French"] = "法语",
    ["Italian"] = "意大利语",
    ["Spanish (Spain)"] = "西班牙语（欧洲）",
    ["Spanish (Latin America)"] = "西班牙语（拉美）",
    ["Portuguese (Brazil)"] = "葡萄牙语（巴西）",
    -- Distance & location hints
    ["At dungeon"] = "在副本门口",
    ["In dungeon or at entrance"] = "在副本内或门口",
    ["Same zone"] = "同区域",
    ["Same zone as dungeon"] = "与副本同区域",
    ["In same zone as dungeon"] = "与副本位于同一区域",
    ["1-3 zones away"] = "相隔 1-3 个区域",
    ["4+ zones away"] = "相隔 4 个以上区域",
    ["Different continent"] = "不同大陆",
    ["Other continent"] = "其他大陆",
    ["Distance unknown"] = "距离未知",
    ["Zone distance unknown"] = "区域距离未知",
    ["Zone not confirmed"] = "区域未确认",
    -- Options & custom messages
    ["Features"] = "功能开关",
    ["Appearance"] = "外观设置",
    ["Alpha"] = "透明度",
    ["Resize"] = "缩放大小",
    ["Colorblind mode"] = "色盲模式",
    ["Controller"] = "手柄设置",
    ["Controller settings"] = "手柄按键设置",
    ["Press a button..."] = "请按下按键...",
    ["Chat and group details panel"] = "聊天与队伍详情面板",
    ["Whispers list below Group Finder"] = "在寻求组队下方显示密语列表",
    ["Themed group invitations"] = "使用美化主题组队邀请弹窗",
    ["Group invitation"] = "组队邀请",
    ["Invite Message"] = "邀请密语模板",
    ["Request to Join Message"] = "申请加入密语模板",
    ["Recruitment whisper with Invite"] = "邀请时自动发送招募密语",
    ["Use custom invite message"] = "使用自定义邀请密语",
    ["Whisper Example"] = "密语示例",
    ["Check message"] = "检查消息",
    ["Sent when you click Request to Join."] = "点击“申请加入”时自动发送。",
    ["Sent with Invite while you have an active listing."] = "你在招募期间点击“邀请”时自动发送。",
    ["Send your custom invite whisper to this group."] = "向该队伍发送你的自定义申请密语。",
    ["Send your recruitment whisper with Invite only while your own activity listing is active."] = "仅在你发布招募期间，点击邀请时附带发送招募密语。",
    ["Click to fill in your default invite request text. You can edit it before pressing Enter to send."] = "点击填入默认申请密语，按回车发送前可自行修改。",
    ["Not applied. Check the message above."] = "未生效，请检查上方提示。",
    ["Not applied. Edit this message to apply it."] = "未生效，请编辑此消息后应用。",
    ["The invite message is empty."] = "邀请消息为空。",
    ["The message template is too long."] = "消息模板过长。",
    ["Fields in [brackets] are filled in with the appropriate information when the whisper is sent."] = "发送密语时，[方括号] 中的占位字段会自动替换为对应信息。",
    ["Reset All Settings"] = "重置全部设置",
    ["Reset the window size to its default?"] = "确定将窗口尺寸恢复为默认大小吗？",
    ["Restores options, filters, messages, controller preferences and window size, then reloads the UI. Whisper history is kept."] = "恢复所有设置、筛选、密语模板、手柄偏好与窗口尺寸并重载界面（保留密语历史）。",
    ["Show class icons with role badges, so class and role are visible without relying on color."] = "在职责徽章旁显示职业图标，无需依赖颜色即可区分职业与职责。",
    ["Show the Whispers button and your LFG conversations list. Turning this off keeps your saved conversations."] = "显示密语箱按钮及寻求组队对话列表（关闭不会删除已保存的对话记录）。",
    ["Use the addon's appearance and group details for LFG invitations. Turn off to use Blizzard's normal invitation windows."] = "使用插件美化样式并展示队伍详情；关闭则恢复暴雪默认邀请弹窗。",
    ["Customize controller navigation for Group Finder."] = "自定义寻求组队的手柄导航按键。",
    ["Enable controller navigation"] = "启用手柄导航",
    ["Back: category choices."] = "返回：分类选择。",
    ["Read class, roles and activity details; hover for location and distance. Right-click to whisper."] = "查看职业、职责与活动详情；悬停可看位置与距离，右键发起密语。",
    ["This listing is unavailable for an invite whisper."] = "该招募当前无法发送邀请密语。",
    -- Tutorial
    ["Tutorial — some actions disabled"] = "新手引导 — 部分操作暂已禁用",
    ["Back"] = "上一步",
    ["Next"] = "下一步",
    ["Finish"] = "完成",
    ["Skip tutorial"] = "跳过引导",
    ["Good luck out there!"] = "祝你冒险顺利！",
    ["Choose your role."] = "选择你的职责。",
    ["Choose a category."] = "请先选择一个分类。",
    ["Refresh for listings, or Next."] = "请先刷新招募列表，或点击「下一步」。",
    ["Select a listing, or Next."] = "请先选中一条招募，或点击「下一步」。",
    ["No LFG chats yet."] = "暂无寻求组队对话。",
    ["No LFG whispers yet."] = "暂无组队密语。",
    ["Not available here."] = "此处不可用。",
    ["Open the highlighted tab or panel to continue."] = "请打开高亮显示的标签页或面板以继续。",
    ["Toggle features and accessibility options."] = "切换功能开关与辅助选项。",
    ['Filter activities and playstyles to show listings. To refresh listings, press "Search again".'] = '筛选活动与玩法风格以查看招募。点击“重新搜索”可刷新列表。',
    ["See the leader, activity, member names, classes, roles and playstyle. Check group member location here.\n\nThe Check Locations button has a 5-second cooldown. We need to save our mana."] = "查看队长、活动、成员名字、职业、职责和玩法风格，并可在此查询队友位置。\n\n“查询位置”按钮有 5 秒冷却时间。",
    ["May finding your next group be easier!\n\nQuestions, bug reports or feature requests? Join me on Discord:"] = "祝你下次组队更轻松！\n\n如有问题、Bug 反馈或功能建议，欢迎加入 Discord：",
    ["Click column headers to sort listings."] = "点击列标题即可对招募列表排序。",
    ["Click the link, then press Ctrl+C to copy."] = "点击链接后按 Ctrl+C（Mac 为 Cmd+C）复制。",
    ["Edit custom whispers for requests to join groups and invitations to individual players."] = "自定义申请入队和邀请玩家时发送的密语模板。",
    ["Filter by player roles (Tank, Healer, DPS)."] = "按玩家职责筛选（坦克、治疗、输出）。",
    ["Filter groups and players by role or level range."] = "按职责或等级范围筛选队伍与玩家。",
    ["Filter groups by the roles they have, the roles they need, or both."] = "按队伍已有职责、需求职责或两者同时筛选。",
    ["Open the whisper list to view chats from groups and players."] = "打开密语箱查看与队伍和玩家的对话记录。",
    ["Read players, roles and activity details; hover for location and distance. Right-click to whisper or send your custom whisper."] = "查看成员、职责与活动详情；悬停查看位置与距离，右键密语或发送自定义申请密语。",
    ["Request to join the group with your custom whisper."] = "使用自定义密语申请加入该队伍。",
    ["Select a playstyle and activities, add an optional note, then list yourself or your group."] = "选择玩法风格与活动，填写可选备注后即可发布个人或队伍招募。",
    ["Take a closer look at a listing by clicking it."] = "点击任意招募条目可查看详细队伍信息。",
    -- Tooltips & sorting
    ["Show groups and players matching any selected playstyle."] = "显示符合所选玩法风格的队伍与玩家。",
    ["Show groups with an open spot for every selected role. This filters groups only."] = "仅显示缺少所选全部职责的队伍（仅筛选队伍）。",
    ["Show groups with every selected role. This filters groups only."] = "仅显示已包含所选全部职责的队伍（仅筛选队伍）。",
    ["Filters the player list only."] = "仅筛选玩家列表。",
    ["Show players of any role."] = "显示任意职责的玩家。",
    ["No confirmed open roles. Hover Auto match for details."] = "暂无已确认的空缺职责。将鼠标移到“自动匹配”上可查看详情。",
    ["Changing a role selection turns Auto match off."] = "更改职责筛选会关闭自动匹配。",
    ["Auto match uses the highlighted role choices for your party. Flexible roles occupy one seat. Changing a role filter turns Auto match off."] = "自动匹配使用队伍中高亮的职责选项。可担任多个职责的玩家只占一个位置。更改职责筛选会关闭自动匹配。",
    ["Sort by the activity shown in each listing."] = "按招募显示的活动排序。",
    ["Sort by the solo player's level or the group leader's level."] = "按单人玩家等级或队长等级排序。",
    ["Sort players by role, then group players of the same role by class."] = "先按职责排序，再按职业分组。",
}

local ROLE_SELECTION = "^Show players offering any of: ([%a, ]+)%.$"
local function TranslateRoleSelection(roles)
    return "显示可担任以下职责的玩家：" .. roles:gsub("%a+", EXACT):gsub(", ", "、") .. "。"
end

local PREFIX = {
    { "^(%d+) listings?$", "%1 条招募" },
    { "^Languages %((%d+)%)$", "语言 (%1)" },
    { "^Whispers %((%d+)%)$", "密语 (%1)" },
    { "^Playstyles %((%d+)%)$", "玩法 (%1)" },
    { "^Roles %((%d+)%)$", "职责 (%1)" },
    { "^Group Finder listing %((%d+)%)$", "寻求组队招募 (%1)" },
    { "^(%d+)/255 characters$", "%1/255 字符" },
    { "^(%d+) sec ago$", "%1 秒前" },
    { "^(%d+) min ago$", "%1 分钟前" },
    { "^(%d+) hr ago$", "%1 小时前" },
    { "^To (.-): $", "发给 %1：" },
    { ROLE_SELECTION, TranslateRoleSelection },
    { "^Filters the player list only%.(\n\n.+)$", function(details)
        return EXACT["Filters the player list only."] .. details:gsub("[^\n]+", function(line)
            local roles = line:match(ROLE_SELECTION)
            return EXACT[line] or (roles and TranslateRoleSelection(roles))
        end)
    end },
    { "^(.-)%. The game's default choices remain checked%. Click Refresh to apply any additional selections%.$", function(languages)
        local selected = languages == "No languages selected" and EXACT["No languages selected."]
            or languages:gsub("[^,]+", function(language)
                language = language:match("^%s*(.-)%s*$")
                return EXACT[language] or language
            end):gsub(",", "、") .. "。"
        return selected .. "游戏默认语言会保持勾选。点击刷新以应用新增的语言。"
    end },
    { "^Displaying ", "正在显示 " },
    { "^Hiding ", "已隐藏 " },
    { "^No filter for ", "未筛选 " },
    { "^(|c%x%x%x%x%x%x%x%x)Playstyle:(|r)%s*Unavailable$", "%1玩法风格：%2 不可用" },
    { "^(|c%x%x%x%x%x%x%x%x)Playstyle:(|r)%s*(.+)$", "%1玩法风格：%2 %3" },
    { "^(|c%x%x%x%x%x%x%x%x.-:|r)%s*Unavailable$", "%1 不可用" },
    { " %(you%)$", " (你)" },
}

local FRAME_NAMES = {
    "LFGParentFrame", "LFGBrowseFrame", "LFGListingFrame", "LFGEnhancedOptionsFrame",
    "LFGEnhancedBrowseTooltip", "LFGHowItShouldBeNativeConfirm", "LFGInvitePopup",
    "LFGHowItShouldBeTutorialBubble",
}

local function IsLFGOwner(owner)
    for _ = 1, 30 do
        if not owner or (owner.IsForbidden and owner:IsForbidden()) then return false end
        for _, name in ipairs(FRAME_NAMES) do
            if owner == _G[name] then return true end
        end
        owner = owner.GetParent and owner:GetParent()
    end
    return false
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown()
end

local function TranslateMenuEntry(frame)
    if not InCombat() then Hub.TranslateFrame(frame, EXACT, PREFIX) end
end

local function LocalizeMenu(description)
    if not description or not description.EnumerateElementDescriptions then return end
    for _, entry in description:EnumerateElementDescriptions() do
        if entry.AddInitializer then entry:AddInitializer(TranslateMenuEntry) end
    end
end

local function LocalizeDropdown(dropdown)
    if not dropdown then return end
    Hub.TranslateFrame(dropdown.Text, EXACT, PREFIX, 0, true)
    if dropdown.GetMenuDescription and dropdown.RegisterMenu then
        LocalizeMenu(dropdown:GetMenuDescription())
        hooksecurefunc(dropdown, "RegisterMenu", function(_, description)
            if not InCombat() then LocalizeMenu(description) end
        end)
    end
end

local watchedTooltip, watchedPanel
local function TranslateTooltipLine(tooltip, line)
    if not InCombat() then
        Hub.TranslateFrame(_G[tooltip:GetName() .. "TextLeft" .. line], EXACT, PREFIX)
    end
end

local function WatchBrowse(lfg)
    local tooltip = _G.LFGEnhancedBrowseTooltip
    if tooltip and tooltip ~= watchedTooltip then
        watchedTooltip = tooltip
        -- Before the addon's final Show(), so the tooltip sizes itself around the translated lines.
        hooksecurefunc(tooltip, "SetText", function(self) TranslateTooltipLine(self, 1) end)
        hooksecurefunc(tooltip, "AddLine", function(self) TranslateTooltipLine(self, self:NumLines()) end)
    end
    if not tooltip or watchedPanel or not lfg or not lfg.GetTutorialContext then return end
    local context = lfg.GetTutorialContext()
    if not context or not context.panel then return end
    watchedPanel = context.panel
    local targets = context.targets or {}
    LocalizeDropdown(targets.playerRole and targets.playerRole.frame)
    LocalizeDropdown(targets.playstyle)
    LocalizeDropdown(watchedPanel.languageDropdown)
    Hub.TranslateFrame(watchedPanel.resultCount, EXACT, PREFIX, 0, true)
    Hub.TranslateFrame(watchedPanel.whispersButton and watchedPanel.whispersButton.label, EXACT, PREFIX, 0, true)
end

local function TranslateOpenMenus()
    if _G.DropDownList1 and _G.DropDownList1:IsShown() and IsLFGOwner(_G.UIDROPDOWNMENU_OPEN_MENU) then
        Hub.TranslateFrame(_G.DropDownList1, EXACT, PREFIX)
    end
    if _G.Menu and _G.Menu.GetManager then
        local mgr = _G.Menu.GetManager()
        if mgr and mgr.GetOpenMenu then
            local openMenu = mgr:GetOpenMenu()
            if openMenu and openMenu.GetOwnerRegion and IsLFGOwner(openMenu:GetOwnerRegion()) then
                Hub.TranslateFrame(openMenu, EXACT, PREFIX)
            end
        end
    end
end

local POPUP_NAMES = { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" }

local driver = CreateFrame("Frame")
local visibleTicker, discoveryTicker
local pending = false
local watchedFrames = setmetatable({}, { __mode = "k" })
local ScheduleTranslation

local function TranslateFrames(names, invitesOnly)
    local visible = false
    for _, name in ipairs(names) do
        local frame = _G[name]
        if frame and (not frame.IsForbidden or not frame:IsForbidden()) then
            if not invitesOnly and not watchedFrames[frame] and frame.HookScript then
                frame:HookScript("OnShow", function(self)
                    if InCombat() then return end
                    WatchBrowse(_G.LFGEnhanced)
                    Hub.TranslateFrame(self, EXACT, PREFIX)
                    ScheduleTranslation()
                end)
                frame:HookScript("OnHide", ScheduleTranslation)
                watchedFrames[frame] = true
            end
            local shown = (not invitesOnly and frame:IsVisible())
                or (invitesOnly and frame.which == "PARTY_INVITE" and frame:IsShown())
            if shown then
                Hub.TranslateFrame(frame, EXACT, PREFIX)
                visible = true
            end
        end
    end
    return visible
end

local function StopVisibleTicker()
    if visibleTicker then
        visibleTicker:Cancel()
        visibleTicker = nil
    end
end

local function RefreshVisible()
    if InCombat() then
        StopVisibleTicker()
        return
    end
    WatchBrowse(_G.LFGEnhanced)
    local finderShown = TranslateFrames(FRAME_NAMES)
    local inviteShown = TranslateFrames(POPUP_NAMES, true)
    if not finderShown and not inviteShown then
        StopVisibleTicker()
        return
    end
    TranslateOpenMenus()
    if _G.GameTooltip and _G.GameTooltip:IsShown() and _G.GameTooltip.GetOwner
        and IsLFGOwner(_G.GameTooltip:GetOwner()) then
        Hub.TranslateFrame(_G.GameTooltip, EXACT, PREFIX)
    end
    if not visibleTicker then visibleTicker = C_Timer.NewTicker(0.60, RefreshVisible) end
end

local function DiscoverFrames()
    if not visibleTicker then RefreshVisible() end
end

local function RunDeferredTranslation()
    pending = false
    RefreshVisible()
end

ScheduleTranslation = function()
    if InCombat() then return end
    if pending then return end
    pending = true
    C_Timer.After(0, RefreshVisible)
    C_Timer.After(0.1, RunDeferredTranslation)
end

local tutorialHooked = false
local function HookTutorial()
    if tutorialHooked then return end
    local lfg = _G.LFGEnhanced
    if lfg and lfg.Tutorial and type(lfg.Tutorial.NotifyUIChanged) == "function" then
        tutorialHooked = true
        -- 仅对极小的引导气泡开启同帧 SetText 钩子，零闪烁且零性能开销
        hooksecurefunc(lfg.Tutorial, "NotifyUIChanged", function()
            local b = _G.LFGHowItShouldBeTutorialBubble
            if b and b:IsShown() then
                Hub.TranslateFrame(b, EXACT, PREFIX, 0, true)
            end
        end)
    end
end

local watchedOptions
local function WatchOptions(options)
    if type(options) ~= "table" or watchedOptions == options then return end
    watchedOptions = options
    for _, method in ipairs({ "Show", "Toggle" }) do
        if type(options[method]) == "function" then
            hooksecurefunc(options, method, ScheduleTranslation)
        end
    end
end

pcall(driver.RegisterEvent, driver, "PLAYER_LOGIN")
pcall(driver.RegisterEvent, driver, "ADDON_LOADED")
pcall(driver.RegisterEvent, driver, "PLAYER_REGEN_DISABLED")
pcall(driver.RegisterEvent, driver, "PLAYER_REGEN_ENABLED")
pcall(driver.RegisterEvent, driver, "LFG_LIST_SEARCH_RESULTS_RECEIVED")
pcall(driver.RegisterEvent, driver, "LFG_LIST_SEARCH_RESULT_UPDATED")
pcall(driver.RegisterEvent, driver, "LFG_LIST_ACTIVE_ENTRY_UPDATE")
pcall(driver.RegisterEvent, driver, "PARTY_INVITE_REQUEST")
driver:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_REGEN_DISABLED" then
        StopVisibleTicker()
        return
    end
    if event == "ADDON_LOADED" and name ~= "LFG - How It Should Be" then return end
    if not _G.LFGEnhanced then return end
    HookTutorial()
    WatchOptions(_G.LFGEnhanced.Options)
    if not discoveryTicker then
        -- Lazy options and UI rebuilt by other addons still get discovered with the finder closed.
        discoveryTicker = C_Timer.NewTicker(2.5, DiscoverFrames)
        driver:UnregisterEvent("ADDON_LOADED")
    end
    ScheduleTranslation()
end)
