-- EA_ShiftTotal  3.0（独立子插件，不改 EasyAuction 任何文件）
-- 功能：在物品提示里，把「背包总价」分别以括号形式挂到主插件已有的两行后面：
--   » 卖店价          右侧追加 （总价：X银Y铜）   —— 卖店单价 × 背包数量（无手续费）
--   » 拍卖价（税后）  右侧追加 （总价：X金Y银Z铜）—— 税后单价 × 背包数量
-- 不再单独追加一行总价。数据只走 EasyAuctionAPI 读取，不解析存档、不写父插件存档。
--
-- 调试入口（全部输出可进 BugSack / 自建窗口 / 聊天框）：
--   /eat            状态摘要（会同时存一份到 EA_ShiftTotalDB.LastReport）
--   /eat bug        完整诊断报告写进 BugSack 面板
--   /eat test       用背包第一件物品做一次端到端探测（会真的调用 tooltip 链路）
--   /eat watch      开关「每次 tooltip 的逐步骤日志」
--   /eat log        打印最近的逐步骤日志
--   /eat on|off     开关本插件功能
--   /eat clear      清空日志

local ADDON = ...
if type(ADDON) ~= "string" then ADDON = "EA_ShiftTotal" end

local FRAME = CreateFrame("Frame")
local DB
local LOG, LOG_MAX = {}, 400
local WATCH = false
local API_MISSING_WARNED = false

local stats = {
    events = 0,
    annotated = 0,      -- 成功标注过的 tooltip 个数
    lines = 0,          -- 追加出去的括号总价段个数
    hitVendor = 0,      -- 命中卖店价行次数
    hitAuction = 0,     -- 命中拍卖价行次数
    skipNoAPI = 0,
    skipNotReady = 0,
    skipNoLink = 0,
    skipNoID = 0,
    skipNoData = 0,
    skipZeroCount = 0,
    errors = 0,
}

-- 本插件追加段的固定色码与括号标记，用于重复进入时先剥离旧段、防叠加
local ANNOT_COLOR = "9aa0a6"
local ANNOT_OPEN  = "（总价："
local ANNOT_CLOSE = "）"

------------------------------------------------------------
-- 小工具
------------------------------------------------------------
local function Join(list, sep)
    local out = {}
    for i = 1, #list do out[i] = tostring(list[i]) end
    return table.concat(out, sep or " ")
end

local function Note(fmt, ...)
    local ok, line = pcall(string.format, fmt, ...)
    if not ok then line = tostring(fmt) end
    LOG[#LOG + 1] = ("%s %s"):format(date("%H:%M:%S"), line)
    if #LOG > LOG_MAX then table.remove(LOG, 1) end
    if WATCH then
        DEFAULT_CHAT_FRAME:AddMessage("|cff66ccff[EAT]|r " .. line)
    end
end

local function FormatCopper(copper)
    copper = math.max(0, math.floor(tonumber(copper) or 0))
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "金" end
    if s > 0 then parts[#parts + 1] = s .. "银" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "铜" end
    return table.concat(parts)
end

-- 货币图标串：优先原生 GetMoneyString（数字 + 金/银/铜小圆点），剥离其内嵌颜色码以跟随括号灰色；
-- 原生接口缺失时自拼 |T 图标兜底。诊断报告等纯文本场景仍用 FormatCopper。
local COIN_ICON = {
    g = "|TInterface\\MoneyFrame\\UI-GoldIcon:10:10:0:0|t",
    s = "|TInterface\\MoneyFrame\\UI-SilverIcon:10:10:0:0|t",
    c = "|TInterface\\MoneyFrame\\UI-CopperIcon:10:10:0:0|t",
}

local function StripMoneyColor(s)
    if type(s) ~= "string" then return s end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", "")
    s = s:gsub("|c%x%x%x%x%x%x", "")
    s = s:gsub("|r", "")
    return s
end

local function FallbackCoin(copper)
    copper = math.max(0, math.floor(tonumber(copper) or 0))
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. COIN_ICON.g end
    if s > 0 or g > 0 then parts[#parts + 1] = s .. COIN_ICON.s end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. COIN_ICON.c end
    return table.concat(parts, " ")
end

local function MoneyString(copper)
    copper = math.max(0, math.floor(tonumber(copper) or 0))
    if type(GetMoneyString) == "function" then
        local ok, str = pcall(GetMoneyString, copper, true)
        if ok and type(str) == "string" and #str > 0 then
            return StripMoneyColor(str)
        end
    end
    return FallbackCoin(copper)
end

local function AddonLoaded(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        return C_AddOns.IsAddOnLoaded(name)
    end
    if IsAddOnLoaded then return IsAddOnLoaded(name) end
    return nil
end

local function AddonMetadata(name, field)
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        return C_AddOns.GetAddOnMetadata(name, field)
    end
    if GetAddOnMetadata then return GetAddOnMetadata(name, field) end
    return nil
end

local function ContainerSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    end
    return (GetContainerNumSlots and GetContainerNumSlots(bag)) or 0
end

local function BagLink(bag, slot)
    if C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(bag, slot)
    end
    return GetContainerItemLink and GetContainerItemLink(bag, slot) or nil
end

local function ItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    local id = link:match("item:(%d+)")
    return id and tonumber(id) or nil
end

local function ItemName(itemID, link)
    local name
    if C_Item and C_Item.GetItemInfo then
        local ok, n = pcall(C_Item.GetItemInfo, link or itemID)
        if ok then name = n end
    end
    if type(name) ~= "string" and GetItemInfo then
        local ok, a, b, c = pcall(GetItemInfo, link or itemID)
        if ok then
            for _, v in ipairs({ a, b, c }) do
                if type(v) == "string" and #v > 0 and not v:find("|") and not v:find("INVTYPE") then
                    name = v
                    break
                end
            end
        end
    end
    return name
end

local function CountFor(itemID)
    local n
    if C_Item and C_Item.GetItemCount then
        local ok, v = pcall(C_Item.GetItemCount, itemID, false, false, false)
        if ok then n = v end
    end
    if not n and GetItemCount then
        local ok, v = pcall(GetItemCount, itemID, false, false)
        if ok then n = v end
    end
    return tonumber(n) or 0
end

-- 剥离颜色 / 链接转义码，取纯文本标签
local function StripCodes(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", "")
    s = s:gsub("|c%x%x%x%x%x%x", "")
    s = s:gsub("|r", "")
    s = s:gsub("|H.-|h", "")
    s = s:gsub("|h", "")
    return s
end

-- 取卖店单价（铜），口径与主插件 T.VendorPrice 一致：GetItemInfo 第 11 返回值
local function VendorUnit(link, itemID)
    local price
    if C_Item and C_Item.GetItemInfo then
        local ok, p = pcall(function() return select(11, C_Item.GetItemInfo(link or itemID)) end)
        if ok then price = p end
    end
    if type(price) ~= "number" and GetItemInfo then
        price = select(12, pcall(GetItemInfo, link or itemID))
    end
    price = tonumber(price)
    return (price and price > 0) and price or nil
end

------------------------------------------------------------
-- 报价：先解析变体键，再退回纯 itemID
------------------------------------------------------------
local function QuoteFor(itemID, readyAPI)
    local api = readyAPI or _G.EasyAuctionAPI
    if not api then return nil, "no-api" end
    if not readyAPI then
        local okReady, ready = pcall(api.IsReady)
        if not okReady then return nil, "IsReady-报错" end
        if not ready then return nil, "not-ready" end
    end

    local key
    if api.ResolveItemKey then
        local okKey, k = pcall(api.ResolveItemKey, itemID)
        if okKey and (type(k) == "string" or type(k) == "table") then key = k end
    end

    local quote, err
    if key and api.GetLatest then
        local ok, q, e = pcall(api.GetLatest, key)
        if ok then quote, err = q, e end
    end
    if not quote and api.GetLatest then
        local ok, q, e = pcall(api.GetLatest, itemID)
        if ok then quote, err = q, e end
        if quote then key = itemID end
    end
    return quote, err or "no-data", key
end

local function SettingsSafe()
    local api = _G.EasyAuctionAPI
    if not api then return nil, "no-api" end
    if not api.GetSettings then return nil, "no-GetSettings" end
    local ok, s, err = pcall(api.GetSettings)
    if not ok then return nil, "GetSettings-报错" end
    return s, err
end

------------------------------------------------------------
local function TooltipItemLink(tooltip)
    if type(tooltip.GetItem) ~= "function" then return nil end
    local _, link = tooltip:GetItem()
    if (issecretvalue and issecretvalue(link)) or type(link) ~= "string" or link == "" then return nil end
    return link
end

-- 构建本次 tooltip 的价格上下文
-- 返回 ctx 或 nil, reason
--   ctx.count          背包数量
--   ctx.vendorTotal    卖店总价（铜），无卖店价时为 nil
--   ctx.auctionTotal   拍卖税后总价（铜），无行情时为 nil
--   ctx.netUnit        税后单价（铜）
--   ctx.stale          行情是否较旧
--   ctx.key            行情键
------------------------------------------------------------
local function BuildContext(tooltip)
    local link = TooltipItemLink(tooltip)
    if not link then
        stats.skipNoLink = stats.skipNoLink + 1
        return nil, "no-link"
    end

    local api = _G.EasyAuctionAPI
    if not api then
        stats.skipNoAPI = stats.skipNoAPI + 1
        if not API_MISSING_WARNED and WATCH then
            API_MISSING_WARNED = true
            Note("EasyAuctionAPI 不存在（EasyAuction 可能没加载）")
        end
        return nil, "no-api"
    end

    local okReady, ready = pcall(api.IsReady)
    if not okReady or not ready then
        stats.skipNotReady = stats.skipNotReady + 1
        return nil, "not-ready"
    end

    local itemID = ItemIDFromLink(link)
    if not itemID then
        stats.skipNoID = stats.skipNoID + 1
        return nil, "no-itemid"
    end

    local count = CountFor(itemID)
    if count <= 0 then
        stats.skipZeroCount = stats.skipZeroCount + 1
        if WATCH then Note("背包含数为 0 id=%s", itemID) end
        return nil, "count-0"
    end

    local ctx = { itemID = itemID, link = link, count = count }

    -- 卖店总价（无手续费）
    local vUnit = VendorUnit(link, itemID)
    if vUnit then
        ctx.vendorTotal = math.floor(vUnit * count)
    end

    -- 拍卖税后总价
    local quote, err, key = QuoteFor(itemID, api)
    if not quote or not quote.price or quote.price <= 0 then
        stats.skipNoData = stats.skipNoData + 1
        if WATCH then Note("no-data id=%s err=%s key=%s", itemID, tostring(err), tostring(key)) end
    else
        local cut = 0.05
        local settings = SettingsSafe()
        if settings and tonumber(settings.auctionCut) then cut = tonumber(settings.auctionCut) end

        ctx.netUnit = math.floor(quote.price * (1 - cut))
        ctx.auctionTotal = math.floor(ctx.netUnit * count)
        ctx.key = key
        if api.IsStale then
            local okStale, stale = pcall(api.IsStale, key or itemID)
            if okStale then ctx.stale = stale end
        end
    end

    return ctx, "ok"
end

------------------------------------------------------------
-- 行匹配：返回 "vendor" / "auction" / nil
------------------------------------------------------------
local function MatchLabel(rawText)
    if issecretvalue and issecretvalue(rawText) then return nil end
    local t = StripCodes(rawText)
    t = t:gsub("^»%s*", ""):gsub("%s+$", "")
    if t == "卖店价" then return "vendor" end
    if t == "拍卖价" or t:find("^拍卖价（") then return "auction" end
    return nil
end

-- 剥离本插件上次追加的括号段；只有剥到自己的括号段时，才顺带清掉同段附带的灰色「数据较旧」
local function StripAnnotated(text)
    if type(text) ~= "string" then return "" end
    local before = text
    text = text:gsub("%s*|cff" .. ANNOT_COLOR .. ANNOT_OPEN .. ".-" .. ANNOT_CLOSE .. "|r", "")
    if text ~= before then
        text = text:gsub("%s*|cff999999数据较旧|r", "")
    end
    return text
end

local function AnnotateRight(rightFs, totalCopper, stale)
    if not rightFs or not rightFs.GetText then return false end
    local current = rightFs:GetText()
    if issecretvalue and issecretvalue(current) then return false end
    local original = StripAnnotated(current)
    if totalCopper and totalCopper > 0 then
        local seg = string.format(" |cff%s%s%s%s|r",
            ANNOT_COLOR, ANNOT_OPEN, MoneyString(totalCopper), ANNOT_CLOSE)
        if stale then seg = seg .. " |cff999999数据较旧|r" end
        rightFs:SetText(original .. seg)
        stats.lines = stats.lines + 1
    else
        rightFs:SetText(original)
    end
    return true
end

-- 延迟重跑标记：主插件价格行晚于本插件 PostCall 写入时，下一帧补标一次
local rerunning = setmetatable({}, { __mode = "k" })
local SafeAnnotate

local function AnnotateTooltip(tooltip, isRetry)
    if DB and DB.on == false then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local name = tooltip.GetName and tooltip:GetName()
    if not name or not tooltip.NumLines then return end

    local ctx, reason = BuildContext(tooltip)
    if not ctx then
        if WATCH then Note("跳过：%s", tostring(reason)) end
        return
    end

    local n = tooltip:NumLines() or 0
    local hitVendor, hitAuction = false, false

    for i = 1, n do
        local leftFs  = _G[name .. "TextLeft" .. i]
        local rightFs = _G[name .. "TextRight" .. i]
        if leftFs and leftFs.GetText then
            local kind = MatchLabel(leftFs:GetText())
            if kind == "vendor" and not hitVendor then
                AnnotateRight(rightFs, ctx.vendorTotal, false)
                hitVendor = true
                stats.hitVendor = stats.hitVendor + 1
            elseif kind == "auction" and not hitAuction then
                AnnotateRight(rightFs, ctx.auctionTotal, ctx.stale)
                hitAuction = true
                stats.hitAuction = stats.hitAuction + 1
            end
        end
    end

    if hitVendor or hitAuction then
        stats.annotated = stats.annotated + 1
    end
    local missingLine = (ctx.vendorTotal and not hitVendor) or (ctx.auctionTotal and not hitAuction)
    if missingLine and not isRetry and not rerunning[tooltip] and C_Timer and C_Timer.After then
        -- 主插件行可能还没写完，下一帧补标；只补一次，避免死循环
        rerunning[tooltip] = true
        C_Timer.After(0, function()
            rerunning[tooltip] = nil
            if tooltip.IsShown and tooltip:IsShown() then
                SafeAnnotate(tooltip, true)
            end
        end)
    end
end

SafeAnnotate = function(tooltip, isRetry)
    local ok, err = pcall(AnnotateTooltip, tooltip, isRetry)
    if not ok then
        stats.errors = stats.errors + 1
        Note("AnnotateTooltip 异常：%s", tostring(err))
        if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog(ADDON, tostring(err)) end
    end
end

------------------------------------------------------------
-- tooltip 钩子
------------------------------------------------------------
local hookedFrames = {}
local failedFrames = {}
local processorRegistered = false
local hookedCount = 0

local function HookTooltip(tt)
    if not tt or not tt.HookScript or hookedFrames[tt] or failedFrames[tt] then return false end
    -- 本服部分 tooltip 未注册 OnTooltipSetItem，先 HasScript 探活；挂钩再包 pcall，单个失败不影响其余 tooltip
    local name = tt.GetName and tt:GetName() or "?"
    if tt.HasScript and not tt:HasScript("OnTooltipSetItem") then
        Note("跳过钩子：%s 未注册 OnTooltipSetItem", name)
        failedFrames[tt] = true
        return false
    end
    local handler = function(frame)
        stats.events = stats.events + 1
        SafeAnnotate(frame)
    end
    local ok, err = pcall(function()
        tt:HookScript("OnTooltipSetItem", handler)
    end)
    if not ok then
        stats.errors = stats.errors + 1
        Note("挂钩失败：%s：%s", name, tostring(err))
        failedFrames[tt] = true
        return false
    end
    hookedFrames[tt] = true
    hookedCount = hookedCount + 1
    return true
end

local function RegisterProcessor()
    if processorRegistered then return true end
    local TDP = _G.TooltipDataProcessor
    local Enum = _G.Enum
    if not (TDP and TDP.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item) then
        Note("TooltipDataProcessor 不可用，回退 HookScript 方式")
        return false
    end
    local ok, err = pcall(function()
        TDP.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
            if not tooltip then return end
            stats.events = stats.events + 1
            SafeAnnotate(tooltip)
        end)
    end)
    if not ok then
        stats.errors = stats.errors + 1
        Note("TooltipDataProcessor 注册失败：%s", tostring(err))
        return false
    end
    processorRegistered = true
    return true
end

local function HookAll()
    RegisterProcessor()
    HookTooltip(_G.GameTooltip)
    HookTooltip(_G.ItemRefTooltip)
    HookTooltip(_G.ShoppingTooltip1)
    HookTooltip(_G.ShoppingTooltip2)
    HookTooltip(_G.ShoppingTooltip3)
end

-- Shift 按下 / 松开时重建可见 tooltip，让括号段随状态刷新
local function RebuildVisible(tooltip)
    if not tooltip or not tooltip.IsShown or not tooltip:IsShown() then return end
    local link = TooltipItemLink(tooltip)
    if not link then return end
    if tooltip.RefreshDataNextUpdate then
        pcall(tooltip.RefreshDataNextUpdate, tooltip)
    elseif tooltip.SetHyperlink then
        pcall(tooltip.SetHyperlink, tooltip, link)
    end
end

------------------------------------------------------------
-- 诊断报告
------------------------------------------------------------
local function Section(title)
    return "\n== " .. title .. " =="
end

local function Collect()
    local out = {}
    local function L(fmt, ...)
        local ok, s = pcall(string.format, fmt, ...)
        out[#out + 1] = ok and s or tostring(fmt)
    end

    L("EA_ShiftTotal 诊断报告  %s", date("%Y-%m-%d %H:%M:%S"))
    L("插件自身：loaded=%s  version=%s  on=%s  watch=%s",
        tostring(AddonLoaded("EA_ShiftTotal")),
        tostring(AddonMetadata("EA_ShiftTotal", "Version") or "?"),
        tostring(DB and DB.on),
        tostring(WATCH))

    out[#out + 1] = Section("A. 客户端 / 依赖")
    L("GetBuildInfo：%s", Join({ GetBuildInfo() }, " | "))
    L("EasyAuction loaded=%s  version=%s",
        tostring(AddonLoaded("EasyAuction")),
        tostring(AddonMetadata("EasyAuction", "Version") or "?"))
    L("BugSack loaded=%s   !BugGrabber loaded=%s",
        tostring(AddonLoaded("BugSack")), tostring(AddonLoaded("!BugGrabber")))
    L("EasyAuctionAPI 存在=%s  version=%s",
        tostring(_G.EasyAuctionAPI ~= nil),
        tostring(_G.EasyAuctionAPI and _G.EasyAuctionAPI.version or "?"))

    out[#out + 1] = Section("B. API 状态")
    local api = _G.EasyAuctionAPI
    if not api then
        L("API 不存在 —— 总价提示不可能工作，先确认 EasyAuction 是否真的加载成功")
    else
        local okReady, ready = pcall(api.IsReady)
        L("IsReady：ok=%s  ready=%s", tostring(okReady), tostring(ready))
        local s, serr = SettingsSafe()
        if s then
            L("GetSettings：auctionCut=%s  staleAfterSeconds=%s",
                tostring(s.auctionCut), tostring(s.staleAfterSeconds))
        else
            L("GetSettings：失败 %s", tostring(serr))
        end
        if api.GetMarketInfo then
            local okM, info, merr = pcall(api.GetMarketInfo)
            if okM and info then
                L("GetMarketInfo：scope=%s itemCount=%s updatedAt=%s exhaustive=%s",
                    tostring(info.scope), tostring(info.itemCount),
                    tostring(info.updatedAt), tostring(info.exhaustive))
            else
                L("GetMarketInfo：失败 %s", tostring(okM and merr or info))
            end
        end
    end

    out[#out + 1] = Section("C. tooltip 钩子 / 运行统计")
    L("已挂钩子 %d 个：%s", hookedCount, (function()
        local names = {}
        for tt in pairs(hookedFrames) do names[#names + 1] = tt:GetName() or "<无名>" end
        return #names > 0 and table.concat(names, ", ") or "无"
    end)())
    L("events=%d annotated=%d 括号段=%d 卖店行=%d 拍卖行=%d errors=%d",
        stats.events, stats.annotated, stats.lines,
        stats.hitVendor, stats.hitAuction, stats.errors)
    L("TooltipDataProcessor 已注册=%s", tostring(processorRegistered))
    L("skip noAPI=%d notReady=%d noLink=%d noID=%d noData=%d count0=%d",
        stats.skipNoAPI, stats.skipNotReady, stats.skipNoLink,
        stats.skipNoID, stats.skipNoData, stats.skipZeroCount)

    out[#out + 1] = Section("D. 背包样本（前 12 件）")
    local seen, shown = {}, 0
    for bag = 0, 4 do
        local slots = ContainerSlots(bag)
        for slot = 1, slots do
            local link = BagLink(bag, slot)
            if link then
                local id = ItemIDFromLink(link)
                if id and not seen[id] then
                    seen[id] = true
                    shown = shown + 1
                    local count = CountFor(id)
                    local vUnit = VendorUnit(link, id)
                    local quote, err, key = QuoteFor(id)
                    if quote then
                        L("[%d] %s (id=%d) 包内=%d 卖店单价=%s 行情=%s key=%s updated=%s qty=%s",
                            shown, tostring(ItemName(id, link) or "?"), id, count,
                            vUnit and FormatCopper(vUnit) or "—",
                            FormatCopper(quote.price),
                            tostring(key), tostring(quote.updated), tostring(quote.quantity))
                    else
                        L("[%d] %s (id=%d) 包内=%d 卖店单价=%s key=%s 取价失败=%s",
                            shown, tostring(ItemName(id, link) or "?"), id, count,
                            vUnit and FormatCopper(vUnit) or "—",
                            tostring(key), tostring(err))
                    end
                    if shown >= 12 then break end
                end
            end
        end
        if shown >= 12 then break end
    end
    if shown == 0 then L("没扫到物品（0-4 号包为空？）") end

    out[#out + 1] = Section("E. 端到端探测（真的跑一次 tooltip）")
    local probeOk, probeText = pcall(function()
        -- 优先挑「有卖店价或有行情」的物品做探测，避免选到炉石这类无价物品
        local fallback, best
        for b = 0, 4 do
            local slots = ContainerSlots(b)
            for s = 1, slots do
                local link = BagLink(b, s)
                local id = link and ItemIDFromLink(link)
                if id then
                    local v = VendorUnit(link, id)
                    local quote = QuoteFor(id)
                    local hasA = quote and quote.price and quote.price > 0
                    local score = (v and 2 or 0) + (hasA and 1 or 0)
                    if not fallback then fallback = { bag = b, slot = s, id = id, link = link } end
                    if score > (best and best.score or -1) then
                        best = { bag = b, slot = s, id = id, link = link, score = score, vUnit = v, quote = quote }
                    end
                end
            end
        end
        local pick = (best and best.score > 0) and best or fallback
        if not pick then return "背包为空，跳过探测" end

        local count = CountFor(pick.id)
        local cut = 0.05
        local settings = SettingsSafe()
        if settings and tonumber(settings.auctionCut) then cut = tonumber(settings.auctionCut) end
        local expVendor = pick.vUnit and math.floor(pick.vUnit * count) or nil
        local expAuction
        if pick.quote and pick.quote.price and pick.quote.price > 0 then
            expAuction = math.floor(math.floor(pick.quote.price * (1 - cut)) * count)
        end

        local beforeEvents, beforeAnn = stats.events, stats.annotated
        local beforeV, beforeA = stats.hitVendor, stats.hitAuction
        GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
        GameTooltip:SetBagItem(pick.bag, pick.slot)
        local n = GameTooltip:NumLines() or 0
        local priceLines, allLines = {}, {}
        for i = 1, n do
            local fsL = _G["GameTooltipTextLeft" .. i]
            local fsR = _G["GameTooltipTextRight" .. i]
            local l = (fsL and fsL:GetText()) or "<nil>"
            local r = (fsR and fsR:GetText()) or ""
            local line = l .. (r ~= "" and ("  | " .. r) or "")
            allLines[#allLines + 1] = line
            if l:find("卖店价") or l:find("拍卖价") or l:find("总价") or l:find("在售数") then
                priceLines[#priceLines + 1] = line
            end
        end
        local afterEvents, afterAnn = stats.events, stats.annotated
        local afterV, afterA = stats.hitVendor, stats.hitAuction
        GameTooltip:Hide()
        GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")

        local head = string.format(
            "探测：%s (id=%d) 包=%d 格=%d 包内=%d\n期望：卖店总价=%s  拍卖税后总价=%s\n事件增量=%d 标注增量=%d（卖店行+%d 拍卖行+%d）",
            tostring(ItemName(pick.id, pick.link) or "?"), pick.id, pick.bag, pick.slot, count,
            expVendor and FormatCopper(expVendor) or "—",
            expAuction and FormatCopper(expAuction) or "—",
            afterEvents - beforeEvents, afterAnn - beforeAnn,
            afterV - beforeV, afterA - beforeA)
        local priceBlock = #priceLines > 0 and ("价格行：\n" .. table.concat(priceLines, "\n")) or "价格行：（主插件未写卖店价/拍卖价行）"
        return head .. "\n" .. priceBlock .. "\n全部行：\n" .. table.concat(allLines, "\n")
    end)
    if probeOk then
        for line in tostring(probeText):gmatch("[^\n]+") do L("%s", line) end
    else
        L("探测报错：%s", tostring(probeText))
    end

    out[#out + 1] = Section("F. 最近日志")
    if #LOG == 0 then L("（暂无）") end
    for i = math.max(1, #LOG - 30), #LOG do L("%s", LOG[i]) end

    return table.concat(out, "\n")
end

------------------------------------------------------------
-- 输出到 BugSack / 自建窗口
------------------------------------------------------------
local dumpBox

local function EnsureDumpBox()
    if dumpBox then return dumpBox end
    local f = CreateFrame("Frame", "EASDumpFrame", UIParent)
    f:SetSize(760, 520)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)

    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(true)
    bg:SetColorTexture(0.05, 0.05, 0.06, 0.95)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("EA_ShiftTotal 诊断（Ctrl+A / Ctrl+C 可全选复制）")

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    local sf = CreateFrame("ScrollFrame", "EASDumpScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -36)
    sf:SetPoint("BOTTOMRIGHT", -34, 12)

    local eb = CreateFrame("EditBox", "EASDumpText", sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(GameFontHighlightSmall)
    eb:SetWidth(690)
    eb:SetMaxLetters(200000)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    sf:SetScrollChild(eb)

    dumpBox = { frame = f, edit = eb }
    return dumpBox
end

local function ShowInOwnBox(text)
    local box = EnsureDumpBox()
    box.frame:Show()
    box.edit:SetText(text)
    box.edit:SetCursorPosition(0)
    box.edit:SetFocus()
    if box.edit.HighlightText then box.edit:HighlightText() end
end

local function ShowInBugSack(text)
    local bs = _G.BugSack
    if not bs then return false end
    local box = _G.BugSackScrollText
    if not box then return false end
    if bs.OpenSack then pcall(bs.OpenSack, bs) end
    local function apply()
        if not box.SetText then return false end
        pcall(box.SetText, box, text)
        if box.SetCursorPosition then pcall(box.SetCursorPosition, box, 0) end
        if box.SetWidth then pcall(box.SetWidth, box, 700) end
        if box.SetHeight and box.GetStringHeight then
            local h = box:GetStringHeight()
            if h and h > 0 then pcall(box.SetHeight, box, h + 40) end
        end
        if box.Show then pcall(box.Show, box) end
        return true
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.15, apply)
    else
        apply()
    end
    return true
end

local function Deliver(text, useBugSack)
    if DB then DB.LastReport = text end
    if _G.AddonDebugBoardLog then pcall(_G.AddonDebugBoardLog, "EA_ShiftTotal", text) end
    if useBugSack and ShowInBugSack(text) then
        print("|cff33ff99[EAT]|r 诊断已写入 BugSack 面板。")
        return
    end
    ShowInOwnBox(text)
    print("|cff33ff99[EAT]|r 已用自带窗口显示（BugSack 不可用时）。")
end

------------------------------------------------------------
-- 命令
------------------------------------------------------------
local function PrintSummary()
    local api = _G.EasyAuctionAPI
    local ready = "false"
    if api and api.IsReady then
        local ok, r = pcall(api.IsReady)
        ready = tostring(ok and r)
    end
    print(("|cff33ff99[EAT]|r 开=%s 钩子=%d 事件=%d 标注=%d 括号段=%d 卖店=%d 拍卖=%d API=%s ready=%s 错误=%d")
        :format(tostring(DB and DB.on), hookedCount, stats.events, stats.annotated,
            stats.lines, stats.hitVendor, stats.hitAuction,
            tostring(api ~= nil), ready, stats.errors))
    print("|cff33ff99[EAT]|r 完整报告：/eat bug（写 BugSack）；端到端探测：/eat test")
end

SLASH_EAT1 = "/eat"
SlashCmdList["EAT"] = function(msg)
    msg = tostring(msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "" then
        PrintSummary()
        if DB then DB.LastReport = Collect() end
    elseif msg == "bug" then
        Deliver(Collect(), true)
    elseif msg == "test" then
        local report = Collect()
        Deliver(report, false)
        print("|cff33ff99[EAT]|r 端到端探测结果在报告 E 段。")
    elseif msg == "watch" then
        WATCH = not WATCH
        if DB then DB.watch = WATCH end
        print(("|cff33ff99[EAT]|r 逐步骤日志 %s"):format(WATCH and "已打开" or "已关闭"))
    elseif msg == "log" then
        if #LOG == 0 then
            print("|cff33ff99[EAT]|r 暂无日志")
        else
            for i = 1, #LOG do print("|cff999999" .. LOG[i] .. "|r") end
        end
    elseif msg == "clear" then
        LOG = {}
        print("|cff33ff99[EAT]|r 日志已清空")
    elseif msg == "on" then
        if DB then DB.on = true end
        print("|cff33ff99[EAT]|r 已开启")
    elseif msg == "off" then
        if DB then DB.on = false end
        print("|cff33ff99[EAT]|r 已关闭")
    else
        print("|cff33ff99[EAT]|r 可用：/eat  /eat bug  /eat test  /eat watch  /eat log  /eat clear  /eat on  /eat off")
    end
end

------------------------------------------------------------
-- 启动
------------------------------------------------------------
FRAME:RegisterEvent("ADDON_LOADED")
FRAME:RegisterEvent("PLAYER_LOGIN")
FRAME:RegisterEvent("MODIFIER_STATE_CHANGED")
FRAME:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            if type(EA_ShiftTotalDB) ~= "table" then EA_ShiftTotalDB = {} end
            DB = EA_ShiftTotalDB
            if DB.on == nil then DB.on = true end
            WATCH = DB.watch == true
            HookAll()
            Note("ADDON_LOADED：已挂 %d 个 tooltip 钩子", hookedCount)
        end
        return
    end

    if event == "PLAYER_LOGIN" then
        HookAll()
        local api = _G.EasyAuctionAPI
        Note("PLAYER_LOGIN：EasyAuction=%s API=%s",
            tostring(AddonLoaded("EasyAuction")), tostring(api ~= nil))
        if not api and not API_MISSING_WARNED then
            API_MISSING_WARNED = true
            print("|cff33ff99[EAT]|r 没找到 EasyAuctionAPI：EasyAuction 可能没加载，输入 /eat bug 看报告。")
        end
        return
    end

    if event == "MODIFIER_STATE_CHANGED" then
        if arg1 ~= "LSHIFT" and arg1 ~= "RSHIFT" then return end
        if DB and DB.on == false then return end
        -- 按下、松开都重建一次可见 tooltip，保证括号段与当前状态一致
        if _G.GameTooltip and GameTooltip:IsShown() then
            pcall(RebuildVisible, GameTooltip)
        end
        if _G.ItemRefTooltip and ItemRefTooltip:IsShown() then
            pcall(RebuildVisible, ItemRefTooltip)
        end
    end
end)
