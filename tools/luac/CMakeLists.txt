# 開発用: UE4SS と同じ Lua のソースから luac(構文チェック用)を作る。配布物には入れない。
#   cmake -S tools/luac -B build_luac -A x64 && cmake --build build_luac --config Release
cmake_minimum_required(VERSION 3.20)
project(rs_luac C)
set(LUA_SRC "${CMAKE_CURRENT_SOURCE_DIR}/../../../ramen_vrm_mod/external/RE-UE4SS/deps/first/LuaRaw/src" CACHE PATH "Lua のソース")
file(GLOB LUA_C "${LUA_SRC}/*.c")
list(FILTER LUA_C EXCLUDE REGEX ".*/(lua|luac|onelua)\.c$")
add_executable(luac ${LUA_C} "${LUA_SRC}/luac.c")
target_include_directories(luac PRIVATE "${LUA_SRC}/../include")
# 抽選のシミュレーション用の lua.exe(tools/sim_slot.lua)
add_executable(lua ${LUA_C} "${LUA_SRC}/lua.c")
target_include_directories(lua PRIVATE "${LUA_SRC}/../include")
