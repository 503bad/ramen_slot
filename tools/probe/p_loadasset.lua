local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local p = "/Game/RamenSlot/Meshes/SM_RamenSlot_Body.SM_RamenSlot_Body"
local ok, path = pcall(function() return ksl:MakeSoftObjectPath(p) end)
out("MakeSoftObjectPath", ok, tostring(path))
local ok2, sp = pcall(function() return ksl:Conv_SoftObjPathToSoftObjRef(path) end)
out("Conv_SoftObjPathToSoftObjRef", ok2, tostring(sp))
local ok3, obj = pcall(function() return ksl:LoadAsset_Blocking(sp) end)
out("LoadAsset_Blocking", ok3, tostring(obj))
if ok3 and obj then
    out("valid", pcall(function() return obj:IsValid() end))
    pcall(function() out("name", obj:GetFullName()) end)
end
