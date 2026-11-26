# UE4SS C++ MOD(RamenSlotNative)のビルド。
#   cmake -S native -B build_native -G "Visual Studio 18 2026" -A x64 -DRS_UE4SS_DIR=<RE-UE4SS のソース>
#   cmake --build build_native --config Game__Shipping__Win64 --target RamenSlotNative
# RE-UE4SS は同梱する UE4SS.dll と同じコミット(cdbc0b66)のソース(サブモジュール込み)を使うこと。
cmake_minimum_required(VERSION 3.22)
project(RamenSlotNativeMod LANGUAGES C CXX)

set(RS_UE4SS_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../ramen_vrm_mod/external/RE-UE4SS" CACHE PATH "RE-UE4SS のソース")
add_subdirectory(${RS_UE4SS_DIR} RE-UE4SS)

add_library(RamenSlotNative SHARED RamenSlotNative/src/dllmain.cpp)
target_link_libraries(RamenSlotNative PUBLIC UE4SS)
target_compile_options(RamenSlotNative PRIVATE /utf-8)
set_target_properties(RamenSlotNative PROPERTIES OUTPUT_NAME main)
