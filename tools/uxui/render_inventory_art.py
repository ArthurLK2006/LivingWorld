"""Gera a arte PROVISÓRIA do inventário em `assets/ui/`: texturas, miniaturas dos itens e a personagem.

Uso (sem janela), da raiz do projeto:
    Blender -b --factory-startup -P tools/uxui/render_inventory_art.py -- assets/ui <pasta das peças da guerreira> [texturas bens espada armaduras personagem]

Fontes: os bens e as texturas são feitos só por este script; a espada, as armaduras e a personagem saem das peças
`assets/characters/lwae/guerreira/` (ART-13b: script do projeto sobre o corpo CC0 da Quaternius; ver
docs/arte/MANIFESTO_LICENCAS.md). Registro de cada arquivo gerado: docs/uxui/MANIFESTO_LICENCAS_UI.md.
Troca por miniatura oficial da Arte: mesmo nome sem o sufixo `_provisorio` e atualização do manifesto.

Divisão: `arte_cena.py` (câmera, luz, materiais), `arte_bens.py` (bens), `arte_texturas.py` (pergaminho e couro);
este arquivo recorta as peças da guerreira e manda desenhar."""
import math
import pathlib
import sys

import bmesh
import bpy
import mathutils

sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from arte_bens import bread, coin, fabric, flour, grain, metal, ore, plank, rng, tool, wood, wool  # noqa: E402
from arte_cena import camera, import_glb, render, reset, setup, use_vcol  # noqa: E402
from arte_texturas import gerar_texturas  # noqa: E402

ARGS = sys.argv[sys.argv.index("--") + 1:]
SAIDA = pathlib.Path(ARGS[0]).resolve()
PECAS = pathlib.Path(ARGS[1]).resolve()
ITENS, PERSONAGEM, TEXTURAS = SAIDA / "itens", SAIDA / "personagem", SAIDA / "texturas"
for pasta in (ITENS, PERSONAGEM, TEXTURAS):
    pasta.mkdir(parents=True, exist_ok=True)
OUT = str(ITENS) + "/"
NOMES = {"coin": "moeda"}


def shot(name, az=28, el=26, margin=0.07):
    setup(256, 256, samples=64, key=3.0, fill=1.0, rim=2.4, ambient=0.6)
    camera(azimuth=az, elevation=el, margin=margin)
    render(OUT + NOMES.get(name, name) + "_provisorio.png")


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
def aparar(o, light=False):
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
def recolorir_couro(o):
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
PECAS_DA_PERSONAGEM = ["head", "hair", "eyebrow", "torso_arms", "legs", "boots"]


def peca(nome):
    return str(PECAS / (nome + ".glb"))


def render_bens():
    for name, build, args in (("bread", bread, {}), ("grain", grain, {"el": 14, "az": 12}), ("flour", flour, {"el": 18}),
                              ("wood", wood, {"el": 24, "az": 38}), ("plank", plank, {"el": 28, "az": 34}), ("ore", ore, {}),
                              ("metal", metal, {"el": 32, "az": 36}), ("tool", tool, {"el": 12, "az": 14}),
                              ("wool", wool, {"el": 16, "az": 14}), ("fabric", fabric, {"el": 26, "az": 36}),
                              ("coin", coin, {"el": 26, "az": 20})):
        rng.seed(name)
        reset()
        build()
        shot(name, **args)


def render_espada():
    reset()
    objs = import_glb(peca("espada_larga"))
    use_vcol(objs, rough=0.35, metal=0.45)
    for o in objs:
        if o.type == "MESH":
            o.rotation_mode = "XYZ"
            o.rotation_euler = (0, math.radians(45), 0)
    bpy.context.view_layer.update()
    setup(256, 256, samples=64)
    camera(azimuth=12, elevation=8, margin=0.06)
    render(str(ITENS / "item_sword_provisorio.png"))


def render_armaduras():
    for arquivo, leve in (("item_armor_heavy", False), ("item_armor_light", True)):
        reset()
        objs = [o for o in import_glb(peca("torso_arms")) if o.type == "MESH"]
        for o in objs:
            aparar(o, leve)
            if leve:
                recolorir_couro(o)
        use_vcol(objs, rough=0.7 if leve else 0.45, metal=0.0 if leve else 0.35)
        setup(256, 256, samples=64)
        camera(azimuth=22, elevation=10, margin=0.05)
        render(str(ITENS / (arquivo + "_provisorio.png")))


def girar(armadura, nome_osso, angulo, eixo):
    """Gira um osso em torno do próprio começo, num eixo do MUNDO."""
    bpy.context.view_layer.update()
    osso = armadura.pose.bones[nome_osso]
    mundo = armadura.matrix_world @ osso.matrix
    pivo = mundo.translation.copy()
    giro = mathutils.Matrix.Translation(pivo) @ mathutils.Matrix.Rotation(angulo, 4, eixo) @ mathutils.Matrix.Translation(-pivo)
    osso.matrix = armadura.matrix_world.inverted() @ giro @ mundo
    bpy.context.view_layer.update()


def posar(armadura):
    """Pose de descanso: braços caídos, um pouco afastados do corpo, cotovelos levemente à frente."""
    for lado in ("l", "r"):
        mao = armadura.matrix_world @ armadura.pose.bones["hand_" + lado].head
        sinal = 1.0 if mao.x > 0 else -1.0
        girar(armadura, "upperarm_" + lado, sinal * math.radians(66), "Y")
        girar(armadura, "lowerarm_" + lado, math.radians(-16), "X")
        depois = armadura.matrix_world @ armadura.pose.bones["hand_" + lado].head
        print("MAO", lado, "antes z %.2f depois x %.2f y %.2f z %.2f" % (mao.z, depois.x, depois.y, depois.z))


def render_personagem():
    reset()
    corpo, maos = [], {}
    for nome in PECAS_DA_PERSONAGEM:
        for o in import_glb(peca(nome)):
            corpo.append(o)
            if o.type == "ARMATURE":
                posar(o)
                osso = o.pose.bones["hand_r"]
                maos["r"] = o.matrix_world @ ((osso.head + osso.tail) * 0.5)
    use_vcol([o for o in corpo if o.type == "MESH"], rough=0.55, metal=0.12)
    arma = import_glb(peca("espada_larga"))
    use_vcol(arma, rough=0.35, metal=0.45)
    sinal = 1.0 if maos["r"].x > 0 else -1.0
    ponta = mathutils.Vector((sinal * 0.40, -0.45, -0.80)).normalized()
    for o in arma:
        if o.type == "MESH":
            o.rotation_mode = "QUATERNION"
            o.rotation_quaternion = mathutils.Vector((0.0, 0.0, 1.0)).rotation_difference(ponta)
            o.location = maos["r"]
    bpy.context.view_layer.update()
    setup(400, 620, samples=96)
    camera(azimuth=18, elevation=5, margin=0.02)
    render(str(PERSONAGEM / "guerreira_com_espada_provisorio.png"))
    for o in arma:
        bpy.data.objects.remove(o, do_unlink=True)
    render(str(PERSONAGEM / "guerreira_sem_espada_provisorio.png"))


PARTES = {"texturas": lambda: gerar_texturas(TEXTURAS), "bens": render_bens, "espada": render_espada, "armaduras": render_armaduras, "personagem": render_personagem}
for parte in ARGS[2:] or list(PARTES):
    PARTES[parte]()
print("PRONTO")
