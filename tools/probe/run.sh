#!/bin/sh
# 開発用: Lua ファイルをゲームの dev\cmd.lua に置き、結果(dev\out.txt の追記分)を表示する
# sh tools/probe/run.sh tools/probe/xxx.lua [待ち秒]
D="/c/Program Files (x86)/Steam/steamapps/common/Japanese Ramen Simulator/RealRamenSimulator/Binaries/Win64/ue4ss/Mods/RamenSlot/dev"
: > "$D/out.txt"
cp "$1" "$D/cmd.lua"
i=0
while [ $i -lt "${2:-30}" ]; do
  if grep -q -- "---- end" "$D/out.txt" 2>/dev/null; then break; fi
  i=$((i+1)); sleep 1
done
cat "$D/out.txt"
