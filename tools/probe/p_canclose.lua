-- 閉店できるかを、スロットの席の確保あり / なしで比べる
local sub = FindFirstOf("MenBusinessDaySubsystem")
local function can() local ok, r = pcall(function() return sub:CanCloseShopForBusiness() end); return ok and tostring(r) or ("ERR " .. tostring(r)) end
local function count() local ok, r = pcall(function() return sub:GetCurrentCustomerCount() end); return ok and tostring(r) or "?" end
out("subsystem", tostring(sub and sub:IsValid()), "customers", count())
out("CanClose (確保あり)", can())
local held = {}
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    local occ = a:GetOccupyingActor()
    if occ and occ:IsValid() and occ:GetFName():ToString() == a:GetFName():ToString() then
        a:ReleaseSeat(a)
        held[#held + 1] = a
    end
end
out("released", #held, "CanClose (確保なし)", can())
for _, a in ipairs(held) do a:TryOccupy(a) end
out("restored", #held, "CanClose (確保を戻した)", can())
for _, c in ipairs(FindAllOf("MenBossCustomerCharacter") or {}) do
    local l = c:K2_GetActorLocation()
    out("boss", c:GetFName():ToString(), "state", tostring(c.CustomerState), string.format("(%.0f,%.0f)", l.X, l.Y))
end
