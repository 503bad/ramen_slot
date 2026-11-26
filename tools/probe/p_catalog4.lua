local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    return tostring(x)
end
local lib = StaticFindObject("/Script/RealRamenSimulator.Default__MenSupplyOrderTableLibrary")
local dt = StaticFindObject("/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData")
local gs = FindFirstOf("MenGameState")
local rows = {}
lib:GetAllSupplyOrderRows(dt, rows)
local found
for i = 1, #rows do
    local v = rows[i]
    if type(v) == "userdata" then local ok, g = pcall(function() return v:get() end); if ok then v = g end end
    if str(v.ItemId):find("RamenSlot") then found = v end
end
out("all rows", #rows, "found", found ~= nil)
local row = dt:FindRow("RamenSlot")
local ok, u = pcall(function() return lib:IsSupplyOrderItemUnlocked(row, gs) end)
out("unlocked(slot)", ok, tostring(u))
local ok2, u2 = pcall(function() return lib:IsSupplyOrderItemUnlocked(dt:FindRow("Men.ItemId.Facility.CounterSeat"), gs) end)
out("unlocked(counter)", ok2, tostring(u2))
local ok3, cls = pcall(function() return lib:ResolvePlacementClassification(row) end)
out("placement(slot)", ok3, str(cls))
local ok4, cls2 = pcall(function() return lib:ResolvePlacementClassification(dt:FindRow("Men.ItemId.Facility.CounterSeat")) end)
out("placement(counter)", ok4, str(cls2))
local bl = StaticFindObject("/Script/GameplayTags.Default__BlueprintGameplayTagLibrary")
local ok5, m = pcall(function() return bl:MatchesTag({ TagName = FName("Men.ItemId.Facility.RamenSlot") }, { TagName = FName("Men.ItemId.Facility") }, false) end)
out("MatchesTag", ok5, tostring(m))
