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

-- 分帧异步导出，彻底避免单帧遍历全量拍卖行物品导致游戏卡顿或 script ran too long 报错
local function exportProfits()
    if exporting then
        print("AHProfitExport: 正在分帧导出中，请稍候...")
        return false
    end
    local ns = _G.EasyAuction12
    local engine = ns and ns.ProfessionEngine
    local economics = engine and engine.Economics
    if not economics or not economics.Ranked then
        print("AHProfitExport: EasyAuction 尚未就绪，请稍后再输入 /ahprofit")
        return false
    end
    local ok, rows = pcall(economics.Ranked, {
        skillLineIDs = { [2937] = true, [171] = true },
        showLoss = true, showUnpriced = true, ignorePostLimit = true,
        sortBy = "profit", descending = true,
    }, false)
    if not ok or type(rows) ~= "table" then
        print("AHProfitExport: 导出失败，请打开专业面板后再试")
        return false
    end

    exporting = true
    local db = { exportedAt = time(), rows = {}, items = {} }
    local itemKeys = {}
    if ns.Store and ns.Store.GetItems and _G.EasyAuctionAPI then
        for key in pairs(ns.Store.GetItems()) do
            itemKeys[#itemKeys + 1] = key
        end
    end

    local api = _G.EasyAuctionAPI
    local itemIdx, rowIdx = 1, 1
    local BATCH_ITEMS, BATCH_ROWS = 120, 60

    local function StepRows()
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
            if row.outputItemID and api then
                local key = api.ResolveItemKey(row.outputItemID)
                if key then
                    out.record = api.GetRecord(key)
                    out.history = api.GetHistory(key, 30)
                end
            end
            db.rows[#db.rows + 1] = out
        end
        rowIdx = limit + 1
        if rowIdx <= #rows then
            C_Timer.After(0, StepRows)
        else
            _G.AHProfitExportDB = db
            exporting = false
            print(string.format("AHProfitExport: 已分帧导出 %d 个配方、%d 个市场物品；现在输入 /reload 保存", #db.rows, #db.items))
        end
    end

    local function StepItems()
        local limit = math.min(#itemKeys, itemIdx + BATCH_ITEMS - 1)
        for i = itemIdx, limit do
            local key = itemKeys[i]
            local record = api and api.GetRecord(key)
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
                    item.history = api.GetHistory(key, 30)
                end
                db.items[#db.items + 1] = item
            end
        end
        itemIdx = limit + 1
        if itemIdx <= #itemKeys then
            C_Timer.After(0, StepItems)
        else
            C_Timer.After(0, StepRows)
        end
    end

    print(string.format("AHProfitExport: 开始分帧导出（%d 个物品、%d 个配方）...", #itemKeys, #rows))
    if #itemKeys > 0 then
        C_Timer.After(0, StepItems)
    else
        C_Timer.After(0, StepRows)
    end
    return true
end

SLASH_AHPROFITEXPORT1 = "/ahprofit"
SlashCmdList.AHPROFITEXPORT = exportProfits
