# スロットのアセットの pak(RamenSlot_P.pak / .utoc / .ucas)を作る。開発者用。UTF-8(BOM 付き)で保存すること。
#
#   powershell -ExecutionPolicy Bypass -File ue\scripts\build_pak.ps1 [-EngineDir "C:\Program Files\Epic Games\UE_5.7"] [-SkipCook]
#
# 0. tools\model の Python でモデル(OBJ)とテクスチャ(PNG)を ue\source に生成
# 1. エディタの Python でアセットを生成(ue\scripts\create_assets.py)
# 2. BuildCookRun でクック(シェーダーはマテリアル内に持たせる設定。ue\RamenSlotContent\Config)
# 3. クック結果のうち /Game/RamenSlot の分だけで IoStore コンテナを作る
#    (UAT が作るコンテナにはエンジンの既定アセットも入り、ゲーム側の同名アセットを上書きしてしまうため使わない)
#    ゲームでは /Game が RealRamenSimulator/Content に割り当てられているので、格納先の名前もそれに合わせる
# 出力: ue\build\paks\

[CmdletBinding()]
param(
    [string]$EngineDir = 'C:\Program Files\Epic Games\UE_5.7',
    [switch]$SkipCook
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Project = Join-Path $Root 'ue\RamenSlotContent\RamenSlotContent.uproject'
$Editor = Join-Path $EngineDir 'Engine\Binaries\Win64\UnrealEditor-Cmd.exe'
$Uat = Join-Path $EngineDir 'Engine\Build\BatchFiles\RunUAT.bat'
$UnrealPak = Join-Path $EngineDir 'Engine\Binaries\Win64\UnrealPak.exe'
$Cooked = Join-Path $Root 'ue\RamenSlotContent\Saved\Cooked\Windows'
$Meta = Join-Path $Cooked 'RamenSlotContent\Metadata'
$Work = Join-Path $Root 'ue\build\work'
$Out = Join-Path $Root 'ue\build\paks'
$ContainerName = 'RamenSlot_P'

foreach ($p in @($Editor, $Uat, $UnrealPak)) { if (-not (Test-Path -LiteralPath $p)) { throw "見つかりません: $p" } }

if (-not $SkipCook) {
    Write-Host '== モデルとテクスチャを生成'
    & python (Join-Path $Root 'tools\model\build_model.py')
    if ($LASTEXITCODE -ne 0) { throw "モデルの生成に失敗しました" }
    & python (Join-Path $Root 'tools\model\textures.py')
    if ($LASTEXITCODE -ne 0) { throw "テクスチャの生成に失敗しました" }

    Write-Host '== アセットを生成'
    & $Editor $Project -run=pythonscript -script="$(Join-Path $Root 'ue\scripts\create_assets.py')" -unattended -nop4 -nosplash -NoSound -stdout *> (Join-Path $Root 'ue\create.log')
    if ($LASTEXITCODE -ne 0) { throw "アセットの生成に失敗しました(ue\create.log)" }

    Write-Host '== クック(初回はシェーダーのコンパイルで時間がかかる)'
    & $Uat BuildCookRun -project="$Project" -noP4 -platform=Win64 -clientconfig=Shipping -cook -stage -pak -iostore -skipbuild -nocompileeditor -unattended -utf8output -stagingdirectory="$(Join-Path $Root 'ue\build\staged')" *> (Join-Path $Root 'ue\cook.log')
    if ($LASTEXITCODE -ne 0) { throw "クックに失敗しました(ue\cook.log)" }
}

Write-Host '== RamenSlot だけのコンテナを作成'
if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
if (Test-Path -LiteralPath $Out) { Remove-Item -LiteralPath $Out -Recurse -Force }
New-Item -ItemType Directory -Path $Work, $Out | Out-Null

$cookedRoot = Join-Path $Cooked 'RamenSlotContent\Content\RamenSlot'
$assets = @(Get-ChildItem -LiteralPath $cookedRoot -Recurse -File | Where-Object { $_.Extension -in '.uasset', '.ubulk', '.uexp' })
if ($assets.Count -eq 0) { throw 'クック済みのアセットがありません' }
$list = Join-Path $Work 'iostore_list.txt'
$lines = foreach ($a in $assets) {
    $rel = $a.FullName.Substring($cookedRoot.Length + 1).Replace('\', '/')
    '"{0}" "../../../RealRamenSimulator/Content/RamenSlot/{1}" -compress' -f $a.FullName, $rel
}
[System.IO.File]::WriteAllLines($list, [string[]]$lines)

$commands = Join-Path $Work 'iostore_commands.txt'
[System.IO.File]::WriteAllText($commands, ('-Output="{0}" -ContainerName={1} -ResponseFile="{2}"' -f (Join-Path $Out "$ContainerName.utoc"), $ContainerName, $list))

& $UnrealPak $Project -CreateGlobalContainer="$(Join-Path $Work 'global.utoc')" -PackageStoreManifest="$(Join-Path $Meta 'packagestore.manifest')" `
    -CookedDirectory="$Cooked" -Commands="$commands" -ScriptObjects="$(Join-Path $Meta 'scriptobjects.bin')" `
    -compressionformats=Oodle -compresslevel=4 -compressmethod=Kraken -WriteBackMetadataToAssetRegistry=Disabled -platform=Windows -unattended *> (Join-Path $Work 'unrealpak_iostore.log')
if ($LASTEXITCODE -ne 0) { throw "IoStore コンテナの作成に失敗しました($Work\unrealpak_iostore.log)" }

# IoStore コンテナは同名の .pak と組で読み込まれる。.pak には説明のテキストと、アイテム ID の
# ゲームプレイタグを登録する ini(Config/Tags。ゲームはここを起動時に読む)を入れる
$readme = Join-Path $Work 'RamenSlot_README.txt'
[System.IO.File]::WriteAllText($readme, "Ramen Slot MOD assets (/Game/RamenSlot). unofficial mod`r`n")
$tagIni = Join-Path $Root 'ue\RamenSlotTags.ini'
$pakList = Join-Path $Work 'pak_list.txt'
[System.IO.File]::WriteAllLines($pakList, [string[]]@(
    ('"{0}" "../../../RealRamenSimulator/Content/RamenSlot/RamenSlot_README.txt"' -f $readme),
    ('"{0}" "../../../RealRamenSimulator/Config/Tags/RamenSlotTags.ini"' -f $tagIni)))
& $UnrealPak (Join-Path $Out "$ContainerName.pak") -create="$pakList" -platform=Windows -unattended *> (Join-Path $Work 'unrealpak_pak.log')
if ($LASTEXITCODE -ne 0) { throw ".pak の作成に失敗しました($Work\unrealpak_pak.log)" }

Get-ChildItem -LiteralPath $Out | ForEach-Object { Write-Host ("  {0}  {1:N0} bytes" -f $_.Name, $_.Length) }
Write-Host "作成しました: $Out"
