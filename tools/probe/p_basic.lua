out("pak mesh:", tostring(StaticFindObject("/Game/RamenSlot/Meshes/SM_RamenSlot_Body.SM_RamenSlot_Body")))
local lib = StaticFindObject("/Script/GameplayTags.Default__BlueprintGameplayTagLibrary")
for _, t in ipairs({ "Men.ItemId.Furniture.RamenSlot", "Men.ItemId.Cookware.GasCylinder" }) do
    local ok, v = pcall(function() return lib:IsGameplayTagValid({ TagName = FName(t) }) end)
    out("tag", t, ok, tostring(v))
end
out("== DataTables")
for _, dt in ipairs(FindAllOf("DataTable") or {}) do
    local name = dt:GetFullName()
    if name:find("/Game/Men/", 1, true) then
        local ok, rs = pcall(function() return dt:GetRowStruct():GetFName():ToString() end)
        out(name, ok and rs or "?", #dt)
    end
end
