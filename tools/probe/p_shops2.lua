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
local function arr(a)
    local t = {}
    pcall(function() a:ForEach(function(i, e) t[#t + 1] = str(e:get()) end) end)
    return table.concat(t, ",")
end
for _, w in ipairs(FindAllOf("MenSupplyOrderWidget") or {}) do
    out(w:GetFullName())
    pcall(function() out("  type", str(w.SupplyShopType), "inherit", str(w.bInheritSupplyShopTypeFromPlayerController)) end)
    pcall(function() out("  CatalogCategoryTags", arr(w.CatalogCategoryTags)) end)
    pcall(function() out("  DefaultItemFilterTags", arr(w.DefaultItemFilterTags)) end)
    pcall(function() out("  UnlockedItemCategorySortOrder", arr(w.UnlockedItemCategorySortOrder)) end)
    local p = w.Presenter
    if p and p:IsValid() then
        pcall(function() out("  P.ShopType", str(p.ShopType), "filter", str(p.CatalogFilterMode)) end)
        pcall(function() out("  P.CatalogCategoryTags", arr(p.CatalogCategoryTags)) end)
        pcall(function() out("  P.PlacementFilterTags", arr(p.PlacementFilterTags)) end)
        pcall(function() out("  P.ItemFilterTags", arr(p.ItemFilterTags)) end)
    end
end
for _, p in ipairs(FindAllOf("MenSupplyOrderPresenter") or {}) do
    out("presenter", p:GetFullName(), str(p.ShopType))
end
local pc = FindFirstOf("MenPlayerController")
pcall(function() out("pc", pc:GetFullName()) end)
