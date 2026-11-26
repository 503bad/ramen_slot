local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    return tostring(x)
end
local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local s = StaticFindObject("/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData")
out("supply valid", tostring(s and s:IsValid()))
s:ForEachRow(function(name, r)
    local id = str(r.ItemId)
    if id:find("CounterSeat") or id:find("RamenSlot") or str(r.DisplayName):find("スロット") then
        out(name, id, str(r.DisplayName), str(r.AutoDisplayName), r.Price, r.UnlockLevel, r.SortOrder, str(ksl:Conv_SoftObjectReferenceToString(r.Icon)))
    end
end)
local b = StaticFindObject("/Game/Men/MasterData/Item/DT_Men_BuildableItemData.DT_Men_BuildableItemData")
b:ForEachRow(function(name, r)
    local id = str(r.ItemId)
    if id:find("CounterSeat") or id:find("RamenSlot") or str(r.DisplayName):find("スロット") then
        out("B", name, id, str(r.DisplayName), str(ksl:Conv_SoftObjectReferenceToString(r.WorldMesh)), str(ksl:Conv_SoftObjectReferenceToString(r.Icon)))
    end
end)
