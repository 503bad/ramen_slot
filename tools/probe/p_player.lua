-- プレイヤーの手持ち・着席状態(型を確認してから読む)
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
local function valid(o) local ok, r = pcall(function() return o:IsValid() end); return ok and r end
local C_MONEY = StaticFindObject("/Script/RealRamenSimulator.MenMoneyPickupActor")
local C_CARRY = StaticFindObject("/Script/RealRamenSimulator.MenCarryComponent")
local C_SEATUSE = StaticFindObject("/Script/RealRamenSimulator.MenPlayerSeatUseComponent")
out("classes", valid(C_MONEY), valid(C_CARRY), valid(C_SEATUSE))
local pc = FindFirstOf("BP_Men_PlayerController_C")
local pawn = pc.Pawn
out("pawn", str(pawn))
local carry = pawn:GetComponentByClass(C_CARRY)
out("carry", str(carry))
if valid(carry) then
    local ok, h = pcall(function() return carry:GetHeldActor() end)
    out("GetHeldActor", ok, str(h))
    if ok and valid(h) then
        out("held class", str(h:GetClass()))
        if h:IsA(C_MONEY) then
            out("money amount", h.PaymentAmount, "state", h.PaymentState, "itemId", str(h.ItemId))
        end
    end
end
local su = pawn:GetComponentByClass(C_SEATUSE)
out("seatuse", str(su))
if valid(su) then
    out("phase", su:GetSeatUsePhase(), "seat", str(su:GetActiveSeatActor()), "slot", str(su:GetActiveSeatSlotId()))
end
local gs = FindFirstOf("MenGameState")
out("gamestate money", gs.Money)
