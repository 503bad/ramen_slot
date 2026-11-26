local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    return tostring(x)
end
local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local mesh = StaticFindObject("/Game/RamenSlot/Meshes/SM_RamenSlot_Body.SM_RamenSlot_Body")
out("mesh", tostring(mesh))
local ok, sp = pcall(function() return ksl:Conv_ObjectToSoftObjectReference(mesh) end)
out("conv", ok, tostring(sp), type(sp))
if ok then
    local ok2, id = pcall(function() return sp:GetObjectID() end)
    out("id", ok2, tostring(id))
end
-- ItemData にカウンター席はある?
local it = StaticFindObject("/Game/Men/MasterData/Item/DT_Men_ItemData.DT_Men_ItemData")
it:ForEachRow(function(name, r)
    local id = str(r.ItemId)
    if id:find("CounterSeat") or id:find("Facility.Sink") then out("itemdata", name, id, str(r.DisplayName)) end
end)
-- カウンター席の実物
for _, s in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    out("seat", s:GetFullName(), str(s.ItemId), str(s.bUseDefinitionWorldMesh))
    break
end
