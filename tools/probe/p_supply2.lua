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
local dt = StaticFindObject("/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData")
out("rows", #dt)
dt:ForEachRow(function(name, r)
    local tags = {}
    pcall(function() r.PlacementClassificationTags:ForEach(function(i, t) tags[#tags + 1] = str(t:get()) end) end)
    out(name, str(r.Category), str(r.ItemId), str(r.CatalogCategoryOverride), str(r.PlacementClassificationSource),
        table.concat(tags, ","), str(r.DisplayName), str(r.AutoDisplayName), "box=" .. str(r.bSpawnAsSupplyBox),
        "unit=" .. str(r.OrderUnit), "max=" .. str(r.MaxOrderStacks), "pkg=" .. str(r.bDeliverAsSupplyPackage),
        "cap=" .. str(r.PackageCapacity), "price=" .. str(r.Price), "ut=" .. str(r.UnlockType), "lv=" .. str(r.UnlockLevel), "sort=" .. str(r.SortOrder))
end)
