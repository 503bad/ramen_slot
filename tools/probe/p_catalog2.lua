local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    return tostring(x)
end
out("KeepAlive fn", type(RamenSlotKeepAlive))
if type(RamenSlotKeepAlive) == "function" then
    out("keep", RamenSlotKeepAlive("/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData"))
end
local n = 0
for _, dt in ipairs(FindAllOf("DataTable") or {}) do
    local name = dt:GetFullName()
    if name:find("SupplyData") or name:find("BuildableItemData") then
        n = n + 1
        out("dt", name, #dt, tostring(dt:FindRow("RamenSlot") ~= nil))
    end
end
local p = FindFirstOf("MenSupplyOrderPresenter")
if p and p:IsValid() then
    local items = {}
    p:GetCatalogItems(items)
    local found = false
    for i = 1, #items do
        local v = items[i]
        if type(v) == "userdata" then local ok, g = pcall(function() return v:get() end); if ok then v = g end end
        if str(v.ItemId):find("RamenSlot") then found = true; out("in catalog", str(v.DisplayName), v.Price, str(v.bUnlocked)) end
    end
    out("catalog count", #items, "found", found)
else
    out("presenter none")
end
local gs = FindFirstOf("MenGameState")
pcall(function() out("shop level", gs:GetShopLevel()) end)
