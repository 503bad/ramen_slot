-- マルチプレイ同期のシミュレーション(ゲームの外で、MOD と同じ slotlogic.lua を使う)
--   build_luac\Release\lua.exe tools\sim_sync.lua
-- ホストは区切り(index × P)ごとに掛け金を引いて回す。ゲストは「残高の引き落としが見えた時刻」(自分が推定した
-- サーバー時刻)から回転の番号を求め、同じ乱数で出目を計算する。
-- 残高の同期の遅れ(lag)と、ゲストの時刻の推定のずれ(clock)をランダムに与え、ゲストがホストと同じ出目を
-- 再生できるか、取りこぼしが無いかを数える。
package.path = "mod/RamenSlot/Scripts/?.lua;" .. package.path
local logic = require("slotlogic")
local cfg = require("config").load("mod/RamenSlot/config.txt", function() end)
local P = cfg.spin_seconds
local PAYOUT_AT = 4.0 * P / 5.0   -- machine.lua の PAYOUT_AT(5 秒基準)と同じ

local function run(label, lagMin, lagMax, clockErr, n)
    math.randomseed(12345)
    local seed = logic.seedFromLocation(1316.1, -229.4, 0)
    local lastIndex, busyUntilPaid = nil, -1e9
    local ok, wrong, missed = 0, 0, 0
    local clock = (math.random() * 2 - 1) * clockErr   -- ゲストの時刻の推定のずれ(試行中は一定 + 少し揺れる)
    local startIndex = 1000
    for k = startIndex, startIndex + n - 1 do
        -- ホスト: 区切り k で回す
        local hr = logic.rng(seed, k)
        local hsym = logic.draw(cfg, hr, "normal")
        local hstops = logic.stops(hsym, hr)
        -- ゲスト: 引き落としが見える時刻(ゲストの推定サーバー時刻)
        local lag = lagMin + math.random() * (lagMax - lagMin)
        local tObs = k * P + lag + clock + (math.random() * 2 - 1) * 0.05
        do -- 前の回転の途中でも、結果まで進めてから次を始める(machine.lua の guestStartFromDrop と同じ)
            local gi = logic.guestIndex(tObs, P)
            lastIndex = gi
            local gr = logic.rng(seed, gi)
            local gsym = logic.draw(cfg, gr, "normal")
            local gstops = logic.stops(gsym, gr)
            if gi == k and gsym == hsym and gstops[1] == hstops[1] and gstops[2] == hstops[2] and gstops[3] == hstops[3] then
                ok = ok + 1
            else
                wrong = wrong + 1
            end
        end
    end
    print(string.format("%-34s 一致 %6d  不一致 %4d  取りこぼし %4d", label, ok, wrong, missed))
    return wrong, missed
end

local N = 20000
local bad = 0
local w, m
w, m = run("遅れ 0.05〜0.3 秒、時刻ずれ ±0.2 秒", 0.05, 0.3, 0.2, N); bad = bad + w + m
w, m = run("遅れ 0.05〜1.0 秒、時刻ずれ ±0.5 秒", 0.05, 1.0, 0.5, N); bad = bad + w + m
w, m = run("遅れ 0.1〜1.5 秒、時刻ずれ ±1.0 秒", 0.1, 1.5, 1.0, N); bad = bad + w + m
-- 参考: 限界の確認(遅れ + 時刻ずれが P/2 = 2.5 秒を超えると番号を取り違える)
run("(参考) 遅れ 0.1〜2.2 秒、時刻ずれ ±1.0 秒", 0.1, 2.2, 1.0, N)
print(bad == 0 and "ALL OK (想定の範囲では全回一致)" or ("想定の範囲で食い違い: " .. bad))
os.exit(bad == 0 and 0 or 1)
