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
for _, c in ipairs(FindAllOf("WidgetBlueprintGeneratedClass") or {}) do
    local n = c:GetFullName()
    if n:find("Shop") or n:find("Supply") then
        out(n)
        local ok, cdo = pcall(function() return c:GetCDO() end)
        if ok and cdo and cdo:IsValid() then
            pcall(function() out("  type", str(cdo.SupplyShopType), "inherit", str(cdo.bInheritSupplyShopTypeFromPlayerController)) end)
            pcall(function() out("  CatalogCategoryTags", arr(cdo.CatalogCategoryTags)) end)
            pcall(function() out("  DefaultItemFilterTags", arr(cdo.DefaultItemFilterTags)) end)
            pcall(function() out("  UnlockedItemCategorySortOrder", arr(cdo.UnlockedItemCategorySortOrder)) end)
        else
            out("  no cdo", tostring(cdo))
        end
    end
end
-- 端末アクター
for _, t in ipairs(FindAllOf("MenSupplyOrderTerminalActor") or {}) do
    out("terminal", t:GetFullName(), str(t.SupplyOrderMenuTag))
end
