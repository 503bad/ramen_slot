local function v3(v) return string.format("(%.1f,%.1f,%.1f)", v.X, v.Y, v.Z) end
local C_SEATUSE = StaticFindObject("/Script/RealRamenSimulator.MenPlayerSeatUseComponent")
local pawn = FindFirstOf("BP_Men_PlayerController_C").Pawn
local su = pawn:GetComponentByClass(C_SEATUSE)
local seat = su:GetActiveSeatActor()
out("phase", su:GetSeatUsePhase(), "slot", su:GetActiveSeatSlotId():ToString())
local pl, pr = pawn:K2_GetActorLocation(), pawn:K2_GetActorRotation()
out("pawn", v3(pl), "yaw", pr.Yaw)
if seat and seat:IsValid() then
    local al, ar = seat:K2_GetActorLocation(), seat:K2_GetActorRotation()
    out("seat", seat.ItemId.TagName:ToString(), v3(al), "yaw", ar.Yaw)
    -- アクター座標での位置
    local yaw = math.rad(ar.Yaw)
    local dx, dy = pl.X - al.X, pl.Y - al.Y
    local lx = dx * math.cos(yaw) + dy * math.sin(yaw)
    local ly = -dx * math.sin(yaw) + dy * math.cos(yaw)
    out("pawn in seat local", string.format("(%.1f,%.1f)", lx, ly), "relyaw", pr.Yaw - ar.Yaw)
    local ok, t = pcall(function() return seat:GetFinalSeatedAnchorTransform() end)
    if ok and t then pcall(function() out("FinalSeatedAnchorTransform", v3(t.Translation)) end) end
    local ok2, t2 = pcall(function() return seat:GetSeatAnchorTransform() end)
    if ok2 and t2 then pcall(function() out("SeatAnchorTransform", v3(t2.Translation)) end) end
end
