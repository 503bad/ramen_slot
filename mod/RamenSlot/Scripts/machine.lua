-- スロット本体: 設置されたスロット(中身はカウンター席のアクター)の見た目を差し替え、座っている人がいれば回す
--
-- 見た目: カウンター本体のメッシュ(MeshComponent)をスロット筐体に替え、椅子のメッシュは隠す。
--   モデル(+X = プレイヤーが筐体を見る向き)を、座席の向き(座った人は -Y を向く)に合わせて Yaw -90 で置く。
--   リール 3 本は筐体のメッシュに取り付け、モデルの座標(docs/design/three_view_spec.md)で置く。
-- 遊び: 着席(SeatedIdle)している間、spin_seconds ごとに 1 回転。回し始めに掛け金を店の残高から引いて抽選し、
--   出目が揃った時点で配当を残高に足す。残高が掛け金に足りなければ回さない。
-- 抽選・お金の処理はホスト(GameState の権限を持つ側)だけで行う。
-- マルチプレイ: MOD は独自の通信をしない。ホストは共有のサーバー時刻の spin_seconds 刻みの区切りで回し、
--   出目は「台の位置 + 区切りの番号」を種にした自前の乱数で決める。お金の増減はホストだけ。
--   ゲストは「残高がちょうど掛け金ぶん減った」のを合図に、見えた時刻を区切りに丸めて番号を求め、同じ乱数で
--   出目を計算してリール・音・光を再生する(残高の同期の遅れぶん、ホストより少し遅れて回り始める)。

local C = require("common")
local catalog = require("catalog")
local logic = require("slotlogic")

local M = {}

local BODY = "/Game/RamenSlot/Meshes/SM_RamenSlot_Body.SM_RamenSlot_Body"
local REEL = {
    "/Game/RamenSlot/Meshes/SM_RamenSlot_Reel_L.SM_RamenSlot_Reel_L",
    "/Game/RamenSlot/Meshes/SM_RamenSlot_Reel_C.SM_RamenSlot_Reel_C",
    "/Game/RamenSlot/Meshes/SM_RamenSlot_Reel_R.SM_RamenSlot_Reel_R",
}
local REEL_POS = { { 22, -15, 118 }, { 22, 0, 118 }, { 22, 15, 118 } } -- モデル座標(cm)
-- 筐体メッシュの座席アクター内での置き方(座った人の位置 FinalSeatedAnchor = (0, 45) にスツールが来る)
local BODY_LOC = { X = 0, Y = 3, Z = 0 }
local BODY_ROT = { Pitch = 0, Yaw = -90, Roll = 0 }
-- 当たりで光らせる材質スロットと、その発光の強さ(通常 / 当たり)。値は ue/scripts/create_assets.py の既定値に合わせる
local LIGHT_BASE = { Sign = 1.5, Red = 0.0, Line = 3.0, Button = 0.6 }
local LIGHT_WIN = { Sign = 12.0, Red = 6.0, Line = 25.0, Button = 10.0 }

local SPIN_SPEED = 720            -- 度/秒
local STOP_AT = { 2.4, 3.1, 3.8 } -- 回し始めからの停止時刻(秒)。spin_seconds に合わせて伸縮する
local PAYOUT_AT = 4.0
local SEATED_IDLE = 4

local machines = {} -- key = アクターのアドレス
local cfg, log

-- スロットなら台の種類("normal" / "high")、そうでなければ nil
local function kindOf(actor)
    local ok, id = pcall(function() return actor.ItemId.TagName:ToString() end)
    if not ok then return nil end
    return catalog.kindOf(id)
end

local function betOf(m) return logic.kindSettings(cfg, m.kind).bet end

-- 同期の診断ログ(config の debug_sync = 1 のとき)。ホストとゲストのログを突き合わせて食い違いを調べる
local function dbg(m, fmt, ...)
    if cfg.debug_sync ~= 1 then return end
    local role = M.isHostCached and "HOST" or "GUEST"
    local name = m and m.actor and C.valid(m.actor) and m.actor:GetFName():ToString() or "-"
    log(string.format("[sync %s %s] " .. fmt, role, name, ...))
end

local function compsOf(actor, className)
    local cls = C.engineCls(className) or C.cls(className)
    local res = {}
    local ok, arr = pcall(function() return actor:K2_GetComponentsByClass(cls) end)
    if not ok or arr == nil then return res end
    for _, c in ipairs(arr) do
        if not tostring(c):find("^UObject") then c = c:get() end
        if C.valid(c) then res[#res + 1] = c end
    end
    return res
end

local function meshName(c)
    local ok, n = pcall(function() return c.StaticMesh:GetFName():ToString() end)
    return ok and n or ""
end

-- カウンター席は設置時に卓上番号札を自動で置くが、スロットには不要なので取り除く(ホストのみ)
local function removePlates(a)
    pcall(function() a.bSpawnSeatNumberPlateOnPurchase = false end)
    local gs = FindFirstOf("MenGameState")
    local ok, auth = pcall(function() return gs:HasAuthority() end)
    if not (ok and auth) then return end
    local ok2, plates = pcall(function() return a:GetAttachedSeatNumberPlates() end)
    if not ok2 or plates == nil then return end
    local list = {}
    if type(plates) == "table" then list = plates else pcall(function() plates:ForEach(function(_, e) list[#list + 1] = e:get() end) end) end
    for _, p in ipairs(list) do
        if not tostring(p):find("^UObject") then pcall(function() p = p:get() end) end
        if C.valid(p) then
            log("スロットの卓上番号札を取り除きました")
            p:K2_DestroyActor()
        end
    end
end

-- ---------- 見た目 ----------
local function setupVisual(m)
    local a = m.actor
    local body = catalog.load(BODY)
    if not body then return false end
    -- 元のカウンターのメッシュ(MeshComponent)は隠すだけで動かさない。座る位置などの目印がこの部品の子なので、
    -- 動かすと座る位置までずれる
    local counter = a.MeshComponent
    if not C.valid(counter) then return false end
    counter:SetVisibility(false, false)
    counter:SetCollisionEnabled(0)
    -- 筐体は別の部品として置く(当たり判定なし。スツールが座る動作・注視の邪魔をするため)
    local mesh
    for _, c in ipairs(compsOf(a, "StaticMeshComponent")) do
        if meshName(c) == "SM_RamenSlot_Body" and C.key(c) ~= C.key(counter) then mesh = c end
    end
    if not mesh then
        local cls = C.engineCls("StaticMeshComponent")
        local tr = { Translation = C.vec(0, 0, 0), Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Scale3D = C.vec(1, 1, 1) }
        mesh = a:AddComponentByClass(cls, true, tr, false)
        if not C.valid(mesh) then return false end
        mesh:SetStaticMesh(body)
        mesh:K2_AttachToComponent(a.SceneRootComponent, FName("None"), 0, 0, 0, false)
        mesh:K2_SetRelativeLocationAndRotation(BODY_LOC, BODY_ROT, false, {}, false)
    end
    mesh:SetCollisionEnabled(0)
    m.body = mesh
    -- 高レート台: 赤い部分・看板・スツール・ボタンを青系のマテリアルに差し替える
    -- (MI_RS_<スロット名>_High。ue/scripts/create_assets.py の materials_high と合わせる)
    if m.kind == "high" then
        for _, slot in ipairs({ "Red", "Sign", "Seat", "Button" }) do
            local mi = catalog.load("/Game/RamenSlot/Materials/MI_RS_" .. slot .. "_High.MI_RS_" .. slot .. "_High")
            local ok, idx = pcall(function() return mesh:GetMaterialIndex(FName(slot)) end)
            if mi and ok and idx and idx >= 0 then
                local cur = mesh:GetMaterial(idx)
                -- 既に光らせる用の動的マテリアルになっていれば差し替えない(読み直し時)
                if not (C.valid(cur) and C.isA(cur, C.engineCls("MaterialInstanceDynamic"))) then
                    mesh:SetMaterial(idx, mi)
                end
            end
        end
    end
    -- 当たり判定は筐体部分だけを覆う見えない箱(エンジンの立方体)
    local hasCollider = false
    for _, c in ipairs(compsOf(a, "StaticMeshComponent")) do
        local n = c:GetFName():ToString()
        if n == "Chair Mesh" or n == "ChairMesh" then
            c:SetVisibility(false, false)
            c:SetCollisionEnabled(0)
        end
        if meshName(c) == "Cube" then hasCollider = true end
    end
    if not hasCollider then
        local cube = catalog.load("/Engine/BasicShapes/Cube.Cube")
        local cls = C.engineCls("StaticMeshComponent")
        local tr = { Translation = C.vec(0, 0, 0), Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Scale3D = C.vec(1, 1, 1) }
        local c = cube and a:AddComponentByClass(cls, true, tr, false)
        if C.valid(c) then
            c:SetStaticMesh(cube)
            c:K2_AttachToComponent(a.SceneRootComponent, FName("None"), 0, 0, 0, false)
            -- モデルの筐体(X -6〜60、Y ±30、Z 0〜180)を座席アクターの座標へ: (x, y) → (y, -x + 3)
            c:K2_SetRelativeLocationAndRotation(C.vec(0, -24, 90), { Pitch = 0, Yaw = 0, Roll = 0 }, false, {}, false)
            c:SetRelativeScale3D(C.vec(0.60, 0.66, 1.80))
            c:SetHiddenInGame(true, false)
            c:SetCollisionEnabled(3)
        end
    end
    -- お客さん用の料理の置き場(CustomerSideSurface。元はカウンターの客側)を、スロットの操作棚の上へ移す。
    -- お客さんは座らせないが、MOD を入れる前から座っていたお客さんに料理を出せるようにするため
    for _, c in ipairs(compsOf(a, "MenPlaceableSurfaceComponent")) do
        if c:GetFName():ToString() == "CustomerSideSurface" then
            c:K2_SetRelativeLocation(C.vec(0, -6, 92), false, {}, false)
            c:SetBoxExtent(C.vec(24, 7, 4), true)
        end
    end
    -- 座るときに見る範囲(PlayerSeatFocus)をスツールの位置(アクター座標 (0, 45))へ。
    -- この部品は椅子(アクター座標 (0, 65)、Yaw 180)に付いているので、椅子から見て (0, 20)
    for _, c in ipairs(compsOf(a, "MenSeatFocusComponent")) do
        c:K2_SetRelativeLocation(C.vec(0, 20, 33), false, {}, false)
    end
    -- リール(既にあれば使い回す)
    m.reels = {}
    for _, c in ipairs(compsOf(a, "StaticMeshComponent")) do
        local n = meshName(c)
        for i = 1, 3 do
            if n == "SM_RamenSlot_Reel_" .. ({ "L", "C", "R" })[i] then m.reels[i] = c end
        end
    end
    for i = 1, 3 do
        if not m.reels[i] then
            local reelMesh = catalog.load(REEL[i])
            if not reelMesh then return false end
            local cls = C.engineCls("StaticMeshComponent")
            local tr = { Translation = C.vec(0, 0, 0), Rotation = { X = 0, Y = 0, Z = 0, W = 1 }, Scale3D = C.vec(1, 1, 1) }
            local c = a:AddComponentByClass(cls, true, tr, false)
            if not C.valid(c) then return false end
            c:SetStaticMesh(reelMesh)
            c:SetCollisionEnabled(0)
            -- 0 = KeepRelative
            c:K2_AttachToComponent(mesh, FName("None"), 0, 0, 0, false)
            local p = REEL_POS[i]
            c:K2_SetRelativeLocationAndRotation(C.vec(p[1], p[2], p[3]), { Pitch = 0, Yaw = 0, Roll = 0 }, false, {}, false)
            m.reels[i] = c
        end
    end
    -- 看板を光らせるための動的マテリアル
    -- 当たりで光らせる部分(看板・正面の赤い板・ライン)の動的マテリアル
    m.lights = m.lights or {}
    for slot, base in pairs(LIGHT_BASE) do
        if not C.valid(m.lights[slot]) then
            local ok, idx = pcall(function() return mesh:GetMaterialIndex(FName(slot)) end)
            if ok and idx and idx >= 0 then
                local ok2, dm = pcall(function() return mesh:CreateDynamicMaterialInstance(idx, nil, FName("None")) end)
                if ok2 and C.valid(dm) then m.lights[slot] = dm end
            end
        end
    end
    removePlates(a)
    m.angles = m.angles or { 0, 0, 0 }
    for i = 1, 3 do m.reels[i]:K2_SetRelativeRotation({ Pitch = m.angles[i], Yaw = 0, Roll = 0 }, false, {}, false) end
    return true
end

local function setReel(m, i, deg)
    m.angles[i] = deg % 360
    local c = m.reels[i]
    if C.valid(c) then
        c:K2_SetRelativeRotation({ Pitch = m.angles[i], Yaw = 0, Roll = 0 }, false, {}, false)
    end
end

-- 光らせる: on = true で LIGHT_WIN の明るさ、false で通常
local function setLights(m, on)
    for slot, dm in pairs(m.lights or {}) do
        if C.valid(dm) then
            local v = on and LIGHT_WIN[slot] or LIGHT_BASE[slot]
            pcall(function() dm:SetScalarParameterValue(FName("Emissive"), v) end)
        end
    end
end

-- ---------- 効果音(ゲーム内の Wwise イベントを筐体の位置で鳴らす) ----------
local soundCache = {}
local function playSound(m, path)
    if not path or path == "" then return end
    local ev = soundCache[path]
    if not C.valid(ev) then
        ev = catalog.load(path)
        soundCache[path] = ev
        if not ev then
            log("効果音が読み込めません: " .. path)
            soundCache[path] = false
            return
        end
    end
    if ev == false then return end
    local ak = C.static("/Script/AkAudio.Default__AkGameplayStatics")
    local loc = m.actor:K2_GetActorLocation()
    pcall(function() ak:PostEventAtLocation(ev, C.vec(loc.X, loc.Y, loc.Z + 110), { Pitch = 0, Yaw = 0, Roll = 0 }, m.actor) end)
end

-- ---------- 時刻・お金・座っている人 ----------
local function gameState()
    local gs = FindFirstOf("MenGameState")
    if C.valid(gs) then return gs end
    return nil
end

local function isHost(gs)
    local ok, r = pcall(function() return gs:HasAuthority() end)
    return ok and r == true
end

-- 全員で共有しているサーバー時刻(秒)。ゲストでもホストの時刻の推定値になる
local function serverTime(gs)
    local ok, t = pcall(function() return gs:GetServerWorldTimeSeconds() end)
    if ok and type(t) == "number" then return t end
    return nil
end

local function playerPawnClass() return C.cls("MenPlayerCharacter") end

-- この台に誰か(プレイヤー)が座っているか。座席の利用状態(SeatedIdle)と、席の占有者の両方を見る
-- (ゲストの画面では他人の座席利用状態が届かない場合に備えて、席側の占有者でも判定する)
local function seated(m)
    for _, su in ipairs(C.findAll("MenPlayerSeatUseComponent")) do
        local ok, seat = pcall(function() return su:GetActiveSeatActor() end)
        if ok and C.valid(seat) and C.key(seat) == m.key then
            local ok2, ph = pcall(function() return su:GetSeatUsePhase() end)
            if ok2 and ph == SEATED_IDLE then return true, "seatuse" end
        end
    end
    local ok, occ = pcall(function() return m.actor:GetOccupyingActor() end)
    if ok and C.valid(occ) and C.isA(occ, playerPawnClass()) then return true, "occupant" end
    return false, "none"
end

-- ---------- お客さん(NPC)がスロットで遊ぶ ----------
-- スロットに座ったお客さんはラーメンの注文を忘れてスロットを回し(掛け金は店の収益、当たりの配当は店が払う)、
-- ゲーム内で customer_stay_min_hours〜customer_stay_max_hours 時間たつと、ゲームの退店処理で帰る(ホストのみ)。
local WAITING_AT_SEAT = 7 -- EMenCustomerState::WaitingAtSeat

-- この台に座って待っているお客さん(プレイヤーではない)。いなければ nil
local function customerAt(m)
    local ok, occ = pcall(function() return m.actor:GetOccupyingActor() end)
    if not (ok and C.valid(occ)) then return nil end
    if not C.isA(occ, C.cls("MenCustomerCharacter")) then return nil end
    -- ボスは対象外: 注文を忘れず、スロットも回さない。操作棚の上(料理の置き場)に料理を出せば、
    -- ゲーム本来の流れで食べて帰る
    if C.isA(occ, C.cls("MenBossCustomerCharacter")) then return nil end
    local ok2, st = pcall(function() return occ.CustomerState end)
    if ok2 and st == WAITING_AT_SEAT then return occ end
    return nil
end

-- ゲーム内の通算秒(日をまたいでも増え続けるように日数も足す)
local function gameSeconds(gs)
    local ok, snap = pcall(function() return gs:GetGameClockSnapshot() end)
    if not (ok and snap) then return nil end
    local ok2, v = pcall(function()
        if not snap.bHasValidClock then return nil end
        local abs = snap.AbsoluteSeconds
        if abs < 86400 then abs = abs + snap.DayNumber * 86400 end
        return abs
    end)
    if ok2 then return v end
    return nil
end

-- お客さんの注文票を取り消す(注文を忘れてスロットに夢中、という扱い)
local function forgetOrder(c)
    local ok, reg = pcall(function() return c:IsCustomerOrderTicketRegistered() end)
    if not (ok and reg) then return end
    local dir = FindFirstOf("MenCustomerDirectorActor")
    if C.valid(dir) then
        pcall(function() dir:RemoveCustomerOrder(c, 2) end) -- 2 = Cancelled
    end
end

-- ホスト: 座っているお客さんの見張り(注文票の取り消し、滞在時間が過ぎたら帰す)
local function watchCustomer(m, gs)
    local c = customerAt(m)
    if not c then
        m.cust = nil
        return
    end
    local key = C.key(c)
    local now = gameSeconds(gs)
    if not m.cust or m.cust.key ~= key then
        local hours = cfg.customer_stay_min_hours + math.random() * (cfg.customer_stay_max_hours - cfg.customer_stay_min_hours)
        m.cust = { key = key, since = now, stay = hours * 3600, leaving = false }
        log(string.format("お客さんがスロットに座りました: %s(%s、ゲーム内 %.1f 時間で帰ります)",
            c:GetFName():ToString(), m.actor:GetFName():ToString(), hours))
    end
    forgetOrder(c)
    if m.cust.since == nil then m.cust.since = now end
    if not m.cust.leaving and now and m.cust.since and now - m.cust.since >= m.cust.stay then
        m.cust.leaving = true
        log(string.format("お客さんがスロットをやめて帰ります: %s", c:GetFName():ToString()))
        pcall(function() c:StartOutsideDespawnRoute(2) end) -- 2 = Other(ゲームの退店処理)
    end
end

-- ---------- 決定論的な抽選(ホストが判定し、ゲストは同じ計算で演出だけを再生する) ----------
-- 乱数の種 = 台の位置 + 回転の番号(slotlogic.seedFromLocation / slotlogic.rng)
local function machineSeed(m)
    if m.seed then return m.seed end
    local l = m.actor:K2_GetActorLocation()
    m.seed = logic.seedFromLocation(l.X, l.Y, l.Z)
    return m.seed
end

local function rngFor(m, index) return logic.rng(machineSeed(m), index) end

-- ---------- 回転 ----------
local function scale() return cfg.spin_seconds / 5.0 end


local function beginSpin(m, index, t0, confirmed, payer)
    local rnd = rngFor(m, index)
    local sym, payout = logic.draw(cfg, rnd, m.kind)
    local stops = logic.stops(sym, rnd)
    local l = m.actor:K2_GetActorLocation()
    dbg(m, "begin idx=%d t0=%.2f kind=%s seed=%d loc=(%.2f,%.2f,%.2f) sym=%s stops=%d,%d,%d confirmed=%s",
        index, t0, tostring(m.kind), machineSeed(m), l.X, l.Y, l.Z, tostring(sym), stops[1], stops[2], stops[3], tostring(confirmed))
    m.spin = { index = index, t0 = t0, sym = sym, payout = payout, stops = stops, payer = payer or "player",
        paid = false, stopped = {}, confirmed = confirmed, startAngles = { m.angles[1], m.angles[2], m.angles[3] } }
    m.spinCount = (m.spinCount or 0) + 1
    playSound(m, cfg.sound_start)
end

local function updateSpin(m, gs, host, t)
    local s = m.spin
    local e = t - s.t0
    local k = scale()
    for i = 1, 3 do
        local tstop = STOP_AT[i] * k
        local target = s.stops[i] * 30
        if e < tstop then
            -- 止まる時刻にちょうど target になるよう、逆算した角度で回す(途切れずに止まる)
            setReel(m, i, target - SPIN_SPEED * (tstop - e))
        else
            setReel(m, i, target)
            if not s.stopped[i] then
                s.stopped[i] = true
                playSound(m, cfg.sound_stop)
            end
        end
    end
    if not s.paid and e >= PAYOUT_AT * k then
        s.paid = true
        if s.payout > 0 then
            -- プレイヤーの当たりは店の資金に入り、お客さんの当たりは店の資金から払う
            if host then gs:ApplyMoneyDelta(s.payer == "customer" and -s.payout or s.payout) end
            -- 光る時間は当たりの大きさで変える(次の回転が始まっても続く)
            m.winUntil = t + ((s.sym == "S7" and 4.0) or (s.sym == "SB" and 2.5) or 1.5)
            playSound(m, cfg.sound_win)
            if s.sym == "S7" then playSound(m, cfg.sound_win_777) end
        end
        if cfg.log_spins == 1 and host then
            local a = logic.symbolAt(1, s.stops[1])
            local b = logic.symbolAt(2, s.stops[2])
            local c = logic.symbolAt(3, s.stops[3])
            local shop = s.payout - betOf(m)
            if s.payer == "customer" then shop = -shop end
            log(string.format("#%d %s %s %s %s → %s 店の資金 %+d ドル(残高 %.0f)", m.spinCount,
                s.payer == "customer" and "[お客さん]" or "[プレイヤー]", logic.NAMES[a], logic.NAMES[b], logic.NAMES[c],
                s.payout > 0 and logic.NAMES[s.sym] or "ハズレ", shop, gs.Money))
        end
    end
    return e >= cfg.spin_seconds
end

-- ゲスト: 残高の動きを見張り、ホストが回したことを見つける。
--   ちょうど掛け金ぶん減った = プレイヤーの台、ちょうど掛け金ぶん増えた = お客さんの台
-- 見つけたものの一覧 { t, amount, payer } を返す
local function watchMoney(gs, t)
    local money = gs.Money
    local drops = {}
    if M.lastMoney then
        local drop = M.lastMoney - money
        if math.abs(drop) > 0.0001 then dbg(nil, "money t=%.2f %.2f -> %.2f (差 %.2f)", t, M.lastMoney, money, -drop) end
        for _, bet in ipairs({ cfg.bet, cfg.high_bet }) do
            if math.abs(drop - bet) < 0.001 then
                drops[#drops + 1] = { t = t, amount = bet, payer = "player" }
                break
            elseif math.abs(drop + bet) < 0.001 then
                drops[#drops + 1] = { t = t, amount = bet, payer = "customer" }
                break
            end
        end
    end
    M.lastMoney = money
    return drops
end

-- ゲスト: 引き落としがどの台のものかを決めて、その台を回す。
-- 候補 = 掛け金が同じ・回転中でない台のうち、座っている人がいる台(見えなければ、その掛け金の台が 1 台だけならそれ)
local function guestStartFromDrop(d, gs)
    local P = cfg.spin_seconds
    local candidates, sameBet = {}, {}
    for _, m in pairs(machines) do
        -- 回転中の台も候補にする(同期の遅れのばらつきで、次の引き落としが前の回転の途中で届くことがある)
        if m.ready and math.abs(betOf(m) - d.amount) < 0.001 then
            sameBet[#sameBet + 1] = m
            local who = (d.payer == "customer") and (customerAt(m) ~= nil) or (d.payer ~= "customer" and seated(m))
            if who then candidates[#candidates + 1] = m end
        end
    end
    if #candidates == 0 and #sameBet == 1 then candidates = sameBet end
    if #candidates == 0 then
        dbg(nil, "drop t=%.2f amount=%.0f: 対応する台が見つからない(座っている台 0、同じ掛け金の台 %d)", d.t, d.amount, #sameBet)
        return
    end
    table.sort(candidates, function(a, b) return tostring(a.key) < tostring(b.key) end)
    local m = candidates[1]
    if m.spin then
        -- 前の回転は結果まで一気に進める(リールを止め、当たりなら音と光も出す)
        dbg(m, "前の回転 idx=%d を結果まで進める", m.spin.index)
        updateSpin(m, gs, false, m.spin.t0 + cfg.spin_seconds)
        m.spin = nil
    end
    local index = logic.guestIndex(d.t, P)
    m.lastIndex = index
    dbg(m, "drop t=%.2f → 回転 idx=%d を開始(候補 %d 台)", d.t, index, #candidates)
    beginSpin(m, index, d.t, true, d.payer)
end

local function play(m, gs, host, t)
    local P = cfg.spin_seconds
    local index = math.floor(t / P)
    local boundary = index * P
    -- 進行中の回転(ゲストは、引き落としを見た時刻から再生する)
    if m.spin then
        if updateSpin(m, gs, host, t) then m.spin = nil end
    end
    if not host then return end
    -- ここからホストだけ: 5 秒の区切りで、座っている人がいれば掛け金を引いて回す
    if m.spin then return end
    if m.lastIndex == nil then m.lastIndex = index; return end
    if index > m.lastIndex then
        m.lastIndex = index
        local st, why = seated(m)
        local cust = (not st) and customerAt(m) or nil
        dbg(m, "boundary idx=%d t=%.2f seated=%s(%s) customer=%s money=%.2f", index, t, tostring(st), why,
            tostring(cust ~= nil), gs.Money)
        if st then
            if gs.Money < betOf(m) then
                if not m.warnedMoney then
                    log(string.format("残高が足りないので回しません(残高 %.0f ドル)", gs.Money))
                    m.warnedMoney = true
                end
                return
            end
            m.warnedMoney = false
            gs:ApplyMoneyDelta(-betOf(m))
            beginSpin(m, index, boundary, true, "player")
        elseif cust and cfg.customers_play == 1 and not (m.cust and m.cust.leaving) then
            -- お客さんの掛け金は店の収益
            gs:ApplyMoneyDelta(betOf(m))
            beginSpin(m, index, boundary, true, "customer")
        end
    end
end

local function tick()
    local gs = gameState()
    if not gs then return end
    local host = isHost(gs)
    M.isHostCached = host
    local t = serverTime(gs)
    if not t then return end
    local drops = {}
    if not host then drops = watchMoney(gs, t) end
    local seen = {}
    for _, a in ipairs(C.findAll("MenCounterSeatActor")) do
        local kind = kindOf(a)
        if kind then
            local key = C.key(a)
            seen[key] = true
            local m = machines[key]
            if not m then
                m = { actor = a, key = key, kind = kind }
                machines[key] = m
            end
            m.actor = a
            -- スロットに座ったお客さんの見張り(ホストのみ、0.5 秒ごと)
            if host and cfg.customers_play == 1 and t - (m.custCheck or 0) > 0.5 then
                m.custCheck = t
                local okC, eC = pcall(watchCustomer, m, gs)
                if not okC and not m.custError then
                    m.custError = true
                    log("お客さんの処理でエラー: " .. tostring(eC))
                end
            end
            if not m.ready then
                local ok, r = pcall(setupVisual, m)
                if ok and r then
                    m.ready = true
                    log("スロットを準備しました: " .. a:GetFName():ToString())
                elseif not ok and not m.warned then
                    log("スロットの準備に失敗: " .. tostring(r))
                    m.warned = true
                end
            end
            if m.ready then
                -- 番号札は設置の少し後に置かれることがあるので、ときどき確認する(ホストのみ)
                if host and t - (m.plateCheck or 0) > 1.0 then
                    m.plateCheck = t
                    removePlates(a)
                end

                -- 当たりの間は看板・正面の板・ラインを点滅
                if m.winUntil then
                    if t < m.winUntil then
                        setLights(m, math.floor(t * 8) % 2 == 0)
                    else
                        setLights(m, false)
                        m.winUntil = nil
                    end
                end
                local ok, e = pcall(play, m, gs, host, t)
                if not ok and not m.playError then
                    m.playError = true
                    log("回転の処理でエラー: " .. tostring(e))
                end
            end
        end
    end
    for k in pairs(machines) do
        if not seen[k] then machines[k] = nil end
    end
    for _, d in ipairs(drops) do
        local ok, e = pcall(guestStartFromDrop, d, gs)
        if not ok then log("回転の開始でエラー: " .. tostring(e)) end
    end
end

function M.start(c, l)
    cfg, log = c, l
    M.betDrops = {}
    -- 別スレッド(LoopAsync)から ExecuteInGameThread を毎回呼ぶ方式は、長時間で UE4SS の Lua が壊れて
    -- 落ちることがあったので、ゲームスレッドだけで繰り返す LoopInGameThreadWithDelay を使う
    M.handle = LoopInGameThreadWithDelay(33, function()
        local ok, e = pcall(tick)
        if not ok and not M.tickErrorLogged then
            M.tickErrorLogged = true
            log("tick でエラー: " .. tostring(e))
        end
    end)
end

return M
