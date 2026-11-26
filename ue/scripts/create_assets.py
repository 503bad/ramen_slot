# Ramen Slot MOD のアセットを UE エディタ上で作る(UnrealEditor-Cmd -run=pythonscript で実行)。
#
# 入力: ue/source/(tools/model/build_model.py と textures.py の出力)
# 作るもの(/Game/RamenSlot/):
#   SM_RamenSlot_Body, SM_RamenSlot_Reel_{L,C,R}   … メッシュ(Body は見た目どおりの当たり判定)
#   M_RS_Color / M_RS_Tex                         … マスターマテリアル
#   MI_RS_*                                       … スロット名ごとのマテリアルインスタンス
#   T_RamenSlot_Reel_{L,C,R} / T_RamenSlot_Sign / T_RamenSlot_Icon
import os
import unreal

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "ue", "source")
PKG = "/Game/RamenSlot"

eal = unreal.EditorAssetLibrary
mel = unreal.MaterialEditingLibrary
tools = unreal.AssetToolsHelpers.get_asset_tools()


# Interchange の取り込みはコマンドレットではコンテンツブラウザの同期で落ちるので、従来の取り込み
# (テクスチャ: TextureFactory、OBJ: FbxFactory)を使う
for _cv in ("Interchange.FeatureFlags.Import.OBJ 0", "Interchange.FeatureFlags.Import.PNG 0",
            "Interchange.FeatureFlags.Import.FBX 0"):
    unreal.SystemLibrary.execute_console_command(None, _cv)


def log(s):
    unreal.log_warning("[RamenSlotBuild] " + str(s))


def fresh(path):
    if eal.does_asset_exist(path):
        eal.delete_asset(path)


def import_file(filename, dest, name):
    fresh(f"{dest}/{name}")
    # import_asset_tasks はコマンドレットではコンテンツブラウザの同期で落ちるので、自動インポートを使う
    # (ファイル名がそのままアセット名になる)
    data = unreal.AutomatedAssetImportData()
    data.set_editor_property("destination_path", dest)
    data.set_editor_property("filenames", [os.path.join(SRC, filename)])
    data.set_editor_property("replace_existing", True)
    tools.import_assets_automated(data)
    a = unreal.load_asset(f"{dest}/{name}")
    if a is None:
        # Interchange は名前を自分で決めることがあるので、フォルダから探す
        for p in eal.list_assets(dest, recursive=False):
            if os.path.splitext(filename)[0] in p:
                a = unreal.load_asset(p)
    if a is None:
        raise RuntimeError("import failed: " + filename)
    return a


# ---------- テクスチャ ----------
def textures():
    out = {}
    for n in ["T_RamenSlot_Reel_L", "T_RamenSlot_Reel_C", "T_RamenSlot_Reel_R", "T_RamenSlot_Sign", "T_RamenSlot_Icon",
              "T_RamenSlot_Sign_High", "T_RamenSlot_Icon_High"]:
        t = import_file(n + ".png", PKG + "/Textures", n)
        if n.startswith("T_RamenSlot_Icon"):
            t.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_EDITOR_ICON)
            t.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
            t.set_editor_property("lod_group", unreal.TextureGroup.TEXTUREGROUP_UI)
        else:
            t.set_editor_property("address_x", unreal.TextureAddress.TA_CLAMP)
        t.set_editor_property("srgb", True)
        out[n] = t
    return out


# ---------- マテリアル ----------
def expr(mat, cls, x, y):
    return mel.create_material_expression(mat, cls, x, y)


def scalar(mat, name, value, x, y):
    e = expr(mat, unreal.MaterialExpressionScalarParameter, x, y)
    e.set_editor_property("parameter_name", name)
    e.set_editor_property("default_value", value)
    return e


def master_color():
    path = PKG + "/Materials/M_RS_Color"
    fresh(path)
    m = tools.create_asset("M_RS_Color", PKG + "/Materials", unreal.Material, unreal.MaterialFactoryNew())
    col = expr(m, unreal.MaterialExpressionVectorParameter, -800, 0)
    col.set_editor_property("parameter_name", "Color")
    col.set_editor_property("default_value", unreal.LinearColor(0.5, 0.5, 0.5, 1))
    mel.connect_material_property(col, "", unreal.MaterialProperty.MP_BASE_COLOR)
    mel.connect_material_property(scalar(m, "Metallic", 0.0, -800, 250), "", unreal.MaterialProperty.MP_METALLIC)
    mel.connect_material_property(scalar(m, "Roughness", 0.5, -800, 350), "", unreal.MaterialProperty.MP_ROUGHNESS)
    em = expr(m, unreal.MaterialExpressionMultiply, -400, 500)
    mel.connect_material_expressions(col, "", em, "A")
    mel.connect_material_expressions(scalar(m, "Emissive", 0.0, -800, 500), "", em, "B")
    mel.connect_material_property(em, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    mel.recompile_material(m)
    return m


def master_tex():
    path = PKG + "/Materials/M_RS_Tex"
    fresh(path)
    m = tools.create_asset("M_RS_Tex", PKG + "/Materials", unreal.Material, unreal.MaterialFactoryNew())
    tex = expr(m, unreal.MaterialExpressionTextureSampleParameter2D, -900, 0)
    tex.set_editor_property("parameter_name", "Tex")
    tex.set_editor_property("texture", unreal.load_asset("/Engine/EngineResources/WhiteSquareTexture"))
    mel.connect_material_property(tex, "RGB", unreal.MaterialProperty.MP_BASE_COLOR)
    mel.connect_material_property(scalar(m, "Metallic", 0.0, -800, 250), "", unreal.MaterialProperty.MP_METALLIC)
    mel.connect_material_property(scalar(m, "Roughness", 0.45, -800, 350), "", unreal.MaterialProperty.MP_ROUGHNESS)
    em = expr(m, unreal.MaterialExpressionMultiply, -400, 500)
    mel.connect_material_expressions(tex, "RGB", em, "A")
    mel.connect_material_expressions(scalar(m, "Emissive", 0.0, -800, 500), "", em, "B")
    mel.connect_material_property(em, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    mel.recompile_material(m)
    return m


def srgb(hexs):
    h = hexs.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return unreal.LinearColor(lin[0], lin[1], lin[2], 1.0)


def instance(name, parent, vec=None, scal=None, tex=None):
    path = f"{PKG}/Materials/{name}"
    fresh(path)
    mi = tools.create_asset(name, PKG + "/Materials", unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
    mel.set_material_instance_parent(mi, parent)
    for k, v in (vec or {}).items():
        mel.set_material_instance_vector_parameter_value(mi, k, v)
    for k, v in (scal or {}).items():
        mel.set_material_instance_scalar_parameter_value(mi, k, v)
    for k, v in (tex or {}).items():
        mel.set_material_instance_texture_parameter_value(mi, k, v)
    mel.update_material_instance(mi)
    return mi


def materials(tx, mc, mt):
    # スロット名 → マテリアルインスタンス(色・材質は three_view_spec.md の 3 章)
    return {
        "Black": instance("MI_RS_Black", mc, {"Color": srgb("#181A1F")}, {"Roughness": 0.55, "Metallic": 0.3}),
        "Red": instance("MI_RS_Red", mc, {"Color": srgb("#B72C2C")}, {"Roughness": 0.35}),
        "Gold": instance("MI_RS_Gold", mc, {"Color": srgb("#D5A441")}, {"Roughness": 0.25, "Metallic": 0.8}),
        "Seat": instance("MI_RS_Seat", mc, {"Color": srgb("#A82B32")}, {"Roughness": 0.4}),
        "Dark": instance("MI_RS_Dark", mc, {"Color": srgb("#090B0F")}, {"Roughness": 0.9}),
        "Button": instance("MI_RS_Button", mc, {"Color": srgb("#E3443D")}, {"Roughness": 0.2, "Emissive": 0.6}),
        "Line": instance("MI_RS_Line", mc, {"Color": srgb("#FF2A1F")}, {"Roughness": 0.3, "Emissive": 3.0}),
        "Sign": instance("MI_RS_Sign", mt, None, {"Roughness": 0.3, "Emissive": 1.5}, {"Tex": tx["T_RamenSlot_Sign"]}),
        "Reel_L": instance("MI_RS_Reel_L", mt, None, {"Emissive": 0.25}, {"Tex": tx["T_RamenSlot_Reel_L"]}),
        "Reel_C": instance("MI_RS_Reel_C", mt, None, {"Emissive": 0.25}, {"Tex": tx["T_RamenSlot_Reel_C"]}),
        "Reel_R": instance("MI_RS_Reel_R", mt, None, {"Emissive": 0.25}, {"Tex": tx["T_RamenSlot_Reel_R"]}),
    }


def materials_high(tx, mc, mt):
    # 高レート台(青系)。メッシュには割り当てず、MOD が実行時に同じスロット名へ差し替える
    # (名前の規則: MI_RS_<スロット名>_High。mod/RamenSlot/Scripts/machine.lua と合わせる)
    instance("MI_RS_Red_High", mc, {"Color": srgb("#1F55B5")}, {"Roughness": 0.35})
    instance("MI_RS_Seat_High", mc, {"Color": srgb("#2A5DB0")}, {"Roughness": 0.4})
    instance("MI_RS_Button_High", mc, {"Color": srgb("#3FA9F5")}, {"Roughness": 0.2, "Emissive": 0.6})
    instance("MI_RS_Sign_High", mt, None, {"Roughness": 0.3, "Emissive": 1.5}, {"Tex": tx["T_RamenSlot_Sign_High"]})


# ---------- メッシュ ----------
def mesh(name, mats, collision):
    dest = PKG + "/Meshes"
    sm = import_file(name + ".obj", dest, name)
    sm = unreal.load_asset(f"{dest}/{name}") or sm
    slots = sm.get_editor_property("static_materials")
    new_slots = []
    for s in slots:
        slot = str(s.get_editor_property("material_slot_name"))
        mi = mats.get(slot)
        if mi is None:
            # インポーターがスロット名に接尾辞を付けた場合に備えて前方一致で探す
            for k, v in mats.items():
                if slot.startswith(k):
                    mi = v
        if mi is None:
            log(f"WARN no material for slot {slot} in {name}")
        else:
            s.set_editor_property("material_interface", mi)
        new_slots.append(s)
    sm.set_editor_property("static_materials", new_slots)
    bs = sm.get_editor_property("body_setup")
    if bs is not None:
        bs.set_editor_property("collision_trace_flag",
                               unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE if collision else unreal.CollisionTraceFlag.CTF_USE_SIMPLE_AS_COMPLEX)
    b = sm.get_bounds()
    log(f"{name}: slots={[str(s.get_editor_property('material_slot_name')) for s in new_slots]} "
        f"origin={b.origin} extent={b.box_extent}")
    return sm


def cleanup_imported_materials():
    # インポーターが自動で作ったマテリアル(MI_RS_ / M_RS_ 以外)を消す
    for p in eal.list_assets(PKG, recursive=True):
        n = p.split("/")[-1].split(".")[0]
        a = eal.find_asset_data(p)
        cls = str(a.asset_class_path.asset_name) if a else ""
        if cls in ("Material", "MaterialInstanceConstant") and not (n.startswith("MI_RS_") or n.startswith("M_RS_")):
            log("delete auto material " + p)
            eal.delete_asset(p)


def main():
    tx = textures()
    mc = master_color()
    mt = master_tex()
    mats = materials(tx, mc, mt)
    materials_high(tx, mc, mt)
    mesh("SM_RamenSlot_Body", mats, True)
    for k in ("L", "C", "R"):
        mesh("SM_RamenSlot_Reel_" + k, mats, False)
    cleanup_imported_materials()
    # 向きの確認用: +X +Y +Z の象限に置いた目印
    probe = import_file("orientation_probe.obj", PKG + "/Probe", "SM_Probe")
    b = probe.get_bounds()
    log(f"ORIENTATION probe origin={b.origin} (expect about X=+50 Y=+20 Z=+10)")
    eal.delete_directory(PKG + "/Probe")
    cleanup_imported_materials()
    eal.save_directory(PKG, only_if_is_dirty=False, recursive=True)
    log("done")


main()
