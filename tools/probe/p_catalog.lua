local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    return tostring(x)
end
local p = FindFirstOf("MenSupplyOrderPresenter")
out("ItemFilter", (function() local t = {} p.ItemFilterTags:ForEach(function(i, e) t[#t + 1] = str(e:get()) end) return table.concat(t, ",") end)())
local items = {}
p:GetCatalogItems(items)
local ids = {}
for i = 1, #items do
    local v = items[i]; if type(v) == "userdata" then local ok, g = pcall(function() return v:get() end); if ok then v = g end end
    ids[#ids + 1] = str(v.ItemId) .. "(" .. str(v.DisplayName) .. ")"
end
out(#ids, table.concat(ids, " "))
