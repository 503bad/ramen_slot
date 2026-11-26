// RamenSlotNative: Lua MOD(RamenSlot)から使う小さな UE4SS C++ MOD。
//
// UE4SS の Lua の DataTable:AddRow は、行の構造体を UE4SS 自身の CopyScriptStruct でコピーするが、
// このゲームのエンジン版では ICppStructOps::Copy が使えず失敗する。そこで、行の複製だけをここで行う:
//   新しい行のメモリ = エンジンの UScriptStruct::InitializeStruct で初期化
//   → 行の構造体の各プロパティを FProperty::CopyCompleteValue_InContainer(エンジンのコピー処理)で写す
//   → DataTable の RowMap に追加
// Lua には次のグローバル関数を登録する(RamenSlot の Lua MOD が開始したとき):
//   RamenSlotCloneRow(dataTableFullPath, sourceRowName, newRowName) -> true / false, メッセージ
#include <cstring>
#include <string>

#include <DynamicOutput/DynamicOutput.hpp>
#include <LuaMadeSimple/LuaMadeSimple.hpp>
#include <Mod/CppUserModBase.hpp>
#include <Unreal/CoreUObject/UObject/Class.hpp>
#include <Unreal/CoreUObject/UObject/UnrealType.hpp>
#include <Unreal/Engine/UDataTable.hpp>
#include <Unreal/FMemory.hpp>
#include <Unreal/UObjectGlobals.hpp>

using namespace RC;
using namespace RC::Unreal;

namespace {

std::wstring widen(const std::string& s) {
    std::wstring w;
    w.reserve(s.size());
    // 呼び出し側(Lua)は ASCII のパスと行名だけを渡す
    for (unsigned char c : s) w.push_back(static_cast<wchar_t>(c));
    return w;
}

auto clone_row(const std::string& dt_path, const std::string& src_row, const std::string& new_row) -> std::string {
    auto* obj = UObjectGlobals::StaticFindObject<UObject*>(nullptr, nullptr, widen(dt_path));
    if (!obj) return "data table not found";
    auto* dt = static_cast<UDataTable*>(obj);
    UScriptStruct* rs = dt->GetRowStruct();
    if (!rs) return "row struct is null";

    auto& map = dt->GetRowMap();
    FName src_name(widen(src_row), FNAME_Add);
    FName new_name(widen(new_row), FNAME_Add);
    if (map.Contains(new_name)) return "exists";
    unsigned char** found = map.Find(src_name);
    if (!found || !*found) return "source row not found";
    const uint8* src = *found;

    const int32 size = rs->GetStructureSize();
    auto* mem = static_cast<uint8*>(FMemory::Malloc(static_cast<SIZE_T>(size), 16));
    std::memset(mem, 0, static_cast<size_t>(size));
    rs->InitializeStruct(mem);
    for (FProperty* p : TFieldRange<FProperty>(rs, EFieldIterationFlags::IncludeSuper)) {
        p->CopyCompleteValue_InContainer(mem, src);
    }
    map.Add(new_name, mem);
    return "ok";
}

void register_into(LuaMadeSimple::Lua& lua) {
    lua.register_function("RamenSlotCloneRow", [](const LuaMadeSimple::Lua& l) -> int {
        std::string a, b, c;
        if (l.is_string()) a = std::string(l.get_string());
        if (l.is_string()) b = std::string(l.get_string());
        if (l.is_string()) c = std::string(l.get_string());
        std::string r;
        if (a.empty() || b.empty() || c.empty()) {
            r = "usage: RamenSlotCloneRow(path, src, new)";
        } else {
            try {
                r = clone_row(a, b, c);
            } catch (const std::exception& e) {
                r = std::string("exception: ") + e.what();
            }
        }
        l.set_bool(r == "ok" || r == "exists");
        l.set_string(r);
        return 2;
    });
}

}  // namespace

class RamenSlotNative : public CppUserModBase {
public:
    RamenSlotNative() {
        ModName = STR("RamenSlotNative");
        ModVersion = STR("0.1.0");
        ModDescription = STR("Helper for the RamenSlot Lua mod (DataTable row cloning)");
        ModAuthors = STR("ramen_slot");
    }
    ~RamenSlotNative() override = default;

    auto on_lua_start(StringViewType mod_name, LuaMadeSimple::Lua& lua, LuaMadeSimple::Lua& main_lua,
                      LuaMadeSimple::Lua& async_lua, LuaMadeSimple::Lua* hook_lua) -> void override {
        if (mod_name != STR("RamenSlot")) return;
        register_into(lua);
        register_into(main_lua);
        register_into(async_lua);
        if (hook_lua) register_into(*hook_lua);
        Output::send<LogLevel::Verbose>(STR("[RamenSlotNative] RamenSlotCloneRow を登録しました\n"));
    }
};

extern "C" {
__declspec(dllexport) CppUserModBase* start_mod() { return new RamenSlotNative(); }
__declspec(dllexport) void uninstall_mod(CppUserModBase* mod) { delete mod; }
}
