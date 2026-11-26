-- スロットの抽選と出目の決定(ゲームに依存しない部分)
-- 図柄の並びは docs/design/three_view_spec.md の 6 章(ue のテクスチャと同じ)。コマ番号は 0 始まり。

local M = {}

M.FRAMES = 12
M.REELS = {
    { "S7", "SM", "SB", "SP", "SM", "SB", "SM", "SP", "SB", "SM", "S7", "SP" }, -- 左
    { "SB", "SP", "SM", "S7", "SB", "SM", "SP", "SM", "SB", "SP", "SM", "S7" }, -- 中
    { "SP", "SM", "SB", "SM", "SP", "S7", "SM", "SB", "SP", "SM", "S7", "SB" }, -- 右
}

M.NAMES = { S7 = "7", SB = "ベル", SP = "プラム", SM = "どんぶり" }

-- 台の種類ごとの設定(確率の倍率・配当の倍率・掛け金)。kind = "normal" / "high"
function M.kindSettings(cfg, kind)
    if kind == "high" then
        return { probScale = cfg.high_prob_scale, payoutScale = cfg.high_payout_scale, bet = cfg.high_bet }
    end
    return { probScale = 1, payoutScale = 1, bet = cfg.bet }
end

-- 役の一覧(確率は 0〜1)。cfg で上書きできる。3 つ揃えば当たり
function M.table(cfg, kind)
    local k = M.kindSettings(cfg, kind)
    local function e(sym, p, pay)
        return { sym = sym, prob = p * k.probScale, payout = math.floor(pay * k.payoutScale + 0.5) }
    end
    return {
        e("S7", cfg.prob_777, cfg.payout_777),
        e("SB", cfg.prob_bell, cfg.payout_bell),
        e("SP", cfg.prob_plum, cfg.payout_plum),
        e("SM", cfg.prob_bowl, cfg.payout_bowl),
    }
end

local function framesOf(reel, sym)
    local r = {}
    for i, s in ipairs(M.REELS[reel]) do if s == sym then r[#r + 1] = i - 1 end end
    return r
end

-- 抽選: 当たりの図柄(または nil = ハズレ)と配当を返す
function M.draw(cfg, rnd, kind)
    rnd = rnd or math.random
    local x = rnd()
    local acc = 0
    for _, e in ipairs(M.table(cfg, kind)) do
        acc = acc + e.prob
        if x < acc then return e.sym, e.payout end
    end
    return nil, 0
end

-- 出目(各リールの止まるコマ)を決める。当たりなら 3 本とも同じ図柄、ハズレなら 3 つ揃わない並び
function M.stops(sym, rnd)
    rnd = rnd or math.random
    local function pick(t) return t[math.floor(rnd() * #t) + 1] end
    if sym then
        return { pick(framesOf(1, sym)), pick(framesOf(2, sym)), pick(framesOf(3, sym)) }
    end
    for _ = 1, 100 do
        local s = { math.floor(rnd() * M.FRAMES), math.floor(rnd() * M.FRAMES), math.floor(rnd() * M.FRAMES) }
        local a, b, c = M.REELS[1][s[1] + 1], M.REELS[2][s[2] + 1], M.REELS[3][s[3] + 1]
        if not (a == b and b == c) then return s end
    end
    return { 1, 2, 0 } -- SM, SM, SP
end

-- ---------- 決定論的な乱数 ----------
-- マルチプレイで全員が同じ出目を計算できるよう、ゲームの乱数ではなく Lua 5.4 の 64bit 整数で
-- splitmix64 を回す。種は台の位置(10cm 単位に丸めて、同期の誤差を吸収)と回転の番号から作る。
local MASK = 0x7FFFFFFFFFFFFFFF
local function mix(x)
    x = x + 0x9E3779B97F4A7C15
    x = (x ~ (x >> 30)) * 0xBF58476D1CE4E5B9
    x = (x ~ (x >> 27)) * 0x94D049BB133111EB
    return x ~ (x >> 31)
end

function M.seedFromLocation(x, y, z)
    local function q(v) return math.floor(v / 10 + 0.5) end
    return mix(q(x) * 73856093 ~ q(y) * 19349663 ~ q(z) * 83492791)
end

-- seed と回転の番号 index から、[0, 1) の乱数を返す関数を作る
function M.rng(seed, index)
    local state = mix(seed ~ (index * 0x632BE59BD9B4E019))
    return function()
        state = mix(state)
        return ((state & MASK) >> 11) / 4503599627370496.0 -- 52bit → [0, 1)
    end
end

-- ゲスト: 残高の引き落としが見えた時刻(ゲストが推定したサーバー時刻)から、ホストが回した回転の番号を求める。
-- ホストは時刻 index × P ちょうどに引き落とすので、見えた時刻を P 刻みに丸める(遅れ + 時刻のずれが P/2 未満なら正しい)。
-- 毎回独立に求める(前回の番号から補正すると、1 回の取り違えが以降に連鎖するため)
function M.guestIndex(tObserved, P)
    return math.floor(tObserved / P + 0.5)
end

function M.symbolAt(reel, frame) return M.REELS[reel][frame % M.FRAMES + 1] end

return M
