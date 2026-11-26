local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x:GetFullName() end)
    if ok then return t end
    return tostring(x)
end
for _, t in ipairs(FindAllOf("MenSupplyOrderTerminalActor") or {}) do
    out("terminal", t:GetFName():ToString())
    out("  override", str(t.OverrideSupplyOrderDataTable))
    local ok, d = pcall(function() return t:GetSupplyOrderDataTable() end)
    out("  GetSupplyOrderDataTable", ok, str(d))
end
local p = FindFirstOf("MenSupplyOrderPresenter")
if p and p:IsValid() then
    out("shopType", p.ShopType, "filterMode", p.CatalogFilterMode)
    local t = {}
    p.ItemFilterTags:ForEach(function(i, e) t[#t + 1] = e:get().TagName:ToString() end)
    out("ItemFilterTags", table.concat(t, ","))
end
