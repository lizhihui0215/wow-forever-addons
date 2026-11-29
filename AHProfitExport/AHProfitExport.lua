local ADDON = ...

local function copyReagents(cost)
    local out = {}
    if type(cost) ~= "table" then return out end
    for _, line in ipairs(cost.reagents or {}) do
        out[#out + 1] = {
            itemID = line.itemID, quantity = line.quantity,
            unitCost = line.unitCost, source = line.source,
            have = line.have, shortfall = line.shortfall,
            lineCost = line.lineCost, crafted = line.crafted,
        }
    end
    return out
end

local exporting = false
local BATCH_ITEMS, BATCH_ROWS, FRAME_BUDGET_MS = 120, 60, 2
local profileTime = _G.debugprofilestop

local function ExportFailed(err)
    exporting = false
    if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog(ADDON, tostring(err)) end
    print("AHProfitExport: 导出失败，已保留上次结果。请打开专业面板后重试。")
end

-- 排名仍由 EasyAuction 计算，市场记录和配方明细分帧读取。
local function exportProfits()
    if exporting then
        print("AHProfitExport: 正在分帧导出中，请稍候...")
        return false
    end
    local ns = _G.EasyAuction12
    local engine = ns and ns.ProfessionEngine
    local economics = engine and engine.Economics
    local store = ns and ns.Store
    local api = _G.EasyAuctionAPI
    if not economics or type(economics.Ranked) ~= "function" or not store or type(store.GetItems) ~= "function"
        or not api or type(api.ResolveItemKey) ~= "function" or type(api.GetRecord) ~= "function"
        or type(api.GetHistory) ~= "function" then
        print("AHProfitExport: EasyAuction 尚未就绪，请稍后再输入 /ahprofit")
        return false
    end
    if type(api.IsReady) == "function" then
        local readyOK, ready = pcall(api.IsReady)
        if not readyOK then ExportFailed(ready); return false end
        if not ready then
            print("AHProfitExport: EasyAuction 尚未就绪，请稍后再输入 /ahprofit")
            return false
        end
    end
    local ok, rows = pcall(economics.Ranked, {
        skillLineIDs = { [2937] = true, [171] = true },
        showLoss = true, showUnpriced = true, ignorePostLimit = true,
        sortBy = "profit", descending = true,
    }, false)
    if not ok or type(rows) ~= "table" then
        ExportFailed(ok and "EasyAuction 未返回配方记录" or rows)
        return false
    end

    local okItems, items = pcall(store.GetItems)
    if not okItems or type(items) ~= "table" then
        ExportFailed(okItems and "EasyAuction 未返回市场记录" or items)
        return false
    end
    local itemKeys = {}
    for key in pairs(items) do
        itemKeys[#itemKeys + 1] = key
    end

    exporting = true
    local db = { exportedAt = time(), rows = {}, items = {} }
    local itemIdx, rowIdx = 1, 1
    local histories = {}

    local function History(key, record)
        local cacheKey = record and record.key or key
        local history = histories[cacheKey]
        if history == nil then
            history = api.GetHistory(key, 30) or false
            histories[cacheKey] = history
        end
        return history or nil
    end

    local function StepRows()
        local deadline = profileTime and profileTime() + FRAME_BUDGET_MS
        local limit = math.min(#rows, rowIdx + BATCH_ROWS - 1)
        for i = rowIdx, limit do
            local row = rows[i]
            local out = {
                recipeID = row.recipeID, name = row.name, outputItemID = row.outputItemID,
                skillLineID = row.skillLineID, skillUp = row.skillUp,
                craftableNow = row.craftableNow, sellable = row.sellable,
                totalCost = row.totalCost, costPerUnit = row.costPerUnit,
                yield = row.yield, price = row.price, unitRevenue = row.unitRevenue,
                revenue = row.revenue, cut = row.cut, deposit = row.deposit,
                profit = row.profit, profitPerUnit = row.profitPerUnit,
                margin = row.margin, roi = row.roi, rank = row.rank,
                liveCount = row.liveCount, quantity = row.quantity,
                updated = row.updated, age = row.age, stale = row.stale,
                priceable = row.priceable, recommended = row.recommended,
                reason = row.reason, reagents = copyReagents(row.cost),
            }
            if row.outputItemID then
                local key = api.ResolveItemKey(row.outputItemID)
                if key then
                    out.record = api.GetRecord(key)
                    out.history = History(key, out.record)
                end
            end
            db.rows[#db.rows + 1] = out
            rowIdx = i + 1
            if deadline and profileTime() >= deadline then break end
        end
    end

    local function StepItems()
        local deadline = profileTime and profileTime() + FRAME_BUDGET_MS
        local limit = math.min(#itemKeys, itemIdx + BATCH_ITEMS - 1)
        for i = itemIdx, limit do
            local key = itemKeys[i]
            local record = api.GetRecord(key)
            if record and record.itemKey and record.itemKey.itemID then
                local item = {
                    key = key, itemID = record.itemKey.itemID, name = record.name,
                    price = record.price, min = record.min, market = record.market,
                    quantity = record.quantity, listingCount = record.listingCount,
                    updated = record.updated, seen = record.seen, scans = record.scans,
                    bookStatus = record.bookStatus, bookQuantity = record.bookQuantity,
                    bookUpdated = record.bookUpdated,
                }
                local name = record.name or ""
                if name:match("药水") or name:match("药剂") or name:match("合剂")
                    or name:match("草") or name:match("鱼") or name:match("油") then
                    item.history = History(key)
                end
                db.items[#db.items + 1] = item
            end
            itemIdx = i + 1
            if deadline and profileTime() >= deadline then break end
        end
    end

    local function Step()
        if store.GetItems() ~= items then error("导出过程中切换了 EasyAuction 市场") end
        if itemIdx <= #itemKeys then StepItems()
        else StepRows() end
    end

    local function RunStep()
        local success, err = pcall(Step)
        if not success then
            ExportFailed(err)
        elseif itemIdx <= #itemKeys or rowIdx <= #rows then
            C_Timer.After(0, RunStep)
        else
            _G.AHProfitExportDB = db
            exporting = false
            print(string.format("AHProfitExport: 已分帧导出 %d 个配方、%d 个市场物品；现在输入 /reload 保存", #db.rows, #db.items))
        end
    end

    print(string.format("AHProfitExport: 开始分帧导出（%d 个物品、%d 个配方）...", #itemKeys, #rows))
    C_Timer.After(0, RunStep)
    return true
end

SLASH_AHPROFITEXPORT1 = "/ahprofit"
SlashCmdList.AHPROFITEXPORT = exportProfits
