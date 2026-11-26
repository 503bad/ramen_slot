-- RamenSlot: 用品ストアに「スロット」を追加する MOD(UE4SS Lua)

local VERSION = "0.2.1"
local TAG = "[RamenSlot] "
local function log(s) print(TAG .. tostring(s) .. "\n") end

local scriptPath = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("/", "\\")
local modDir = scriptPath:match("^(.*\\)Scripts\\[^\\]*$") or ".\\"

local cfg = require("config").load(modDir .. "config.txt", log)
log("v" .. VERSION .. " を読み込みました")

local function startPart(name)
    local ok, err = pcall(function() require(name).start(cfg, log) end)
    if not ok then log(name .. " の開始に失敗: " .. tostring(err)) end
end
startPart("catalog")
startPart("machine")

local devFile = io.open(modDir .. "Scripts\\dev.lua", "r")
if devFile then
    devFile:close()
    _G.RS = { log = log, modDir = modDir }
    require("dev").start(modDir, _G.RS)
end
