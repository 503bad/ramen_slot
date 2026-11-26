_G.OCC_MODE = "occupy"
-- スロットの席を「スロット自身」で確保して、お客さん向けの空き判定がどう変わるかを見る
-- arg: _G.OCC_MODE = "occupy"(確保する)/ "release"(外す)/ "show"(見るだけ)
local mode = _G.OCC_MODE or "show"
local function str(x)
    if type(x) ~= "userdata" then return tostring(x) end
    local ok, t = pcall(function() return x:GetFName():ToString() end)
    if ok then return t end
    return tostring(x)
end
local function state(a)
    local occ = a:GetOccupyingActor()
    return string.format("occupied=%s availCustomer=%s anySlot=%s slotDefault=%s occupant=%s",
        tostring(a:IsOccupied()), tostring(a:IsAvailableForCustomer()), tostring(a:HasAnyAvailableSeatSlot()),
        tostring(a:IsSeatSlotAvailable(FName("DefaultSeat"))), (occ and occ:IsValid()) and str(occ) or "nil")
end
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    local id = a.ItemId.TagName:ToString()
    if id:find("RamenSlot") then
        out(str(a), id)
        out("  before: " .. state(a))
        if mode == "occupy" then
            a:TryOccupy(a)
            out("  after occupy: " .. state(a))
        elseif mode == "release" then
            a:ReleaseSeat(a)
            out("  after release: " .. state(a))
        end
    end
end
