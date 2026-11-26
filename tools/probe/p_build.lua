local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:GetFullName() end)
    if ok then return t end
    return tostring(x)
end
local dt = StaticFindObject("/Game/Men/MasterData/Item/DT_Men_BuildableItemData.DT_Men_BuildableItemData")
local n = 0
dt:ForEachRow(function(name, row)
    n = n + 1
    local id = str(row.ItemId)
    if n <= 3 or id:find("Seat") or id:find("Chair") or id:find("Stool") or id:find("Furniture") then
        out(name, id, str(row.ItemCategory), str(row.DisplayName), str(row.SellPrice), str(row.bCanSell), str(row.bCanPack))
    end
end)
-- 先頭の行の soft ptr の中身
local r = dt:FindRow(dt:GetRowNames()[1])
for _, f in ipairs({ "WorldMesh", "Actor", "Icon", "BuildPayload" }) do
    local ok, v = pcall(function() return r[f] end)
    out(f, ok, str(v), type(v))
    if ok and type(v) == "userdata" then
        for _, sub in ipairs({ "SoftObjectPtr", "ObjectId", "AssetPath", "PackageName", "AssetName" }) do
            local ok2, w = pcall(function() return v[sub] end)
            out("  ." .. sub, ok2, str(w))
        end
    end
end
