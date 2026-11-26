for _, c in ipairs(FindAllOf("MenBossCustomerCharacter") or {}) do
    local l = c:K2_GetActorLocation()
    local seat = c.AssignedSeat
    out("boss", c:GetFName():ToString(), "state", tostring(c.CustomerState), "committed", tostring(c:IsCommittedToDespawn()),
        string.format("loc=(%.0f,%.0f)", l.X, l.Y), "seat", (seat and seat:IsValid()) and seat:GetFName():ToString() or "nil")
end
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    if a:GetFName():ToString():find("2147479459") then
        local occ = a:GetOccupyingActor()
        out("slot 459 occupant", (occ and occ:IsValid()) and occ:GetFName():ToString() or "nil")
    end
end
out("done")
