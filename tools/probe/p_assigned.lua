-- スロットの台を割り当てられているお客さん
for _, c in ipairs(FindAllOf("MenCustomerCharacter") or {}) do
    local ok, seat = pcall(function() return c.AssignedSeat end)
    if ok and seat and seat:IsValid() then
        local id = seat.ItemId.TagName:ToString()
        if id:find("RamenSlot") then
            out(c:GetFName():ToString(), "→", seat:GetFName():ToString(), "state", tostring(c.CustomerState))
        end
    end
end
out("done")
