-- 開発用: MOD の Lua ファイルが構文的に読み込めるか(実行はしない)
for _, n in ipairs({ "main", "common", "config", "catalog", "slotlogic", "machine", "dev" }) do
    local f = io.open(RS.modDir .. "Scripts\\" .. n .. ".lua", "r")
    local src = f:read("a")
    f:close()
    local chunk, err = load(src, n, "t", {})
    out(n, chunk and "ok" or ("NG " .. tostring(err)))
end
