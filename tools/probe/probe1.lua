-- 調査 1: データテーブル・座席・お金
local function s(x) local ok, r = pcall(function() return tostring(x) end); return ok and r or "?" end
local function fn(o) local ok, r = pcall(function() return o:GetFullName() end); return ok and r or "?" end
local function tagname(t) local ok, r = pcall(function() return t.TagName:ToString() end); return ok and r or "?" end

out("== DataTables")
local dts = FindAllOf("DataTable") or {}
for _, dt in ipairs(dts) do
    local ok, rs = pcall(function() return dt:GetRowStruct():GetFName():ToString() end)
    local name = fn(dt)
    if name:find("/Game/Men/", 1, true) then out(name, ok and rs or "?", #dt) end
end

local function dumpTable(path, fields)
    local dt = StaticFindObject(path)
    if not dt or not dt:IsValid() then out("not found", path); return end
    out("== " .. path .. " rows=" .. #dt)
    dt:ForEachRow(function(name, row)
        local parts = { name }
        for _, f in ipairs(fields) do
            local ok, v = pcall(function()
                local x = row[f]
                if type(x) == "userdata" then
                    local ok2, t = pcall(function() return x.TagName:ToString() end)
                    if ok2 then return t end
                    local ok3, t3 = pcall(function() return x:ToString() end)
                    if ok3 then return t3 end
                    local ok4, t4 = pcall(function() return x.SoftObjectPtr.ObjectId.AssetPath.PackageName:ToString() .. "." .. x.SoftObjectPtr.ObjectId.AssetPath.AssetName:ToString() end)
                    if ok4 then return t4 end
                end
                return x
            end)
            parts[#parts + 1] = f .. "=" .. (ok and s(v) or "ERR")
        end
        out(table.concat(parts, " | "))
    end)
end

dumpTable("/Game/Men/MasterData/Item/DT_Men_BuildableItemData.DT_Men_BuildableItemData",
    { "ItemId", "ItemCategory", "DisplayName", "WorldMesh", "Actor", "bCanSell", "SellPrice", "bCanPack" })
