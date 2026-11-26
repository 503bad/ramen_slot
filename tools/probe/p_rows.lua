local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    return tostring(x)
end
local s = StaticFindObject("/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData")
local r = s:FindRow("RamenSlot")
out("supply", str(r.ItemId), str(r.DisplayName), str(r.AutoDisplayName), r.Price, r.UnlockLevel, r.SortOrder, str(r.bSpawnAsSupplyBox))
local b = StaticFindObject("/Game/Men/MasterData/Item/DT_Men_BuildableItemData.DT_Men_BuildableItemData")
local r2 = b:FindRow("RamenSlot")
out("build", str(r2.ItemId), str(r2.DisplayName), r2.SellPrice)
local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
out("mesh", str(ksl:Conv_SoftObjectReferenceToString(r2.WorldMesh)))
out("icon", str(ksl:Conv_SoftObjectReferenceToString(r2.Icon)), str(ksl:Conv_SoftObjectReferenceToString(r.Icon)))
out("actor", str(ksl:Conv_SoftClassReferenceToString(r2.Actor)))
local orig = b:FindRow("NewRow_6")
out("orig", str(orig.ItemId), str(orig.DisplayName))
