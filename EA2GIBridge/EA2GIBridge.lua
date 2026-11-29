--[[
EA2GIBridge · EasyAuction → GearInsight 价格桥（独立子插件）

作用：
  只读 EasyAuctionAPI 的单件行情，写入 GearInsightForever.Prices 的 scan（拍卖行扫描价）槽位。
  这样 GearInsight 清背包 / 拍卖比 / 路线在取价时，"拍卖价" 一档就有数据，不再只回退商人价。

收集范围（ID 去重后统一写入）：
  1. 当前背包（0 ~ NUM_BAG_SLOTS）
  2. 银行（银行容器 + 已开银行格，仅在银行打开时可读）
  3. 已学专业配方：成品 + 材料（现代 C_TradeSkillUI 优先，退回旧 TradeSkill/Craft 接口）

边界：
  - 不修改 EasyAuction / GearInsight 任何原文件；两边任一缺失时静默退出，不报错。
  - 无报价 / 空簿的物品跳过，不写 0、不删除已有记录。
  - 专业配方数据未就绪（专业窗口未打开 / 接口不可用）时，该来源静默留空。

命令：
  /eagib          立即同步并打印结果
  /eagib status   查看两边就绪状态与上次同步统计（按来源拆分）
  /eagib bug      生成完整诊断并写入 BugSack 面板（可整段复制；别名 /eagib report）
]]

local ADDON = ...
local function LogError(err)
    if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog(ADDON, tostring(err)) end
end

----------------------------------------------------------------------
-- 探针：两边 API 是否就绪
----------------------------------------------------------------------

local function GetGearInsight()
    local gi = _G.GearInsightForever
    if type(gi) == "table"
        and type(gi.Prices) == "table"
        and type(gi.Prices.SetScan) == "function" then
        return gi
    end
    return nil
end

local function GetEasyAuction()
    local api = _G.EasyAuctionAPI
    if type(api) ~= "table" then return nil end
    if type(api.IsReady) ~= "function" or type(api.GetRecord) ~= "function" then return nil end
    local ok, ready = pcall(api.IsReady)
    if ok and ready then return api end
    return nil
end

----------------------------------------------------------------------
-- 桶名兜底：本服 GetRealmName() 可能返回空串，GI 的 Prices.Bucket() 因此返回 nil，
-- 写入/读取都会被跳过。这里在独立桥接插件内包一层 Bucket：取不到服务器名时回退到
-- 归一化名 / UnitFullName 第二段 / 固定 "forever"，保证读写用同一个桶键。
-- 不改 GI 原文件。
----------------------------------------------------------------------
local function ResolveRealm()
    -- 注意：本服官方服务器名接口返回空，UnitFullName 第二段其实是角色后缀（形如 -<后缀>），
    -- 拿来当桶键会让不同角色各存一桶、互不共享；所以官方接口取不到时直接用固定令牌，
    -- 对齐 EasyAuction 阵营-wide 行情簿，同阵营所有角色共享同一价格桶。
    local candidates = {
        function()
            if GetNormalizedRealmName then return GetNormalizedRealmName() end
        end,
        function()
            if GetRealmName then return GetRealmName() end
        end,
    }
    for _, fn in ipairs(candidates) do
        local ok, r = pcall(fn)
        if ok and type(r) == "string" and r ~= "" then return r end
    end
    return "forever"
end

local function ResolveBucketKey()
    local fac = UnitFactionGroup and UnitFactionGroup("player") or "Neutral"
    return ResolveRealm() .. "-" .. fac
end

local function PatchGIBucket(gi)
    if not gi or type(gi.Prices) ~= "table" then return end
    if gi.Prices.__bucketPatched then return end
    local orig = gi.Prices.Bucket
    gi.Prices.Bucket = function()
        if type(orig) == "function" then
            local ok, key = pcall(orig)
            if ok and type(key) == "string" and key ~= "" then return key end
        end
        return ResolveBucketKey()
    end
    gi.Prices.__bucketPatched = true
end

----------------------------------------------------------------------
-- 容器读取（背包 / 银行通用；C_Container 优先，退回旧接口）
----------------------------------------------------------------------

local function ContainerNumSlots(bag)
    local C = C_Container
    if type(C) == "table" and type(C.GetContainerNumSlots) == "function" then
        local ok, n = pcall(C.GetContainerNumSlots, bag)
        if ok then return tonumber(n) or 0 end
    end
    if type(GetContainerNumSlots) == "function" then
        local ok, n = pcall(GetContainerNumSlots, bag)
        if ok then return tonumber(n) or 0 end
    end
    return 0
end

local function ContainerItemID(bag, slot)
    local C = C_Container
    if type(C) == "table" and type(C.GetContainerItemInfo) == "function" then
        local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
        if ok and type(info) == "table" then return tonumber(info.itemID) end
    end
    if type(GetContainerItemInfo) == "function" then
        local ok, a, b, c, d, e, link, g, h, id = pcall(GetContainerItemInfo, bag, slot)
        if ok then
            id = tonumber(id) or (type(link) == "string" and tonumber(link:match("item:(%d+)")))
            return id
        end
    end
    return nil
end

local function LinkItemID(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
    return nil
end

-- ---------- 通用小工具 ----------
local function AddonLoaded(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) end
    if IsAddOnLoaded then return IsAddOnLoaded(name) end
    return nil
end

local function AddonMetadata(name, field)
    if C_AddOns and C_AddOns.GetAddOnMetadata then return C_AddOns.GetAddOnMetadata(name, field) end
    if GetAddOnMetadata then return GetAddOnMetadata(name, field) end
    return nil
end

local function s(v)
    if v == nil then return "nil" end
    local ok, t = pcall(tostring, v)
    return ok and t or "?"
end

local function Copper(c)
    c = tonumber(c)
    if not c or c <= 0 then return "0" end
    local g = math.floor(c / 10000)
    local sil = math.floor((c % 10000) / 100)
    local co = c % 100
    local out = ""
    if g > 0 then out = out .. g .. "金 " end
    if sil > 0 then out = out .. sil .. "银 " end
    if co > 0 then out = out .. co .. "铜" end
    return (out ~= "") and out:trim() or "0"
end

local function ContainerLink(bag, slot)
    local C = C_Container
    if type(C) == "table" and type(C.GetContainerItemLink) == "function" then
        local ok, l = pcall(C.GetContainerItemLink, bag, slot)
        if ok then return l end
    end
    if type(GetContainerItemLink) == "function" then
        local ok, l = pcall(GetContainerItemLink, bag, slot)
        if ok then return l end
    end
    return nil
end

local function VendorPrice(id)
    local r = { pcall(GetItemInfo, id) }
    if not r[1] then return nil end
    return tonumber(r[12]) or tonumber(r[11])
end


----------------------------------------------------------------------
-- 三个 ID 收集器
----------------------------------------------------------------------

local function AddID(seen, ids, id)
    id = tonumber(id)
    if id and id > 0 and not seen[id] then
        seen[id] = true
        ids[#ids + 1] = id
    end
    return id
end

local function CollectBags(seen, ids)
    local n = 0
    local bags = tonumber(NUM_BAG_SLOTS) or 4
    for bag = 0, bags do
        for slot = 1, ContainerNumSlots(bag) do
            local id = ContainerItemID(bag, slot)
            if id then n = n + (AddID(seen, ids, id) and 1 or 0) end
        end
    end
    return n
end

local function CollectBank(seen, ids)
    local n = 0
    local BANK = BANK_CONTAINER or -1
    -- 银行主体容器
    for slot = 1, ContainerNumSlots(BANK) do
        local id = ContainerItemID(BANK, slot)
        if id then n = n + (AddID(seen, ids, id) and 1 or 0) end
    end
    -- 已开启的银行格：编号 = NUM_BAG_SLOTS + i（与本地背包插件口径一致）
    local bankCount = 0
    if type(GetNumBankSlots) == "function" then
        local ok, n = pcall(GetNumBankSlots)
        if ok then bankCount = tonumber(n) or 0 end
    end
    local base = tonumber(NUM_BAG_SLOTS) or 4
    for i = 1, bankCount do
        local bag = base + i
        for slot = 1, ContainerNumSlots(bag) do
            local id = ContainerItemID(bag, slot)
            if id then n = n + (AddID(seen, ids, id) and 1 or 0) end
        end
    end
    return n
end

-- 现代 C_TradeSkillUI：成品 + 材料
local function CollectRecipeModern(seen, ids, TS, spell)
    local info = safeCall(TS.GetRecipeInfo, spell)
    if type(info) == "table" and info.learned == false then return end

    local outputID
    local schematic = safeCall(TS.GetRecipeSchematic, spell, false)
    if type(schematic) == "table" then
        if type(schematic.outputItemID) == "number" and schematic.outputItemID > 0 then
            outputID = schematic.outputItemID
        end
        local slots = schematic.reagentSlotSchematics
        if type(slots) == "table" then
            local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
            for _, slot in ipairs(slots) do
                local required = not slot.optional and (basic == nil or slot.reagentType == nil or slot.reagentType == basic)
                if required and type(slot.reagents) == "table" and #slot.reagents == 1 then
                    AddID(seen, ids, slot.reagents[1].itemID)
                end
            end
        end
    end

    if not outputID then
        local link = safeCall(TS.GetRecipeItemLink, spell)
        outputID = LinkItemID(link)
    end
    if not outputID and type(TS.GetRecipeOutputItemData) == "function" then
        local out = safeCall(TS.GetRecipeOutputItemData, spell)
        if type(out) == "table" then
            outputID = tonumber(out.itemID) or LinkItemID(out.hyperlink)
        end
    end
    AddID(seen, ids, outputID)

    -- 兜底：现代试剂接口
    if type(TS.GetRecipeNumReagents) == "function" and type(TS.GetRecipeReagentItemLink) == "function" then
        local num = safeCall(TS.GetRecipeNumReagents, spell)
        if type(num) == "number" and num > 0 then
            for i = 1, num do
                local link = safeCall(TS.GetRecipeReagentItemLink, spell, i)
                AddID(seen, ids, LinkItemID(link))
            end
        end
    end
end

local function CollectRecipes(seen, ids)
    local before = #ids

    -- 现代路径
    local TS = C_TradeSkillUI
    if type(TS) == "table" and type(TS.GetAllRecipeIDs) == "function" then
        if safeCall(TS.IsTradeSkillLinked) or safeCall(TS.IsTradeSkillGuild) then return 0 end
        local ok, spellIds = pcall(TS.GetAllRecipeIDs)
        if ok and type(spellIds) == "table" then
            for _, spell in ipairs(spellIds) do
                CollectRecipeModern(seen, ids, TS, spell)
            end
            return #ids - before
        end
    end

    -- 旧版 TradeSkill 路径
    if type(GetNumTradeSkills) == "function" and type(GetTradeSkillInfo) == "function" then
        local total = tonumber(safeCall(GetNumTradeSkills)) or 0
        for i = 1, total do
            local _, kind = safeCall(GetTradeSkillInfo, i)
            if kind ~= "header" then
                AddID(seen, ids, LinkItemID(safeCall(GetTradeSkillItemLink, i)))
                if type(GetTradeSkillNumReagents) == "function" and type(GetTradeSkillReagentItemLink) == "function" then
                    local rn = tonumber(safeCall(GetTradeSkillNumReagents, i)) or 0
                    for r = 1, rn do
                        AddID(seen, ids, LinkItemID(safeCall(GetTradeSkillReagentItemLink, i, r)))
                    end
                end
            end
        end
    end

    -- 旧版 Craft 路径
    if type(GetNumCrafts) == "function" and type(GetCraftInfo) == "function" then
        local total = tonumber(safeCall(GetNumCrafts)) or 0
        for i = 1, total do
            local _, kind = safeCall(GetCraftInfo, i)
            if kind ~= "header" then
                AddID(seen, ids, LinkItemID(safeCall(GetCraftItemLink, i)))
                if type(GetCraftNumReagents) == "function" and type(GetCraftReagentItemLink) == "function" then
                    local rn = tonumber(safeCall(GetCraftNumReagents, i)) or 0
                    for r = 1, rn do
                        AddID(seen, ids, LinkItemID(safeCall(GetCraftReagentItemLink, i, r)))
                    end
                end
            end
        end
    end

    return #ids - before
end

local function CollectAll()
    local seen, ids = {}, {}
    local bagN  = CollectBags(seen, ids)
    local bankN = CollectBank(seen, ids)
    local recipeN = CollectRecipes(seen, ids)
    return ids, { bag = bagN, bank = bankN, recipe = recipeN }
end

----------------------------------------------------------------------
-- 行情字段取值（单价铜；优先行情估计 market，退回最近报价 price）
----------------------------------------------------------------------

local function PickPrice(record)
    if type(record) ~= "table" then return nil end
    -- 行情估计 → 最近报价 → 对手最低挂单 → 全场最低挂单；不取自己的挂单 ownMin
    local price = tonumber(record.market) or tonumber(record.price)
        or tonumber(record.rivalMin) or tonumber(record.min)
    if price and price > 0 then return price end
    return nil
end

local function PickStamp(record)
    return tonumber(record.updated) or tonumber(record.seen) or tonumber(record.bookUpdated) or nil
end

local function PickSamples(record)
    local n = tonumber(record.scans) or tonumber(record.bookQuantity)
    return (n and n > 0) and math.floor(n) or 1
end

----------------------------------------------------------------------
-- 同步主流程
----------------------------------------------------------------------

local state = {
    total    = 0,   -- 去重后物品种类数
    priced   = 0,   -- 成功写入 AH 价
    skipped  = 0,   -- 无报价 / 失败
    src      = { bag = 0, bank = 0, recipe = 0 },
    lastSync = 0,
    lastError = nil,
}

local function WriteQuotes(prices, api, ids)
    local priced, firstError = 0, nil
    for _, id in ipairs(ids) do
        local ok, record = pcall(api.GetRecord, id)
        local price = ok and PickPrice(record)
        if not price and ok and type(api.ResolveItemKey) == "function" then
            local key
            ok, key = pcall(api.ResolveItemKey, id)
            if ok and key then ok, record = pcall(api.GetRecord, key)
            elseif not ok then record = key end
            price = ok and PickPrice(record)
        end
        if price then
            local wrote
            ok, wrote = pcall(prices.SetScan, id, price, PickSamples(record), PickStamp(record))
            if ok and wrote then priced = priced + 1
            elseif not ok then firstError = firstError or wrote end
        elseif not ok then
            firstError = firstError or record
        end
    end
    if firstError then LogError(firstError) end
    return priced
end

local function Sync(verbose)
    local gi, api = GetGearInsight(), GetEasyAuction()

    if not gi then
        state.lastError = "GearInsight 未就绪"
        if verbose then print("|cff77ccffEA2GI|r " .. state.lastError) end
        return false
    end
    if not api then
        state.lastError = "EasyAuction 未就绪（先到拍卖行扫一次）"
        if verbose then print("|cff77ccffEA2GI|r " .. state.lastError) end
        return false
    end

    PatchGIBucket(gi)

    local ids, src = CollectAll()
    local prices = gi.Prices
    local batch = type(prices.BeginBatch) == "function" and type(prices.EndBatch) == "function"
    if batch then prices.BeginBatch() end
    local ok, priced = pcall(WriteQuotes, prices, api, ids)
    if batch then prices.EndBatch() end
    if not ok then error(priced, 0) end
    local skipped = #ids - priced

    state.total    = #ids
    state.priced   = priced
    state.skipped  = skipped
    state.src      = src
    state.lastSync = time()
    state.lastError = nil

    if verbose then
        print(string.format(
            "|cff77ccffEA2GI|r 同步完成：共 %d 种（背包 %d / 银行 %d / 配方材料 %d），写入 AH 价 %d，无报价/失败 %d",
            #ids, src.bag, src.bank, src.recipe, priced, skipped))
    end
    return true
end

----------------------------------------------------------------------
-- ==================================================================
-- 诊断报告：/eagib bug（/eagib report）
-- 把排查所需信息一次性写进 BugSack 面板；BugSack 不可用时回退自带可复制窗口。
-- ==================================================================
local function BagSample(maxN)
    local seen, out = {}, {}
    local bags = tonumber(NUM_BAG_SLOTS) or 4
    for bag = 0, bags do
        local slots = ContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local id = ContainerItemID(bag, slot)
            if id and not seen[id] then
                seen[id] = true
                out[#out + 1] = { id = id, link = ContainerLink(bag, slot) }
                if #out >= maxN then return out end
            end
        end
    end
    return out
end

local function GIQuery(id, only)
    local g = GetGearInsight()
    if not (g and g.Prices and type(g.Prices.Get) == "function") then return nil end
    local ok, v = pcall(g.Prices.Get, id, only)
    if ok then return v end
    return nil
end

local function CompatAHPrice(id)
    local Au = rawget(_G, "Auctionator")
    local api = Au and Au.API and Au.API.v1
    if api and type(api.GetAuctionPriceByItemID) == "function" then
        local ok, p = pcall(api.GetAuctionPriceByItemID, "EA2GI", id)
        if ok then return tonumber(p) end
    end
    return nil
end

local function CollectReport()
    local L = {}
    local function line(...) L[#L + 1] = table.concat({ ... }, " ") end

    local gi = GetGearInsight()
    local ea = GetEasyAuction()
    if gi then PatchGIBucket(gi) end

    local build = "?"
    if GetBuildInfo then local b = { pcall(GetBuildInfo) }; build = b[1] and tostring(b[2] or b[1]) or "?" end
    local rawRealm = safeCall(GetRealmName)
    local realm = ResolveRealm()
    local faction = safeCall(UnitFactionGroup, "player") or "?"
    local name = safeCall(UnitName, "player") or "?"
    local level = safeCall(UnitLevel, "player") or "?"
    line("EA2GI Bridge 诊断报告")
    line("客户端 build:", s(build), " 服务器(原始)=", s(rawRealm), " 解析=", s(realm), " 阵营:", s(faction), " 角色:", s(name), " 等级:", s(level))
    line("")

    -- A. 插件加载
    line("== A. 插件加载状态 ==")
    line("EasyAuction       loaded=", s(AddonLoaded("EasyAuction")), " version=", s(AddonMetadata("EasyAuction", "Version") or "?"))
    line("GearInsight_Forever loaded=", s(AddonLoaded("GearInsight_Forever")))
    line("GearInsight_Forever_Bag loaded=", s(AddonLoaded("GearInsight_Forever_Bag")))
    line("EA2GIBridge       loaded=", s(AddonLoaded("EA2GIBridge")))
    line("BugSack           loaded=", s(AddonLoaded("BugSack")), "  !BugGrabber loaded=", s(AddonLoaded("!BugGrabber")))
    local realAu = rawget(_G, "Auctionator") ~= nil
    line("全局 Auctionator 存在=", s(realAu), "  (false => 用 EasyAuction 兼容层)")
    line("")

    -- B. 就绪状态
    line("== B. 就绪与价格桶 ==")
    line("GearInsight.Prices 存在=", s(gi ~= nil and gi.Prices ~= nil))
    if gi and gi.Prices and type(gi.Prices.Bucket) == "function" then
        local ok, bk = pcall(gi.Prices.Bucket)
        line("Prices.Bucket 桶键=", ok and s(bk) or ("错误: " .. s(bk)))
    end
    if gi and gi.Prices and type(gi.Prices.ScanInfo) == "function" then
        local ok, scanAt, n = pcall(gi.Prices.ScanInfo)
        if ok then
            line("Prices.ScanInfo  最近扫描时间戳=", s(scanAt), " 新扫描条数=", s(n))
        else
            line("Prices.ScanInfo 调用失败: ", s(scanAt))
        end
    end
    local ea = _G.EasyAuctionAPI
    line("EasyAuctionAPI 存在=", s(ea ~= nil))
    if ea then
        line("  IsReady=", s(safeCall(ea.IsReady)), " version=", s(safeCall(function() return ea.version end)))
        local ok, mi = pcall(function() return ea.GetMarketInfo and ea.GetMarketInfo() end)
        if ok and type(mi) == "table" then
            line("  MarketInfo scope=", s(mi.scope), " itemCount=", s(mi.itemCount), " updatedAt=", s(mi.updatedAt), " exhaustive=", s(mi.exhaustive))
        else
            line("  MarketInfo 不可用: ", s(mi))
        end
    end
    line("")

    -- C. 桥接自身状态
    line("== C. 桥接自身状态 ==")
    line("上次同步=", s(state.lastSync), " 累计 total=", s(state.total), " priced=", s(state.priced), " skipped=", s(state.skipped))
    line("来源计数  bank=", s(state.src.bank), " recipe=", s(state.src.recipe))
    line("lastError=", s(state.lastError))
    line("")

    -- D. 背包样本逐项对比
    line("== D. 背包样本逐项对比（最多 20 件）==")
    local sample = BagSample(20)
    if #sample == 0 then
        line("（背包为空或读取不到物品）")
    end
    for i, it in ipairs(sample) do
        local id, link = it.id, it.link
        local nm = link and link:match("%[(.-)%]") or ("#" .. s(id))
        line(string.format("[%d] id=%s %s", i, s(id), nm))
        line("  商人价=", s(Copper(VendorPrice(id))))
        local rec = nil
        if ea then
            rec = safeCall(ea.GetRecord, id)
            if not rec and ea.GetLatest then rec = safeCall(ea.GetLatest, id) end
        end
        if type(rec) == "table" then
            line("  EA record  market=", s(rec.market), " price=", s(rec.price), " rivalMin=", s(rec.rivalMin), " min=", s(rec.min), " updated=", s(rec.updated), " qty=", s(rec.quantity), " seen=", s(rec.seen))
        else
            line("  EA record: 无报价")
        end
        line("  GI  scan=", s(GIQuery(id, "scan")), " manual=", s(GIQuery(id, "manual")), " 合并=", s(GIQuery(id)))
        line("  兼容层 AHPrice=", s(CompatAHPrice(id)))
    end

    return table.concat(L, "\n")
end

-- 输出：优先 BugSack 面板，失败回退自带可复制窗口
local dumpBox
local function EnsureDumpBox()
    if dumpBox then return dumpBox end
    local f = CreateFrame("Frame", "EA2GIDumpFrame", UIParent)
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
    title:SetText("EA2GI Bridge 诊断（Ctrl+A / Ctrl+C 可全选复制）")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    local sf = CreateFrame("ScrollFrame", "EA2GIDumpScroll", f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 12, -36)
    sf:SetPoint("BOTTOMRIGHT", -34, 12)
    local eb = CreateFrame("EditBox", "EA2GIDumpText", sf)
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
    local box = _G.BugSackScrollText
    if not bs or not box then return false end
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
    if C_Timer and C_Timer.After then C_Timer.After(0.15, apply) else apply() end
    return true
end

local function DeliverReport(text)
    if _G.AddonDebugBoardLog then pcall(_G.AddonDebugBoardLog, "EA2GIBridge", text) end
    if ShowInBugSack(text) then
        print("|cff33ff99[EA2GI]|r 诊断已写入 BugSack 面板，可整段复制。")
    else
        ShowInOwnBox(text)
        print("|cff33ff99[EA2GI]|r BugSack 不可用，已用自带窗口显示。")
    end
end

-- 事件与节流
----------------------------------------------------------------------

local frame = CreateFrame("Frame")
local lastBag, lastRecipe = 0, 0
local syncPending = false
local waitingForCombat = false

local function TrySync(verbose)
    if InCombatLockdown and InCombatLockdown() then
        waitingForCombat = true
        if verbose then print("|cff77ccffEA2GI|r 将在脱战后同步。") end
        return
    end
    waitingForCombat = false
    local ok, err = pcall(Sync, verbose)
    if not ok then
        state.lastError = tostring(err)
        LogError(err)
        if verbose then print("|cff77ccffEA2GI|r 同步失败，输入 /eagib bug 查看诊断。") end
    end
end

local function Schedule(delay)
    if syncPending then return end
    syncPending = true
    local function run()
        syncPending = false
        TrySync(false)
    end
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(delay or 2, run)
    else
        run()
    end
end

-- 逐个安全注册事件：某个事件名在本服不存在时跳过，不阻断后续斜杠命令注册
local function RegisterSafe(event)
    if type(frame.RegisterEvent) ~= "function" then return end
    pcall(frame.RegisterEvent, frame, event)
end

RegisterSafe("PLAYER_ENTERING_WORLD")
RegisterSafe("PLAYER_REGEN_ENABLED")
RegisterSafe("BAG_UPDATE_DELAYED")
RegisterSafe("AUCTION_HOUSE_CLOSED")
RegisterSafe("BANKFRAME_OPENED")
RegisterSafe("TRADE_SKILL_SHOW")
-- 注：本服无 CRAFT_SHOW 事件（旧版裁缝/附魔窗口也走 TRADE_SKILL_SHOW），不再注册

frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        Schedule(3)
    elseif event == "PLAYER_REGEN_ENABLED" and waitingForCombat then
        Schedule(0)
    elseif event == "BAG_UPDATE_DELAYED" then
        local now = time()
        if now - lastBag >= 10 then
            lastBag = now
            Schedule(2)
        end
    elseif event == "AUCTION_HOUSE_CLOSED" then
        Schedule(2)
    elseif event == "BANKFRAME_OPENED" then
        Schedule(2)
    elseif event == "TRADE_SKILL_SHOW" then
        local now = time()
        if now - lastRecipe >= 10 then
            lastRecipe = now
            Schedule(2)
        end
    end
end)

-- 周期兜底：脱战状态下每 180 秒轻扫一次（平时由开包/关拍卖行/开银行事件即时触发）
if C_Timer and type(C_Timer.After) == "function" then
    local function Loop()
        Schedule(0)
        C_Timer.After(180, Loop)
    end
    C_Timer.After(120, Loop)
end

----------------------------------------------------------------------
-- 斜杠命令
----------------------------------------------------------------------

local function Trim(s)
    return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

SlashCmdList["EA2GI_BRIDGE"] = function(msg)
    local cmd = Trim(msg):lower()

    if cmd == "status" then
        local gi, api = GetGearInsight(), GetEasyAuction()
        print("|cff77ccffEA2GI|r 状态：GearInsight " .. (gi and "|cff33ff99✓|r" or "|cffff6060✗|r")
            .. "  EasyAuction " .. (api and "|cff33ff99✓|r" or "|cffff6060✗|r"))
        print(string.format("上次同步：%d 种（背包 %d / 银行 %d / 配方材料 %d）· 写入 %d / 跳过 %d%s",
            state.total, state.src.bag, state.src.bank, state.src.recipe,
            state.priced, state.skipped,
            state.lastError and (" · |cffff6060" .. state.lastError .. "|r") or ""))
        return
    end

    if cmd == "bug" or cmd == "report" then
        local ok, report = pcall(CollectReport)
        if ok then
            DeliverReport(report)
        else
            DeliverReport("诊断生成失败: " .. s(report))
        end
        return
    end

    TrySync(true)
end

SLASH_EA2GI_BRIDGE1 = "/eagib"
SLASH_EA2GI_BRIDGE2 = "/eagibridge"
