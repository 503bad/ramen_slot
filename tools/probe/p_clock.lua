-- ゲーム内時計: GetGameClockSnapshot の値と、サーバー時刻(実時間)との比
local gs = FindFirstOf("MenGameState")
local snap = gs:GetGameClockSnapshot()
local t = gs:GetServerWorldTimeSeconds()
out(string.format("day=%d %02d:%02d:%02d abs=%d running=%s valid=%s progress=%.3f server=%.2f",
    snap.DayNumber, snap.Hour24, snap.Minute, snap.Second, snap.AbsoluteSeconds, tostring(snap.bIsRunning),
    tostring(snap.bHasValidClock), snap.BusinessProgress, t))
if _G.RS_CLOCK_PREV then
    local p = _G.RS_CLOCK_PREV
    local dg, dr = snap.AbsoluteSeconds - p.abs, t - p.t
    out(string.format("ゲーム内 %d 秒 / 実時間 %.1f 秒 = 倍率 %.1f", dg, dr, dr > 0 and dg / dr or 0))
end
_G.RS_CLOCK_PREV = { abs = snap.AbsoluteSeconds, t = t }
