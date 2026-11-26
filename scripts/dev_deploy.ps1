# 開発用: mod\RamenSlot をゲームの UE4SS Mods フォルダへコピーする(dev フォルダ付き = 開発用コマンド受付が有効)
#   -Pak を付けると ue\build\paks の pak も ~mods へコピーする
param(
    [string]$GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Japanese Ramen Simulator",
    [switch]$NoDev,
    [switch]$Pak
)
$ErrorActionPreference = "Stop"
$src = Join-Path $PSScriptRoot "..\mod\RamenSlot"
$mods = Join-Path $GameDir "RealRamenSimulator\Binaries\Win64\ue4ss\Mods"
if (-not (Test-Path $mods)) { throw "UE4SS の Mods フォルダがありません: $mods" }
$dst = Join-Path $mods "RamenSlot"
New-Item -ItemType Directory -Force (Join-Path $dst "Scripts") | Out-Null
Copy-Item (Join-Path $src "Scripts\*.lua") (Join-Path $dst "Scripts") -Force
if (Test-Path (Join-Path $src "config.txt")) { Copy-Item (Join-Path $src "config.txt") $dst -Force }
Set-Content -Path (Join-Path $dst "enabled.txt") -Value "" -Encoding ascii
# C++ 部分(RamenSlotNative)。同じ名前の MOD フォルダの dlls\main.dll に置く
$dll = Join-Path $PSScriptRoot "..\build_native\Game__Shipping__Win64\main.dll"
if (Test-Path $dll) {
    New-Item -ItemType Directory -Force (Join-Path $dst "dlls") | Out-Null
    Copy-Item $dll (Join-Path $dst "dlls\main.dll") -Force
} else {
    Write-Warning "C++ 部分がまだビルドされていません: $dll"
}
$dev = Join-Path $dst "dev"
if ($NoDev) {
    if (Test-Path $dev) { Remove-Item -Recurse -Force $dev }
} else {
    New-Item -ItemType Directory -Force $dev | Out-Null
    Set-Content -Path (Join-Path $dev "enabled") -Value "" -Encoding ascii
}
if ($Pak) {
    $pakSrc = Join-Path $PSScriptRoot "..\ue\build\paks"
    $pakDst = Join-Path $GameDir "RealRamenSimulator\Content\Paks\~mods"
    New-Item -ItemType Directory -Force $pakDst | Out-Null
    Copy-Item (Join-Path $pakSrc "RamenSlot_P.*") $pakDst -Force
    Write-Host "pak -> $pakDst"
}
Write-Host "deployed -> $dst"
