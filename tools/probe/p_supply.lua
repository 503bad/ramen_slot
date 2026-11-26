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
local md = StaticFindObject("/Script/RealRamenSimulator.Default__MenMasterData")
local id = md.SupplyOrderDataTablePath:GetObjectID()
out("id type", type(id))
if type(id) == "table" or type(id) == "userdata" then
    local ok, e = pcall(function() for k, v in pairs(id) do out(" k", k, str(v)) if type(v) == "table" then for k2, v2 in pairs(v) do out("   ", k2, str(v2)) end end end end)
    out(ok, e)
end
local stat = StaticFindObject("/Script/RealRamenSimulator.Default__MenStatics")
local ok, dt = pcall(function() return stat:GetSupplyOrderDataTable() end)
out("statics supply", ok, str(dt))
