-- 抽選のシミュレーション(ゲームの外で、MOD と同じ slotlogic.lua / config.lua を使う)
--   build_luac\Release\lua.exe tools\sim_slot.lua [回数]
-- 確かめること:
--   1. 役ごとの出現率と払い戻し率が設定どおりか(通常台・高レート台)
--   2. 出目: 当たりなら 3 つ揃い、ハズレなら揃っていない
--   3. 同じ種・同じ番号なら必ず同じ出目(マルチプレイで全員が同じ結果になる前提)
package.path = "mod/RamenSlot/Scripts/?.lua;" .. package.path
local logic = require("slotlogic")
local cfg = require("config").load("mod/RamenSlot/config.txt", print)
local N = tonumber(arg[1]) or 2000000

local fails = 0
local function check(cond, msg)
    if not cond then fails = fails + 1; print("NG: " .. msg) end
end

for _, kind in ipairs({ "normal", "high" }) do
    local bet = logic.kindSettings(cfg, kind).bet
    local count, paid = {}, 0
    local seed = logic.seedFromLocation(861.6, -2220.3, 0)
    for i = 1, N do
        local rnd = logic.rng(seed, i)
        local sym, payout = logic.draw(cfg, rnd, kind)
        local stops = logic.stops(sym, rnd)
        local a, b, c = logic.symbolAt(1, stops[1]), logic.symbolAt(2, stops[2]), logic.symbolAt(3, stops[3])
        if sym then
            if i <= 200000 then check(a == sym and b == sym and c == sym, kind .. " win not aligned") end
        else
            if i <= 200000 then check(not (a == b and b == c), kind .. " loss aligned") end
        end
        count[sym or "-"] = (count[sym or "-"] or 0) + 1
        paid = paid + payout
    end
    print(string.format("== %s (bet %d, %d 回)", kind, bet, N))
    for _, e in ipairs(logic.table(cfg, kind)) do
        local got = (count[e.sym] or 0) / N
        print(string.format("  %-2s 配当 %5d  設定 1/%-6.0f  実測 1/%-8.1f", e.sym, e.payout, 1 / e.prob, got > 0 and 1 / got or 0))
        check(math.abs(got - e.prob) < 5 * math.sqrt(e.prob / N) + 1e-9, kind .. " " .. e.sym .. " probability off")
    end
    print(string.format("  払い戻し率 %.1f%%", paid / (N * bet) * 100))
end

-- 決定論性: 同じ種・番号なら同じ結果、違う番号なら(ほぼ)違う乱数列
local s1 = logic.seedFromLocation(1316.1, -229.4, 0)
local s2 = logic.seedFromLocation(1316.13, -229.41, 0.004) -- 同期の丸め程度の差
check(s1 == s2, "seed changes with tiny location error")
for i = 1, 1000 do
    local r1, r2 = logic.rng(s1, i), logic.rng(s1, i)
    check(r1() == r2() and r1() == r2(), "rng not deterministic")
end
check(logic.rng(s1, 1)() ~= logic.rng(s1, 2)(), "rng same for different index")

print(fails == 0 and "ALL OK" or ("FAILURES: " .. fails))
os.exit(fails == 0 and 0 or 1)
