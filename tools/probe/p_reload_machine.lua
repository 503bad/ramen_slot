-- 開発用: machine を読み直す(古いループを止められないので、既存のループは enabled フラグで止める)
local dir = RS.modDir .. "Scripts\\"
if _G.RS_MACHINE then _G.RS_MACHINE.stopped = true end
for _, n in ipairs({ "slotlogic", "machine" }) do package.loaded[n] = nil end
local cfg = require("config").load(RS.modDir .. "config.txt", RS.log)
local m = require("machine")
_G.RS_MACHINE = m
m.start(cfg, function(s) RS.log(s) end)
out("machine restarted")
