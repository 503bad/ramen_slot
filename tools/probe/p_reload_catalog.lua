-- 開発用: catalog / machine を読み直して開始する(古いループは残るが、行の追加は冪等)
local dir = RS.modDir .. "Scripts\\"
for _, n in ipairs({ "common", "config", "catalog", "slotlogic", "machine" }) do package.loaded[n] = nil end
local cfg = require("config").load(RS.modDir .. "config.txt", RS.log)
require("catalog").start(cfg, RS.log)
local gi = FindFirstOf("GameInstance")
out("ReferencedObjects before", #gi.ReferencedObjects)
for _, p in ipairs({ "/Game/Men/MasterData/Supply/DT_Men_SupplyData.DT_Men_SupplyData", "/Game/Men/MasterData/Item/DT_Men_BuildableItemData.DT_Men_BuildableItemData" }) do
    local dt = require("catalog").load(p)
    out(p, tostring(dt and dt:IsValid()), tostring(require("catalog").keepAlive(dt)))
end
out("ReferencedObjects after", #gi.ReferencedObjects)
