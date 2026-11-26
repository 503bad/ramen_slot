local bl = StaticFindObject("/Script/GameplayTags.Default__BlueprintGameplayTagLibrary")
local function t(s) return { TagName = FName(s) } end
local function m(a, b)
    local ok, r = pcall(function() return bl:MatchesTag(t(a), t(b), false) end)
    out("MatchesTag", a, b, ok, tostring(r))
end
m("Tutorial.Sequence.Drink", "Tutorial.Sequence.Drink")        -- ゲームの Config/Tags/*.ini のタグ
m("Tutorial.Sequence.StaffServing", "Tutorial.Sequence")       -- DefaultGameplayTags.ini のタグ
m("Men.ItemId.Facility.RamenSlot", "Men.ItemId.Facility.RamenSlot")
