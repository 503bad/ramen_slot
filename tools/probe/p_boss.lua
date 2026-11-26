-- スロットに座っているお客さん(ボス)の状態
local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x:GetFName():ToString() end)
    if ok then return t end
    return tostring(x)
end
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    local id = a.ItemId.TagName:ToString()
    local occ = a:GetOccupyingActor()
    if id:find("RamenSlot") and occ and occ:IsValid() and str(occ):find("Boss") then
        out("slot", str(a), "occupant", occ:GetFullName())
        local C_CUST = StaticFindObject("/Script/RealRamenSimulator.MenCustomerCharacter")
        out("isCustomer", tostring(occ:IsA(C_CUST)))
        pcall(function() out("AssignedSeat", str(occ.AssignedSeat)) end)
        pcall(function() out("AssignedSeatManager", str(occ.AssignedSeatManager)) end)
        -- 状態らしき値を拾う
        for _, f in ipairs({ "CurrentState", "BehaviorState", "CustomerState", "State", "CurrentBehaviorState", "OrderState", "bIsEating" }) do
            local ok, v = pcall(function() return occ[f] end)
            if ok and v ~= nil then out(f, str(v)) end
        end
    end
end
