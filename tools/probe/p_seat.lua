-- 座席アクターの構造(型を確認してからプロパティを読む。型違いの読み取りはゲームが落ちる)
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
local function v3(v) return string.format("(%.1f,%.1f,%.1f)", v.X, v.Y, v.Z) end
local function cls(n) return StaticFindObject(n) end
local C_SCENE = cls("/Script/Engine.SceneComponent")
local C_SM = cls("/Script/Engine.StaticMeshComponent")
local C_SLOT = cls("/Script/RealRamenSimulator.MenSeatSlotComponent")
local C_FOCUS = cls("/Script/RealRamenSimulator.MenSeatFocusComponent")
local C_BOX = cls("/Script/Engine.BoxComponent")
out("classes", tostring(C_SCENE), tostring(C_SM), tostring(C_SLOT), tostring(C_FOCUS), tostring(C_BOX))
local s
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    if str(a.ItemId) == "Men.ItemId.Facility.CounterSeat" then s = a break end
end
out("seat", s:GetFullName())
out("loc", v3(s:K2_GetActorLocation()), "yaw", str(s:K2_GetActorRotation().Yaw))
local comps = s:K2_GetComponentsByClass(StaticFindObject("/Script/Engine.ActorComponent"))
for _, c in ipairs(comps) do
    if not tostring(c):find("^UObject") then c = c:get() end
    local line = str(c:GetClass():GetFName()) .. " " .. str(c:GetFName())
    if C_SCENE and c:IsA(C_SCENE) then
        line = line .. " rel=" .. v3(c.RelativeLocation) .. " yaw=" .. str(c.RelativeRotation.Yaw) .. " world=" .. v3(c:K2_GetComponentLocation())
    end
    if C_SM and c:IsA(C_SM) then
        local m = c.StaticMesh
        if m and m:IsValid() then line = line .. " mesh=" .. str(m:GetFName()) end
    end
    if C_SLOT and c:IsA(C_SLOT) then
        line = line .. " slot=" .. str(c.SlotId) .. " anchor=" .. v3(c.SeatAnchorRelativeTransform.Translation)
            .. " final=" .. v3(c.FinalSeatedAnchorRelativeTransform.Translation)
    end
    if C_FOCUS and c:IsA(C_FOCUS) then line = line .. " focusSlot=" .. str(c.SlotId) end
    if C_BOX and c:IsA(C_BOX) then line = line .. " ext=" .. v3(c.BoxExtent) end
    out(line)
end
