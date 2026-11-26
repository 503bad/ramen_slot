-- スロットに座っているボスの待ち時間(タイムアウトで帰るか)
for _, c in ipairs(FindAllOf("MenCustomerCharacter") or {}) do
    local ok, seat = pcall(function() return c.AssignedSeat end)
    if ok and seat and seat:IsValid() and seat.ItemId.TagName:ToString():find("RamenSlot") then
        out(c:GetFName():ToString(), "state", tostring(c.CustomerState))
        for _, f in ipairs({ "AreWaitTimeoutsDisabled", "GetLeaveTimeoutWaitType", "HasLeftDueToTimeout" }) do
            local ok2, r = pcall(function() return c[f](c) end)
            out(" ", f, ok2, tostring(r))
        end
        for wt = 0, 3 do
            local ok3, r = pcall(function() return c:GetWaitTimeoutSeconds(wt) end)
            out("  GetWaitTimeoutSeconds(" .. wt .. ")", ok3, tostring(r))
        end
    end
end
out("done")
