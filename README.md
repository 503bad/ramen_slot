# RamenSlot(ラーメン屋のスロット)

Japanese Ramen Simulator(Steam AppID 4968640)の非公式 MOD です。
**用品ストアに「スロット」**(椅子付きのスロット筐体)が並び、店内に設置して遊べます。
赤い**通常台**と、青い**高レート台**(当たりにくい代わりに配当が 3 倍)の 2 種類があります。

- 用品ストアで購入(通常台 300 ドル / 高レート台 500 ドル)→ 届いた箱から、ほかの設備と同じように設置します。
- スツールに座ると自動でリールが回ります。1 回転 10 ドル、約 5 秒。座っている間はずっと回り続けます。
- 掛け金と配当は**お店の残高**から出し入れします。残高が 10 ドル未満になると止まります(座ったまま)。
- 回し始めに 10 ドルを引いて抽選し、リールが止まって図柄が揃った時点で配当を足します。

| 図柄(3 つ揃い) | 通常台の配当 | 通常台の確率 | 高レート台の配当 | 高レート台の確率 |
|---|---|---|---|---|
| 7 | 3000 ドル | 1/480 | 9000 ドル | 1/1920 |
| ベル | 500 ドル | 1/90 | 1500 ドル | 1/360 |
| プラム | 100 ドル | 1/30 | 300 ドル | 1/120 |
| どんぶり | 50 ドル | 1/15 | 150 ドル | 1/60 |

**お客さんもスロットで遊びます。** スロットに座ったお客さんはラーメンの注文を忘れて(注文票は取り消されます)
スロットを回し、ゲーム内で 2〜4 時間たつと帰ります(ボスは例外で、注文を忘れません。スロットの操作棚の上に
料理を置いて出すと、食べて帰ります)。お客さんの掛け金 10 ドルは店の収益になり、
お客さんが当たると配当は**店の資金から支払われます**(資金が足りなくても支払います)。

値段・掛け金・確率・配当は `config.txt` で変えられます。初期設定の払い戻し率(10 ドルあたりの平均の戻り)は、
通常台が約 185%、高レート台が約 138% です(どちらも遊ぶほど残高が増える設定)。

## インストール

動作環境: Windows 10 / 11、Steam 版の Japanese Ramen Simulator。

1. 配布物の zip を任意のフォルダに展開します。
2. ゲームを終了した状態で **`install.bat`** をダブルクリックし、表示される内容を確認して `y` を入力します。
   - ゲームのインストール先は自動で検出します。
   - MOD をゲームに読み込ませる土台(UE4SS)も同梱しています。既に他の MOD(Ramen VRM MOD・RamenRanbu など)で
     入っている場合はそれを使い、上書きしません。
   - スロットの見た目(モデル・テクスチャ)は `RealRamenSimulator\Content\Paks\~mods\RamenSlot_P.*` に置かれます。
3. ゲームを起動し、用品ストアを開くと「スロット」が並んでいます。

アンインストールは `uninstall.bat` です(ゲームを終了してから実行)。インストール時に置いたファイルだけを削除します。

## マルチプレイ

- **全員がこの MOD を入れている**必要があります(ストアの品目・スロットの見た目・アイテムの ID は各自の MOD が追加するため)。
- 抽選とお金の出し入れはホストの MOD だけが行います(5 秒ごと、座っている人がいれば掛け金を引いて回す)。
- ゲストの MOD は、残高がちょうど掛け金ぶん減ったのを合図に、ホストと同じ計算で同じ出目を求め、
  リールの回転・音・光を自分の画面で再生します(MOD 同士の通信はしません)。そのため、ゲストの画面では
  残高の同期の遅れぶん(通常 1 秒未満)だけ遅れて回り始めます。
- 座ってから最初の回転まで、最大 5 秒待つことがあります。
- 同じ掛け金の台を複数の人が同時に使っていて、ゲストの画面で誰がどの台に座っているか分からない場合、
  演出がほかの台に出ることがあります(お金はホストの判定どおり)。
- **2 人以上での動作確認はまだ行っていません**(1 人プレイでの確認のみ)。
- 設定(`config.txt`)は、抽選・お金にはホストのものが使われます。演出を合わせるため、全員同じ設定にしてください。

## 設定

`<ゲーム>\RealRamenSimulator\Binaries\Win64\ue4ss\Mods\RamenSlot\config.txt` を編集し、ゲームを再起動します。
再インストールしても書き換えた内容は残ります。

| 項目 | 既定 | 内容 |
|---|---|---|
| `display_name` / `price` / `unlock_level` | スロット / 300 / 1 | ストアでの名前・値段・解放されるお店のレベル |
| `bet` / `spin_seconds` | 10 / 5 | 1 回転の掛け金(ドル)と長さ(秒) |
| `prob_777` / `payout_777` など | 上の表のとおり | 通常台の役ごとの確率(`1/480` のような分数でも可)と配当 |
| `high_display_name` / `high_price` / `high_unlock_level` / `high_bet` | スロット(高レート) / 500 / 1 / 10 | 高レート台の名前・値段・解放レベル・掛け金 |
| `high_prob_scale` / `high_payout_scale` | 1/4 / 3 | 高レート台の、通常台と比べた確率の倍率・配当の倍率 |
| `sound_start` / `sound_stop` / `sound_win` / `sound_win_777` | ゲーム内の効果音 | 回転開始・リール停止・当たり・777 の音。空にすると鳴らさない |
| `customers_play` | 1 | 1 = スロットに座ったお客さんがスロットを回す(掛け金は店の収益、当たりは店が払う) |
| `customer_stay_min_hours` / `customer_stay_max_hours` | 2 / 4 | お客さんがスロットで遊ぶ時間(ゲーム内の時間) |
| `log_spins` | 1 | 1 = 毎回の結果を `ue4ss\UE4SS.log` に書く |
| `debug_sync` | 0 | 1 = マルチプレイの同期の診断ログを `ue4ss\UE4SS.log` に書く(不具合の調査用) |

## 注意

- 非公式 MOD です。ゲームの開発元とは関係ありません。ゲームのアップデートで動かなくなることがあります。
- 設置したスロットはゲームのセーブに残ります。**MOD を外した状態でそのセーブを開くと、スロットは
  アイテム ID が分からない設置物として扱われます**(消えるか、カウンター席に見えるなどの可能性があります)。
  MOD を外す前に、スロットは売却・撤去しておくことをおすすめします。
- お客さんがスロットで遊んで帰ったとき、店の評価(お客さんの満足度など)にどう数えられるかは未確認です。
- UE4SS を他の MOD のインストーラで入れている場合、その MOD をアンインストールすると UE4SS ごと消え、
  この MOD も動かなくなります。そのときはこの MOD の `install.bat` を実行し直してください。

### 手動アンインストール

インストール記録(`%LOCALAPPDATA%\RamenSlot\install_manifest.json`)が無い場合は、次を削除してください。

- `<ゲーム>\RealRamenSimulator\Binaries\Win64\ue4ss\Mods\RamenSlot` フォルダ
- `<ゲーム>\RealRamenSimulator\Content\Paks\~mods\RamenSlot_P.pak` / `.utoc` / `.ucas`

## 開発者向け

```
mod/RamenSlot/            UE4SS の MOD(Lua + C++ の dlls\main.dll)
  Scripts/main.lua          起動
  Scripts/catalog.lua       ストアの品目・設置物のデータテーブルに行を足す
  Scripts/machine.lua       設置したスロットの見た目・回転・抽選・お金・効果音・光
  Scripts/slotlogic.lua     図柄の並び・役・出目の決定
  Scripts/dev.lua           開発用: dev\cmd.lua に書いた Lua をゲーム内で実行(配布物には入れない)
  config.txt
native/                   C++ 部分(RamenSlotNative: データテーブルの行の複製。UE4SS の Lua の AddRow が
                          このゲームでは使えないため)
ue/                       アセットの UE 5.7 プロジェクトと、生成・クック・pak 作成のスクリプト
tools/model/              モデル(OBJ)・テクスチャの生成、プレビュー、面の重なり検査
tools/probe/              開発中にゲームを調べた Lua(dev\cmd.lua 用)
tools/crash/              クラッシュダンプの解析
docs/design/              筐体の三面図と寸法仕様(Codex 作成)
scripts/                  install.bat / uninstall.bat / ramen_slot_setup.ps1 / make_package.ps1 / dev_deploy.ps1
third_party/ue4ss/        同梱する UE4SS(zip は git 管理外)とライセンス
```

ビルドの流れ:

1. アセット: `powershell -ExecutionPolicy Bypass -File ue\scripts\build_pak.ps1`(UE 5.7 が必要)→ `ue\build\paks\`
2. C++ 部分: `cmake -S native -B build_native -G "Visual Studio 18 2026" -A x64` →
   `cmake --build build_native --config Game__Shipping__Win64 --target RamenSlotNative`
   (同梱する UE4SS.dll と同じコミット `cdbc0b66` の RE-UE4SS のソースが必要。既定では
   `..\ramen_vrm_mod\external\RE-UE4SS` を使う。`-DRS_UE4SS_DIR=` で変更可)
3. 配布物: `powershell -ExecutionPolicy Bypass -File scripts\make_package.ps1 -Version 0.1.0`
4. 開発中の配置: `powershell -ExecutionPolicy Bypass -File scripts\dev_deploy.ps1 -Pak`

## ライセンス

同梱している UE4SS(MIT)とそれに組み込まれたライブラリのライセンス文は、配布物の `licenses\` にあります。
