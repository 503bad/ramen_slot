-- スロットに座っているボスを、ゲームの退店処理(StartOutsideDespawnRoute、理由 = その他)で帰らせる
for _, c in ipairs(FindAllOf("MenCustomerCharacter") or {}) do
    local ok, seat = pcall(function() return c.AssignedSeat end)
    if ok and seat and seat:IsValid() and seat.ItemId.TagName:ToString():find("RamenSlot") then
        out("customer", c:GetFName():ToString(), "state", tostring(c.CustomerState), "seat", seat:GetFName():ToString())
        local ok2, e = pcall(function() c:StartOutsideDespawnRoute(2) end)
        out("StartOutsideDespawnRoute", ok2, tostring(e))
        out("state after", tostring(c.CustomerState), "committed", tostring(c:IsCommittedToDespawn()))
        local occ = seat:GetOccupyingActor()
        out("seat occupant", (occ and occ:IsValid()) and occ:GetFName():ToString() or "nil")
    end
end
out("done")
