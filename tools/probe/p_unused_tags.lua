-- DT_Men_ItemId(タグの定義)のうち、設置物・ストア・アイテムのどの表にも使われていない Men.ItemId.* を探す
local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x.TagName:ToString() end)
    if ok then return t end
    ok, t = pcall(function() return x:ToString() end)
    if ok then return t end
    return tostring(x)
end
local used = {}
for _, p in ipairs({ "/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData",
    "/Game/Men/MasterData/Item/DT_Men_BuildableItemData.DT_Men_BuildableItemData",
    "/Game/Men/MasterData/Item/DT_Men_ItemData.DT_Men_ItemData" }) do
    local dt = StaticFindObject(p)
    if dt and dt:IsValid() then
        dt:ForEachRow(function(name, r) used[str(r.ItemId)] = true end)
    else
        out("not loaded", p)
    end
end
local tags = StaticFindObject("/Game/Men/MasterData/Item/DT_Men_ItemId.DT_Men_ItemId")
local n, list = 0, {}
tags:ForEachRow(function(name, r)
    local t = str(r.Tag)
    if t:find("^Men%.ItemId%.") and not used[t] then
        list[#list + 1] = t .. " [" .. str(r.DevComment) .. "]"
    end
    n = n + 1
end)
out("tags", n, "unused", #list)
for _, s in ipairs(list) do out(s) end
