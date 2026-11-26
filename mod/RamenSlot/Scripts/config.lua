-- 設定: Mods\RamenSlot\config.txt(key = value)を読む。無い項目は既定値。

local M = {}

M.defaults = {
    -- ストアでの名前・値段・解放レベル
    display_name = "スロット",
    price = 300,
    unlock_level = 1,
    -- 1 回転の掛け金と、1 回転の長さ(秒)
    bet = 10,
    spin_seconds = 5.0,
    -- 役の確率(0〜1)と配当(ドル)
    prob_777 = 1 / 480,
    payout_777 = 3000,
    prob_bell = 1 / 90,
    payout_bell = 500,
    prob_plum = 1 / 30,
    payout_plum = 100,
    prob_bowl = 1 / 15,
    payout_bowl = 50,
    -- 高レート台: 通常台と比べた確率の倍率・配当の倍率、ストアでの名前・値段・解放レベル・掛け金
    high_display_name = "スロット(高レート)",
    high_price = 500,
    high_unlock_level = 1,
    high_bet = 10,
    high_prob_scale = 1 / 4,
    high_payout_scale = 3,
    -- 効果音(ゲーム内の Wwise イベントのパス)。空にすると鳴らさない
    sound_start = "/Game/WwiseAudio/Events/02_Customer/Customer_Mov_Machinebutton.Customer_Mov_Machinebutton",
    sound_stop = "/Game/WwiseAudio/Events/05_Facility/OneShot/Facil_OneShot_WoodTag.Facil_OneShot_WoodTag",
    sound_win = "/Game/WwiseAudio/Events/05_Facility/OneShot/Facil_OneShot_GambleWin.Facil_OneShot_GambleWin",
    sound_win_777 = "/Game/WwiseAudio/Events/00_Core/UI/Core_UI_MissionClear.Core_UI_MissionClear",
    log_spins = 1,
    -- 1 = スロットに座ったお客さん(NPC)が、注文を忘れてスロットを回す(掛け金は店の収益、当たりは店が払う)
    customers_play = 1,
    -- お客さんがスロットで遊ぶ時間(ゲーム内の時間。この間でランダム)
    customer_stay_min_hours = 2,
    customer_stay_max_hours = 4,
    -- 1 = マルチプレイの同期の診断ログを UE4SS.log に書く
    debug_sync = 0,
}

local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

function M.load(path, log)
    local cfg = {}
    for k, v in pairs(M.defaults) do cfg[k] = v end
    local f = io.open(path, "r")
    if not f then
        log("config.txt が無いので既定値を使います")
        return cfg
    end
    for line in f:lines() do
        line = line:gsub("^\239\187\191", "")
        if not line:match("^%s*[;#]") then
            local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
            if k and M.defaults[k] ~= nil then
                if type(M.defaults[k]) == "number" then
                    local n = tonumber(v)
                    local a, b = v:match("^%s*([%d%.]+)%s*/%s*([%d%.]+)%s*$")
                    if not n and a and tonumber(b) and tonumber(b) ~= 0 then n = tonumber(a) / tonumber(b) end
                    if n then cfg[k] = n else log("config.txt: 数値ではないので無視します: " .. trim(line)) end
                else
                    cfg[k] = v
                end
            end
        end
    end
    f:close()
    return cfg
end

return M
