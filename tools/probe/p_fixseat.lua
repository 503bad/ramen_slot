-- 開発用: 置いたスロットに、当たり判定の差し替えと注視範囲の移動を当てる(machine.lua の setupVisual と同じ処理)
local C_SM = StaticFindObject("/Script/Engine.StaticMeshComponent")
local C_FOCUS = StaticFindObject("/Script/RealRamenSimulator.MenSeatFocusComponent")
local ksl = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
local function vec(x, y, z) return { X = x, Y = y, Z = z } end
for _, a in ipairs(FindAllOf("MenCounterSeatActor") or {}) do
    if a.ItemId.TagName:ToString() == "Men.ItemId.Facility.RamenSlot" then
        local mesh = a.MeshComponent
        mesh:SetCollisionEnabled(0)
        local has = false
        for _, c in ipairs(a:K2_GetComponentsByClass(C_SM)) do
            if not tostring(c):find("^UObject") then c = c:get() end
            local m = c.StaticMesh
            if m and m:IsValid() and m:GetFName():ToString() == "Cube" then has = true end
        end
        if not has then
            local cube = ksl:LoadAsset_Blocking(ksl:Conv_SoftObjPathToSoftObjRef(ksl:MakeSoftObjectPath("/Engine/BasicShapes/Cube.Cube")))
            local tr = { Translation = vec(0, 0, 0), Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Scale3D = vec(1, 1, 1) }
            local c = a:AddComponentByClass(C_SM, true, tr, false)
            c:SetStaticMesh(cube)
            c:K2_AttachToComponent(a.SceneRootComponent, FName("None"), 0, 0, 0, false)
            c:K2_SetRelativeLocationAndRotation(vec(0, -24, 90), { Pitch = 0, Yaw = 0, Roll = 0 }, false, {}, false)
            c:SetRelativeScale3D(vec(0.60, 0.66, 1.80))
            c:SetHiddenInGame(true, false)
            c:SetCollisionEnabled(3)
            out("collider added")
        end
        for _, c in ipairs(a:K2_GetComponentsByClass(C_FOCUS)) do
            if not tostring(c):find("^UObject") then c = c:get() end
            c:K2_SetRelativeLocation(vec(0, 20, 33), false, {}, false)
            out("focus moved", c:K2_GetComponentLocation().X, c:K2_GetComponentLocation().Y)
        end
    end
end
