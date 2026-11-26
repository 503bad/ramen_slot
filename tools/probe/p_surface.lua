-- スロットの「お客さん用の置き場」(CustomerSideSurface)を操作棚の上へ移す(machine.lua と同じ処理)
local C_SURF = StaticFindObject("/Script/RealRamenSimulator.MenPlaceableSurfaceComponent")
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    if a.ItemId.TagName:ToString():find("RamenSlot") then
        for _, c in ipairs(a:K2_GetComponentsByClass(C_SURF)) do
            if not tostring(c):find("^UObject") then c = c:get() end
            local n = c:GetFName():ToString()
            if n == "CustomerSideSurface" then
                local parent = c:GetAttachParent()
                c:K2_SetRelativeLocation({ X = 0, Y = -6, Z = 92 }, false, {}, false)
                c:SetBoxExtent({ X = 24, Y = 7, Z = 4 }, true)
                local w = c:K2_GetComponentLocation()
                out(a:GetFName():ToString(), "moved; parent=", parent and parent:GetFName():ToString() or "nil",
                    string.format("world=(%.1f,%.1f,%.1f)", w.X, w.Y, w.Z))
            end
        end
    end
end
out("done")
