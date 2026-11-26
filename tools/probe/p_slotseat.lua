-- 置いたスロットの座席部品の状態
local shownCounter = true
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
local function v3(v) return string.format("(%.1f,%.1f,%.1f)", v.X, v.Y, v.Z) end
local C_SCENE = StaticFindObject("/Script/Engine.SceneComponent")
local C_PRIM = StaticFindObject("/Script/Engine.PrimitiveComponent")
local C_FOCUS = StaticFindObject("/Script/RealRamenSimulator.MenSeatFocusComponent")
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    local id = str(a.ItemId)
    if id == "Men.ItemId.Facility.RamenSlot" or (id == "Men.ItemId.Facility.CounterSeat" and not shownCounter) then
        out("== " .. id, a:GetFName():ToString(), v3(a:K2_GetActorLocation()))
        out("  occupied", tostring(a:IsOccupied()), "availCustomer", tostring(a:IsAvailableForCustomer()), "anySlot", tostring(a:HasAnyAvailableSeatSlot()))
        out("  ItemState", str(a.ItemStateComponent), "plate", tostring(a:HasAttachedSeatNumberPlate()))
        for _, c in ipairs(a:K2_GetComponentsByClass(C_SCENE)) do
            if not tostring(c):find("^UObject") then c = c:get() end
            local line = "  " .. c:GetFName():ToString() .. " world=" .. v3(c:K2_GetComponentLocation())
            if c:IsA(C_PRIM) then
                line = line .. " coll=" .. tostring(c:GetCollisionEnabled()) .. " vis=" .. tostring(c:IsVisible())
            end
            if c:IsA(C_FOCUS) then line = line .. " FOCUS enabled=" .. tostring(c:IsSeatFocusEnabled()) end
            out(line)
        end
        if id == "Men.ItemId.Facility.CounterSeat" then shownCounter = true end
    end
end
