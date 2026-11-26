local dir = RS.modDir .. "Scripts\\"
package.loaded["common"] = nil
local cfg = dofile(dir .. "config.lua").load(RS.modDir .. "config.txt", RS.log)
local cat = dofile(dir .. "catalog.lua")
cat.start(cfg, function(s) RS.log(s); out(s) end)
out("started")
