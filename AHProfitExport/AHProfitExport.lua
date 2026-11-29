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

local BATCH_ITEMS, BATCH_ROWS, FRAME_BUDGET_MS = 120, 60, 2
local profileTime = _G.debugprofilestop
local exporting = false
local lastStatus = "本次会话尚未导出"
local skillLines = { [2937] = true, [171] = true }

_G.AHProfitExportStatus = function() return lastStatus end

local function CopyRow(row)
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
    return out
end

local function CopyItem(key, record, History)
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
    return item
end

local function ExportFailed(err)
    exporting = false
    lastStatus = "失败 · " .. tostring(err)
    if _G.AddonDebugBoardLog then _G.AddonDebugBoardLog(ADDON, tostring(err)) end
    print("AHProfitExport: 导出失败，已保留上次结果。原因：" .. tostring(err))
end

local function UseVerifiedRanking(engine, economics, api)
    local addons = _G.C_AddOns
    local metadata = (addons and addons.GetAddOnMetadata) or _G.GetAddOnMetadata
    if type(metadata) ~= "function" then return false end
    local ok, version = pcall(metadata, "EasyAuction", "Version")
    if not ok and _G.AddonDebugBoardLog then
        _G.AddonDebugBoardLog(ADDON, "读取插件版本失败，使用兼容路径：" .. tostring(version))
    end
    -- The specialized filter and key tie-breaks match the installed EasyAuction release.
    return ok and version == "20261126.1"
        and api.version == 1 and type(api.GetRevision) == "function"
        and type(engine.AllRecipes) == "function" and type(engine.Setting) == "function"
        and type(economics.Analyse) == "function"
end

local function ReadMarketRevision(api)
    if type(api.GetRevision) ~= "function" then return nil end
    local ok, revision = pcall(api.GetRevision)
    if not ok then
        if _G.AddonDebugBoardLog then
            _G.AddonDebugBoardLog(ADDON, "读取市场修订号失败，使用兼容路径：" .. tostring(revision))
        end
        return nil
    end
    if type(revision) == "number" and (not issecretvalue or not issecretvalue(revision)) then return revision end
end

local function ProfitOrder(a, b)
    if a.profit ~= b.profit then
        if a.profit == nil then return false end
        if b.profit == nil then return true end
        return a.profit > b.profit
    end
    if a.name ~= b.name then return (a.name or "") < (b.name or "") end
    if a.recipeID ~= b.recipeID then return a.recipeID < b.recipeID end
    return a.owner < b.owner
end

local function RankRecipes(engine, economics, useVerifiedRanking, checkpoint)
    if not useVerifiedRanking then
        local rows = economics.Ranked({
            skillLineIDs = skillLines,
            showLoss = true, showUnpriced = true, ignorePostLimit = true,
            sortBy = "profit", descending = true,
        }, false)
        if type(rows) ~= "table" then error("EasyAuction 未返回配方记录", 0) end
        return rows
    end

    local minimumMargin = engine.Setting("minMarginPercent", 0) / 100
    local rows = {}
    for _, entry in ipairs(engine.AllRecipes(false)) do
        -- Analyse uses the same recipe as AllRecipes. Skip other professions before expensive costing.
        if entry.recipe and skillLines[entry.recipe.skillLineID] then
            local row = economics.Analyse(entry.recipeID, entry.character, "auction")
            if row and row.sellable ~= false and (not row.priceable or not (row.margin < minimumMargin)) then
                rows[#rows + 1] = row
            end
        end
        checkpoint(BATCH_ROWS)
    end
    table.sort(rows, ProfitOrder)
    return rows
end

local function BuildExport(engine, economics, items, api, useVerifiedRanking, hasRevision, setPhase)
    local count, sliceStart = 0, profileTime and profileTime()
    local function Checkpoint(limit)
        count = count + 1
        if count >= limit or (profileTime and profileTime() - sliceStart >= FRAME_BUDGET_MS) then
            coroutine.yield()
            count, sliceStart = 0, profileTime and profileTime()
        end
    end

    setPhase("配方排名")
    local rows = RankRecipes(engine, economics, useVerifiedRanking, Checkpoint)
    coroutine.yield()
    count, sliceStart = 0, profileTime and profileTime()

    local db = { exportedAt = time(), rows = {}, items = {} }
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

    local outputRecords = {}
    if useVerifiedRanking then
        for _, row in ipairs(rows) do
            if row.outputItemID then outputRecords[row.outputItemID] = false end
        end
    end

    local function ExportItem(key)
        local record = api.GetRecord(key)
        if record and record.itemKey and record.itemKey.itemID then
            db.items[#db.items + 1] = CopyItem(key, record, History)
            local id = record.itemKey.itemID
            local current = outputRecords[id]
            -- Only retain the winning quote for each output recipe. GetRecord has already read the market record.
            if current ~= nil and record.key == key then
                local updated = record.updated or record.seen or 0
                local previous = current and (current.updated or current.seen or 0)
                if not previous or updated > previous or (updated == previous and key < current.key) then
                    outputRecords[id] = record
                end
            end
        end
        Checkpoint(BATCH_ITEMS)
    end

    setPhase("市场记录")
    if hasRevision then
        -- The caller checks the market revision at the start and end of every slice.
        for key in pairs(items) do ExportItem(key) end
    else
        local keys = {}
        for key in pairs(items) do keys[#keys + 1] = key end
        for _, key in ipairs(keys) do ExportItem(key) end
    end

    setPhase("配方明细")
    for _, row in ipairs(rows) do
        local out = CopyRow(row)
        if row.outputItemID then
            if useVerifiedRanking then
                out.record = outputRecords[row.outputItemID] or nil
                if out.record then out.history = History(out.record.key, out.record) end
            else
                local key = api.ResolveItemKey(row.outputItemID)
                if key then
                    out.record = api.GetRecord(key)
                    out.history = History(key, out.record)
                end
            end
        end
        db.rows[#db.rows + 1] = out
        Checkpoint(BATCH_ROWS)
    end
    return db
end

local function StartExport(engine, economics, store, api)
    local items = store.GetItems()
    if type(items) ~= "table" then error("EasyAuction 未返回市场记录", 0) end
    local revision = ReadMarketRevision(api)
    local useVerifiedRanking = type(revision) == "number" and UseVerifiedRanking(engine, economics, api)
    local recipeRevision = useVerifiedRanking and engine.revision
    local phase, peak, frames = "等待", 0, 0

    local job = coroutine.create(function()
        return BuildExport(engine, economics, items, api, useVerifiedRanking, type(revision) == "number", function(name)
            phase = name
        end)
    end)
    local function CheckMarket()
        if store.GetItems() ~= items or (type(revision) == "number" and api.GetRevision() ~= revision) then
            error("导出期间拍卖数据已更新，请在市场稳定后重试", 0)
        end
        if recipeRevision and engine.revision ~= recipeRevision then
            error("导出期间专业数据已更新，请在专业数据稳定后重试", 0)
        end
    end
    local function Step()
        CheckMarket()
        local started = profileTime and profileTime()
        local ok, result = coroutine.resume(job)
        if started then peak = math.max(peak, profileTime() - started) end
        frames = frames + 1
        if not ok then error(result, 0) end
        CheckMarket()
        return result
    end
    local function RunStep()
        local ok, db = pcall(Step)
        if not ok then
            ExportFailed(phase .. " · " .. tostring(db))
        elseif coroutine.status(job) ~= "dead" then
            lastStatus = "进行中 · " .. phase
            C_Timer.After(0, RunStep)
        else
            _G.AHProfitExportDB = db
            exporting = false
            lastStatus = ("%d 个配方 / %d 个物品 · %s · %d 帧%s"):format(
                #db.rows, #db.items, useVerifiedRanking and "分批排名" or "主插件排名", frames,
                profileTime and (" · 单帧峰值 %.3f ms"):format(peak) or "")
            print(string.format("AHProfitExport: 已导出 %d 个配方、%d 个市场物品；现在输入 /reload 保存", #db.rows, #db.items))
        end
    end

    exporting = true
    lastStatus = "进行中 · 等待"
    print("AHProfitExport: 开始分帧导出，请稍候…")
    C_Timer.After(0, RunStep)
end

local function ExportProfits()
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
        local ok, ready = pcall(api.IsReady)
        if not ok then ExportFailed(ready); return false end
        if not ready then
            print("AHProfitExport: EasyAuction 尚未就绪，请稍后再输入 /ahprofit")
            return false
        end
    end
    local ok, err = pcall(StartExport, engine, economics, store, api)
    if not ok then ExportFailed(err) end
    return ok
end

SLASH_AHPROFITEXPORT1 = "/ahprofit"
SlashCmdList.AHPROFITEXPORT = ExportProfits
