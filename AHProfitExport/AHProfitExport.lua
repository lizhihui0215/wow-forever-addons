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

local function exportProfits()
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
    local db = { exportedAt = time(), rows = {}, items = {} }
    if ns.Store and ns.Store.GetItems and _G.EasyAuctionAPI then
        for key in pairs(ns.Store.GetItems()) do
            local record = EasyAuctionAPI.GetRecord(key)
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
                    item.history = EasyAuctionAPI.GetHistory(key, 30)
                end
                db.items[#db.items + 1] = item
            end
        end
    end
    for _, row in ipairs(rows) do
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
        if row.outputItemID and _G.EasyAuctionAPI then
            local key = EasyAuctionAPI.ResolveItemKey(row.outputItemID)
            if key then
                out.record = EasyAuctionAPI.GetRecord(key)
                out.history = EasyAuctionAPI.GetHistory(key, 30)
            end
        end
        db.rows[#db.rows + 1] = out
    end
    _G.AHProfitExportDB = db
    print(string.format("AHProfitExport: 已导出 %d 个配方、%d 个市场物品；现在输入 /reload 保存", #rows, #db.items))
    return true
end

SLASH_AHPROFITEXPORT1 = "/ahprofit"
SlashCmdList.AHPROFITEXPORT = exportProfits

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        C_Timer.After(4, exportProfits)
    end
end)
