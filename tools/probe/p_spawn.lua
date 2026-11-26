-- 開発用: プレイヤーの 2m 前にスロット(カウンター席のアクター + スロットの ItemId)を置く
local function v3(v) return string.format("(%.1f,%.1f,%.1f)", v.X, v.Y, v.Z) end
local pc = FindFirstOf("BP_Men_PlayerController_C")
local pawn = pc.Pawn
local loc = pawn:K2_GetActorLocation()
local rot = pawn:K2_GetActorRotation()
local yaw = math.rad(rot.Yaw)
local fx, fy = math.cos(yaw), math.sin(yaw)
-- 床の高さ: 近くのカウンター席(床置き)の高さを使う。無ければカプセルの下端
local target = { X = loc.X + fx * 200, Y = loc.Y + fy * 200, Z = loc.Z }
local z = loc.Z - 90
local seat = FindFirstOf("MenCounterSeatActor")
if seat and seat:IsValid() then z = seat:K2_GetActorLocation().Z end
out("player", v3(loc), "yaw", rot.Yaw, "floorZ", z)
local cls = StaticFindObject("/Game/Men/Blueprints/Facility/BP_Men_CounterSeatActor.BP_Men_CounterSeatActor_C")
out("class", tostring(cls and cls:IsValid()))
local world = pawn:GetWorld()
-- 座席アクターは座った人が +Y 側に来て -Y を向く。スツールがプレイヤー側に来るよう、アクターの +Y をプレイヤーへ向ける
local actorYaw = rot.Yaw + 90
local a = world:SpawnActor(cls, { X = target.X, Y = target.Y, Z = z }, { Pitch = 0, Yaw = actorYaw, Roll = 0 })
out("spawned", tostring(a and a:IsValid()))
if a and a:IsValid() then
    a.ItemId = { TagName = FName("Men.ItemId.Facility.RamenSlot") }
    out("itemId", a.ItemId.TagName:ToString(), a:GetFullName())
end
