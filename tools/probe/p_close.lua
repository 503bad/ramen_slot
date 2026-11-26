-- 閉店を止めているものの調査: 残っているお客さんと、使用中の席
local n = 0
for _, c in ipairs(FindAllOf("MenCustomerCharacter") or {}) do
    local name = c:GetFName():ToString()
    if not name:find("Default__") then
        n = n + 1
        local seat = c.AssignedSeat
        out("customer", name, "state", tostring(c.CustomerState), "committed", tostring(c:IsCommittedToDespawn()),
            "seat", (seat and seat:IsValid()) and seat:GetFName():ToString() or "nil")
    end
end
out("customers", n)
local occ = 0
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    if a:IsOccupied() then occ = occ + 1 end
end
out("occupied seats", occ)
local gs = FindFirstOf("MenGameState")
for _, f in ipairs({ "IsShopOpen", "CanCloseShop", "IsBusinessOpen", "GetShopOpenState" }) do
    local ok, r = pcall(function() return gs[f](gs) end)
    if ok then out(f, tostring(r)) end
end
out("done")
