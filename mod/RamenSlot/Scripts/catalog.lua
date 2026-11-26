-- 用品ストアに「スロット」(通常台・高レート台)を追加する: ゲームのデータテーブルに行を足す
--   DT_Men_SupplyData(ストアの品目)      … カウンター席の行を複製して ID・名前・値段・アイコンを変える
--   DT_Men_BuildableItemData(設置物の定義) … カウンター席の行を複製して ID・名前・メッシュ・アイコンを変える
-- 設置されるアクターはカウンター席と同じ(BP_Men_CounterSeatActor)。見た目は machine.lua が差し替える。
-- 行はメモリ上にだけ足す(ゲームのファイルは変えない)。テーブルが読み直されたら足し直す。

local C = require("common")
local M = {}

-- 追加する品目。ItemId のタグは pak の Config/Tags/RamenSlotTags.ini で登録している(ue/RamenSlotTags.ini)
M.ITEMS = {
    { kind = "normal", id = "Men.ItemId.Facility.RamenSlot", row = "RamenSlot", sort = 1288,
      icon = "/Game/RamenSlot/Textures/T_RamenSlot_Icon.T_RamenSlot_Icon",
      name = "display_name", price = "price", unlock = "unlock_level" },
    { kind = "high", id = "Men.ItemId.Facility.RamenSlotHigh", row = "RamenSlotHigh", sort = 1289,
      icon = "/Game/RamenSlot/Textures/T_RamenSlot_Icon_High.T_RamenSlot_Icon_High",
      name = "high_display_name", price = "high_price", unlock = "high_unlock_level" },
}
M.ITEM_ID = M.ITEMS[1].id

-- ItemId から台の種類("normal" / "high")を返す。スロットでなければ nil
function M.kindOf(itemId)
    for _, it in ipairs(M.ITEMS) do
        if it.id == itemId then return it.kind end
    end
    return nil
end
M.SUPPLY_DT = "/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData"
M.BUILD_DT = "/Game/Men/MasterData/Item/DT_Men_BuildableItemData.DT_Men_BuildableItemData"
M.SRC_ITEM = "Men.ItemId.Facility.CounterSeat"
M.MESH = "/Game/RamenSlot/Meshes/SM_RamenSlot_Body.SM_RamenSlot_Body"

local function tagStr(t)
    local ok, s = pcall(function() return t.TagName:ToString() end)
    return ok and s or ""
end

local function findRowByItem(dt, itemId)
    local found
    dt:ForEachRow(function(name, row)
        if tagStr(row.ItemId) == itemId then found = name; return true end
    end)
    return found
end

-- パスからソフト参照を作る(UE4SS の LoadAsset はゲームのアセット一覧を引くので、MOD の pak の
-- アセットは見つからない。ソフト参照経由で読む)
function M.softPath(path)
    local ksl = C.static("/Script/Engine.Default__KismetSystemLibrary")
    return ksl:Conv_SoftObjPathToSoftObjRef(ksl:MakeSoftObjectPath(path))
end

function M.load(path)
    local o = StaticFindObject(path)
    if C.valid(o) then return o end
    local ok, r = pcall(function()
        local ksl = C.static("/Script/Engine.Default__KismetSystemLibrary")
        return ksl:LoadAsset_Blocking(M.softPath(path))
    end)
    if ok and C.valid(r) then return r end
    return nil
end
local load = M.load

local function softRef(obj)
    local ksl = C.static("/Script/Engine.Default__KismetSystemLibrary")
    return ksl:Conv_ObjectToSoftObjectReference(obj)
end

-- UGameInstance.ReferencedObjects(「ゲームインスタンスが生かしておくオブジェクト」の一覧)に加える
function M.keepAlive(obj)
    local gi = FindFirstOf("GameInstance")
    if not C.valid(gi) then return false end
    local arr = gi.ReferencedObjects
    local n = #arr
    for i = 1, n do
        local e = arr[i]
        if C.valid(e) and C.key(e) == C.key(obj) then return true end
    end
    arr[n + 1] = obj
    return true
end

-- テーブルが読み込まれていれば行を足す。足した(または既にある)なら true
local function ensure(dtPath, srcItem, item, apply, log)
    local dt = StaticFindObject(dtPath)
    if not C.valid(dt) then return false end
    -- 使われていない間に解放・再読み込みされると足した行が消えるので、ゲームインスタンスから参照して生かしておく
    M.keepAlive(dt)
    if dt:FindRow(item.row) ~= nil then return true end
    local src = findRowByItem(dt, srcItem)
    if not src then
        log("複製元の行が見つかりません: " .. srcItem .. " in " .. dtPath)
        return false
    end
    -- UE4SS の AddRow はこのゲームでは構造体のコピーに失敗するので、C++ 側(RamenSlotNative)で複製する
    if type(RamenSlotCloneRow) ~= "function" then
        log("RamenSlotNative(C++ 部分)が読み込まれていません。dlls\\main.dll を確認してください")
        return false
    end
    local ok, msg = RamenSlotCloneRow(dtPath, src, item.row)
    if not ok then
        log("行の複製に失敗: " .. tostring(msg) .. " (" .. dtPath .. ")")
        return false
    end
    local row = dt:FindRow(item.row)
    if row == nil then
        log("行を追加できませんでした: " .. dtPath)
        return false
    end
    row.ItemId = { TagName = FName(item.id) }
    apply(row)
    log("行を追加しました: " .. dtPath:match("([^%.]+)$") .. " / " .. item.row .. "(複製元 " .. src .. ")")
    return true
end

function M.start(cfg, log)
    local warnedAssets = false
    local function tick()
        local mesh = load(M.MESH)
        if not mesh then
            if not warnedAssets then
                log("MOD のアセット(pak)が読み込めません。RamenSlot_P.pak が ~mods にあるか確認してください")
                warnedAssets = true
            end
            return
        end
        for _, item in ipairs(M.ITEMS) do
            local icon = load(item.icon)
            local name = FText(cfg[item.name])
            local okS, eS = pcall(function()
                ensure(M.SUPPLY_DT, M.SRC_ITEM, item, function(row)
                    row.DisplayName = name
                    row.AutoDisplayName = name
                    row.Price = cfg[item.price]
                    row.UnlockLevel = cfg[item.unlock]
                    row.SortOrder = item.sort
                    if icon then row.Icon = softRef(icon) end
                end, log)
            end)
            if not okS then log("ストアの行の追加に失敗: " .. tostring(eS)) end
            local okB, eB = pcall(function()
                ensure(M.BUILD_DT, M.SRC_ITEM, item, function(row)
                    row.DisplayName = name
                    row.WorldMesh = softRef(mesh)
                    if icon then row.Icon = softRef(icon) end
                    row.SellPrice = cfg[item.price] / 2
                end, log)
            end)
            if not okB then log("設置物の行の追加に失敗: " .. tostring(eB)) end
        end
    end
    -- ストアのテーブルは端末を使うまで読み込まれないことがあるので、こちらから読み込んでおく
    local preloaded = false
    -- ゲームスレッドだけで繰り返す(別スレッドから ExecuteInGameThread を呼び続けると UE4SS の Lua が壊れることがある)
    LoopInGameThreadWithDelay(1000, function()
        if not preloaded then
            preloaded = true
            pcall(function() load(M.SUPPLY_DT) end)
            pcall(function() load(M.BUILD_DT) end)
        end
        local ok, e = pcall(tick)
        if not ok then log("catalog: " .. tostring(e)) end
    end)
end

return M
