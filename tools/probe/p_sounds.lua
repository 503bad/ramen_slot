-- 読み込まれている Wwise のイベント名を一覧(効果音の候補探し)
local names = {}
for _, e in ipairs(FindAllOf("AkAudioEvent") or {}) do
    local ok, n = pcall(function() return e:GetFullName() end)
    if ok and not n:find("Default__") then names[#names + 1] = n:gsub("^AkAudioEvent ", "") end
end
table.sort(names)
out("count", #names)
for _, n in ipairs(names) do out(n) end
-- 丁半台のクラスの既定値
local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local ok, cls = pcall(function()
    return ksl:LoadClassAsset_Blocking(ksl:Conv_SoftClassPathToSoftClassRef(ksl:MakeSoftClassPath("/Game/Men/Blueprints/Gamble/BP_Men_ChohanTableActor.BP_Men_ChohanTableActor_C")))
end)
out("chohan class", ok, tostring(cls))
if ok and cls and cls:IsValid() then
    local cdo = cls:GetCDO()
    for _, f in ipairs({ "DiceSpinStartEvent", "ResultWonEvent", "ResultLostEvent" }) do
        local ok2, e = pcall(function() return cdo[f]:GetFullName() end)
        out(f, ok2, tostring(e))
    end
end
