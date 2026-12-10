"""Gera a arte PROVISÓRIA do inventário em `assets/ui/`: texturas, miniaturas dos itens e a personagem.

Uso (sem janela), da raiz do projeto:
    Blender -b --factory-startup -P tools/uxui/render_inventory_art.py -- assets/ui <pasta das peças da guerreira> [texturas bens espada armaduras personagem]
A pasta de saída precisa existir (o script cria só `itens`, `personagem` e `texturas` dentro dela). Sem argumento, com parte
desconhecida, com pasta inexistente ou com peça `.glb` faltando, o script recusa com mensagem e código 2, antes de desenhar.

Fontes: os bens e as texturas são feitos só por este script; a espada, as armaduras e a personagem saem das peças
`assets/characters/lwae/guerreira/` (ART-13b: script do projeto sobre o corpo CC0 da Quaternius; ver
docs/arte/MANIFESTO_LICENCAS.md). Registro de cada arquivo gerado: docs/uxui/MANIFESTO_LICENCAS_UI.md.
Troca por miniatura oficial da Arte: mesmo nome sem o sufixo `_provisorio` e atualização do manifesto.

Divisão: `art_scene.py` (câmera, luz, materiais), `art_goods.py` (bens), `art_textures.py` (pergaminho e couro);
este arquivo recorta as peças da guerreira e manda desenhar."""
import math
import pathlib
import sys

import bmesh
import bpy
import mathutils

sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from art_goods import bread, coin, fabric, flour, grain, metal, ore, plank, rng, tool, wood, wool  # noqa: E402
from art_scene import camera, import_glb, render, reset, setup, use_vcol  # noqa: E402
from art_textures import generate_textures  # noqa: E402

USAGE = "Uso: Blender -b --factory-startup -P tools/uxui/render_inventory_art.py -- <pasta de saída> <pasta das peças da guerreira> [texturas bens espada armaduras personagem]"
SWORD_PIECE = "espada_larga"
CHARACTER_PIECES = ["head", "hair", "eyebrow", "torso_arms", "legs", "boots"]
# As peças da guerreira (`<nome>.glb`) que cada parte lê; `texturas` e `bens` não leem nenhuma.
PIECES_BY_PART = {"texturas": [], "bens": [], "espada": [SWORD_PIECE], "armaduras": ["torso_arms"], "personagem": CHARACTER_PIECES + [SWORD_PIECE]}


def read_arguments(argv):
    """`(pasta de saída, pasta das peças, partes)` do que vem depois do `--` do Blender. Recusa TUDO antes de criar pasta ou
    desenhar: mensagem no erro padrão e saída com código 2 (um erro solto no script o Blender encerra com 0)."""
    def refuse(message):
        sys.stderr.write("render_inventory_art: %s\n%s\n" % (message, USAGE))
        sys.exit(2)

    if "--" not in argv:
        refuse("faltam os argumentos depois do `--`.")
    args = argv[argv.index("--") + 1:]
    if len(args) < 2:
        refuse("informe a pasta de saída e a pasta das peças da guerreira.")
    output_dir, pieces_dir, parts = pathlib.Path(args[0]).resolve(), pathlib.Path(args[1]).resolve(), args[2:] or list(PIECES_BY_PART)
    unknown = [part for part in parts if part not in PIECES_BY_PART]
    if unknown:
        refuse("parte desconhecida: %s (as partes são %s)." % (", ".join(unknown), ", ".join(PIECES_BY_PART)))
    if not output_dir.is_dir():
        refuse("a pasta de saída não existe: %s" % output_dir)
    if not pieces_dir.is_dir():
        refuse("a pasta das peças não existe: %s" % pieces_dir)
    missing = sorted({piece for part in parts for piece in PIECES_BY_PART[part] if not (pieces_dir / (piece + ".glb")).is_file()})
    if missing:
        refuse("faltam peças `.glb` em %s: %s" % (pieces_dir, ", ".join(missing)))
    return output_dir, pieces_dir, parts


OUTPUT_DIR, PIECES_DIR, REQUESTED_PARTS = read_arguments(sys.argv)
ITEMS_DIR, CHARACTER_DIR, TEXTURES_DIR = OUTPUT_DIR / "itens", OUTPUT_DIR / "personagem", OUTPUT_DIR / "texturas"
for folder in (ITEMS_DIR, CHARACTER_DIR, TEXTURES_DIR):
    folder.mkdir(exist_ok=True)
OUT = str(ITEMS_DIR) + "/"


def shot(name, az=28, el=26, margin=0.07):
    setup(256, 256, samples=64, key=3.0, fill=1.0, rim=2.4, ambient=0.6)
    camera(azimuth=az, elevation=el, margin=margin)
    render(OUT + name + "_provisorio.png")


# ------------------------------------------------------------------ recorte das peças
def islands(o):
    bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
    # une vértices coincidentes (low poly com arestas divididas)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
    bm.faces.ensure_lookup_table()
    seen=set(); out=[]
    for f in bm.faces:
        if f.index in seen: continue
        stack=[f]; seen.add(f.index); group=[]
        while stack:
            g=stack.pop(); group.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen: seen.add(h.index); stack.append(h)
        out.append(group)
    return bm, out


def center(g, mw):
    pts=[mw @ v.co for f in g for v in f.verts]
    xs=[p.x for p in pts]; zs=[p.z for p in pts]
    return (sum(xs)/len(xs), min(zs), max(zs), min(xs), max(xs))
def trim_armor(o, light=False):
    bm,isl=islands(o); mw=o.matrix_world; dead=[]
    for g in isl:
        cx,zmin,zmax,xmin,xmax=center(g,mw)
        if len(g)>1000:
            dead+=[f for f in g if abs((mw @ f.calc_center_median()).x)>0.235 and (mw @ f.calc_center_median()).z>1.18]
        elif abs(cx)>0.22 and zmin>1.30 and zmax<1.53: dead+=g
        elif light and len(g)==76 and zmin>1.35: dead+=g
    if light:
        dead+=[f for f in bm.faces if (mw @ f.calc_center_median()).z<0.86]
    bmesh.ops.delete(bm, geom=list(set(dead)), context="FACES")
    bm.to_mesh(o.data); bm.free()
def recolor_leather(o):
    me=o.data; ca=me.color_attributes["Color"]
    dark=(0.17,0.10,0.06); tan=(0.66,0.47,0.30)
    for d in ca.data:
        r,g,b,a=d.color_srgb
        teal = b>r+0.06; gray = abs(r-g)<0.06 and abs(g-b)<0.08 and r<0.55
        if teal or gray:
            L=max(0.0,min(1.0,(0.3*r+0.6*g+0.1*b)*1.9))
            k=0.15+0.75*L if teal else 0.05+0.55*L
            d.color_srgb=(dark[0]+(tan[0]-dark[0])*k, dark[1]+(tan[1]-dark[1])*k, dark[2]+(tan[2]-dark[2])*k, a)


# ------------------------------------------------------------------ programa
def piece_path(piece_name):
    return str(PIECES_DIR / (piece_name + ".glb"))


def render_goods():
    for name, build, args in (("bread", bread, {}), ("grain", grain, {"el": 14, "az": 12}), ("flour", flour, {"el": 18}),
                              ("wood", wood, {"el": 24, "az": 38}), ("plank", plank, {"el": 28, "az": 34}), ("ore", ore, {}),
                              ("metal", metal, {"el": 32, "az": 36}), ("tool", tool, {"el": 12, "az": 14}),
                              ("wool", wool, {"el": 16, "az": 14}), ("fabric", fabric, {"el": 26, "az": 36}),
                              ("coin", coin, {"el": 26, "az": 20})):
        rng.seed(name)
        reset()
        build()
        shot(name, **args)


def render_sword():
    reset()
    objs = import_glb(piece_path(SWORD_PIECE))
    use_vcol(objs, rough=0.35, metal=0.45)
    for o in objs:
        if o.type == "MESH":
            o.rotation_mode = "XYZ"
            o.rotation_euler = (0, math.radians(45), 0)
    bpy.context.view_layer.update()
    setup(256, 256, samples=64)
    camera(azimuth=12, elevation=8, margin=0.06)
    render(str(ITEMS_DIR / "item_sword_provisorio.png"))


def render_armors():
    for file_name, is_light in (("item_armor_heavy", False), ("item_armor_light", True)):
        reset()
        objs = [o for o in import_glb(piece_path("torso_arms")) if o.type == "MESH"]
        for o in objs:
            trim_armor(o, is_light)
            if is_light:
                recolor_leather(o)
        use_vcol(objs, rough=0.7 if is_light else 0.45, metal=0.0 if is_light else 0.35)
        setup(256, 256, samples=64)
        camera(azimuth=22, elevation=10, margin=0.05)
        render(str(ITEMS_DIR / (file_name + "_provisorio.png")))


def turn_bone(armature, bone_name, angle, axis):
    """Gira um osso em torno do próprio começo, num eixo do MUNDO."""
    bpy.context.view_layer.update()
    bone = armature.pose.bones[bone_name]
    world_matrix = armature.matrix_world @ bone.matrix
    pivot = world_matrix.translation.copy()
    rotation = mathutils.Matrix.Translation(pivot) @ mathutils.Matrix.Rotation(angle, 4, axis) @ mathutils.Matrix.Translation(-pivot)
    bone.matrix = armature.matrix_world.inverted() @ rotation @ world_matrix
    bpy.context.view_layer.update()


def pose_arms(armature):
    """Pose de descanso: braços caídos, um pouco afastados do corpo, cotovelos levemente à frente."""
    for side in ("l", "r"):
        hand = armature.matrix_world @ armature.pose.bones["hand_" + side].head
        sign = 1.0 if hand.x > 0 else -1.0
        turn_bone(armature, "upperarm_" + side, sign * math.radians(66), "Y")
        turn_bone(armature, "lowerarm_" + side, math.radians(-16), "X")


def render_character():
    reset()
    body, hands = [], {}
    for piece_name in CHARACTER_PIECES:
        for o in import_glb(piece_path(piece_name)):
            body.append(o)
            if o.type == "ARMATURE":
                pose_arms(o)
                bone = o.pose.bones["hand_r"]
                hands["r"] = o.matrix_world @ ((bone.head + bone.tail) * 0.5)
    use_vcol([o for o in body if o.type == "MESH"], rough=0.55, metal=0.12)
    weapon = import_glb(piece_path(SWORD_PIECE))
    use_vcol(weapon, rough=0.35, metal=0.45)
    sign = 1.0 if hands["r"].x > 0 else -1.0
    tip = mathutils.Vector((sign * 0.40, -0.45, -0.80)).normalized()
    for o in weapon:
        if o.type == "MESH":
            o.rotation_mode = "QUATERNION"
            o.rotation_quaternion = mathutils.Vector((0.0, 0.0, 1.0)).rotation_difference(tip)
            o.location = hands["r"]
    bpy.context.view_layer.update()
    setup(400, 620, samples=96)
    camera(azimuth=18, elevation=5, margin=0.02)
    render(str(CHARACTER_DIR / "guerreira_com_espada_provisorio.png"))
    for o in weapon:
        bpy.data.objects.remove(o, do_unlink=True)
    render(str(CHARACTER_DIR / "guerreira_sem_espada_provisorio.png"))


PARTS = {"texturas": lambda: generate_textures(TEXTURES_DIR), "bens": render_goods, "espada": render_sword, "armaduras": render_armors, "personagem": render_character}
assert set(PARTS) == set(PIECES_BY_PART), "PARTS e PIECES_BY_PART precisam listar as mesmas partes"
for part in REQUESTED_PARTS:
    PARTS[part]()
print("PRONTO")
