-- プレイヤーが今注目している物(操作表示の対象)を読む
local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x:GetFullName() end)
    if ok then return t end
    return tostring(x)
end
local pc = FindFirstOf("BP_Men_PlayerController_C")
local pawn = pc.Pawn
local C_INT = StaticFindObject("/Script/RealRamenSimulator.MenInteractionComponent")
local ic = pawn:GetComponentByClass(C_INT)
out("interaction comp", str(ic))
if ic and ic:IsValid() then
    for _, fn in ipairs({ "GetCurrentTarget", "GetFocusedActor", "GetCurrentFocusTarget" }) do
        local ok, r = pcall(function() return ic[fn](ic) end)
        out(fn, ok, str(r))
        if ok and type(r) == "userdata" then
            pcall(function() out("  owner", str(r:GetOwner())) end)
        end
    end
end
-- 近くのスロットの席の状態
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    if a.ItemId.TagName:ToString():find("RamenSlot") then
        local l, p = a:K2_GetActorLocation(), pawn:K2_GetActorLocation()
        local d = math.sqrt((l.X - p.X) ^ 2 + (l.Y - p.Y) ^ 2)
        if d < 400 then
            local occ = a:GetOccupyingActor()
            out(string.format("slot %s dist=%.0f occupant=%s", a:GetFName():ToString(), d, (occ and occ:IsValid()) and occ:GetFName():ToString() or "nil"))
        end
    end
end
