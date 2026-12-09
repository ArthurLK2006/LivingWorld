"""Bens da mochila em peças facetadas, feitos só por geometria (sem fonte de terceiros)."""
import math
import random

import bmesh
import bpy

from arte_cena import V, flat_material

rng = random.Random(7)


# ------------------------------------------------------------------ bens (modelos facetados)
def obj_from_bm(bm, name, mat):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def jitter(bm, amount):
    for v in bm.verts:
        v.co += V((rng.uniform(-amount, amount), rng.uniform(-amount, amount), rng.uniform(-amount, amount)))


def ico(name, mat, loc=(0, 0, 0), scale=(1, 1, 1), sub=2, jit=0.0, rot=(0, 0, 0), flat_below=None):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    if flat_below is not None:
        for v in bm.verts:
            v.co.z = max(v.co.z, flat_below)
    jitter(bm, jit)
    o = obj_from_bm(bm, name, mat)
    o.location = loc
    o.rotation_euler = rot
    return o


def cyl(name, mat, r1, r2, depth, seg=8, loc=(0, 0, 0), rot=(0, 0, 0), jit=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=depth)
    jitter(bm, jit)
    o = obj_from_bm(bm, name, mat)
    o.location = loc
    o.rotation_euler = rot
    return o


def box(name, mat, size, loc=(0, 0, 0), rot=(0, 0, 0), jit=0.0, top_scale=1.0, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        top = v.co.z > 0
        v.co.x *= size[0] * (top_scale if top else 1.0)
        v.co.y *= size[1] * (top_scale if top else 1.0)
        v.co.z *= size[2]
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES")
    jitter(bm, jit)
    o = obj_from_bm(bm, name, mat)
    o.location = loc
    o.rotation_euler = rot
    return o


def bread():
    crust = flat_material("crust", "#b8742f", 0.65)
    light = flat_material("miolo", "#e9c07c", 0.7)
    o = ico("pao", crust, (0, 0, 0), (0.62, 0.40, 0.34), 4, 0.006, flat_below=-0.12)
    o.data.materials.append(light)
    for p in o.data.polygons:
        c = p.center
        if c.z > 0.14 and abs(c.y) < 0.30 and min(abs((c.x - k) - c.y * 0.55) for k in (-0.27, 0.02, 0.31)) < 0.042:
            p.material_index = 1


def grain():
    stalk = flat_material("palha", "#c79d43", 0.75)
    ear = flat_material("espiga", "#e2b552", 0.65)
    rope = flat_material("corda", "#7a4a26", 0.8)
    for i in range(17):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.0, 0.10)
        tilt = rng.uniform(0.04, 0.22)
        base = V((r * math.cos(a), r * math.sin(a), -0.55))
        d = V((math.cos(a) * tilt, math.sin(a) * tilt * 0.6, 1.0)).normalized()
        length = rng.uniform(0.92, 1.12)
        q = d.to_track_quat("Z", "Y").to_euler()
        cyl("haste%d" % i, stalk, 0.012, 0.012, length, 5, base + d * length / 2, q)
        ico("grao%d" % i, ear, base + d * (length + 0.07), (0.038, 0.038, 0.13), 1, 0.006, q)
    cyl("laco", rope, 0.14, 0.14, 0.09, 10, (0, 0, -0.18))


def sack_shape(name, mat, loc, h=0.9, w=0.34):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=w, radius2=w, depth=h)
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co).z) > h * 0.5], cuts=5)
    for v in bm.verts:
        t = (v.co.z + h / 2) / h
        belly = 1.0 + 0.22 * math.sin(math.pi * min(t * 1.25, 1.0))
        pinch = 1.0 if t < 0.72 else max(0.34, 1.0 - (t - 0.72) * 3.4)
        v.co.x *= belly * pinch
        v.co.y *= belly * pinch * 0.82
    jitter(bm, 0.018)
    o = obj_from_bm(bm, name, mat)
    o.location = loc
    return o


def flour():
    burlap = flat_material("juta", "#cdb184", 0.9)
    rope = flat_material("corda", "#7a4a26", 0.8)
    white = flat_material("farinha", "#f3efe4", 0.85)
    sack_shape("saco", burlap, (0, 0, 0))
    cyl("boca", burlap, 0.115, 0.19, 0.16, 10, (0, 0, 0.52), jit=0.02)
    cyl("laco", rope, 0.128, 0.128, 0.05, 10, (0, 0, 0.43))
    cyl("monte", white, 0.26, 0.015, 0.18, 9, (0.43, -0.28, -0.36), jit=0.02)


def wood():
    bark = flat_material("casca", "#6a4328", 0.9)
    face = flat_material("cerne", "#d3a66d", 0.75)
    ring = flat_material("anel", "#a97b47", 0.75)
    for i, (x, z) in enumerate(((-0.20, 0.0), (0.20, 0.0), (0.0, 0.33))):
        rot = (math.radians(90), 0, math.radians(rng.uniform(-4, 4)))
        cyl("tora%d" % i, bark, 0.19, 0.19, 1.0, 9, (x, 0, z), rot, 0.012)
        for end in (-0.502, 0.502):
            cyl("corte%d%s" % (i, end > 0), face, 0.165, 0.165, 0.008, 9, (x, end, z), rot)
            cyl("miolo%d%s" % (i, end > 0), ring, 0.095, 0.095, 0.010, 9, (x, end * 1.004, z), rot)
            cyl("cerne%d%s" % (i, end > 0), face, 0.05, 0.05, 0.012, 9, (x, end * 1.008, z), rot)


def plank():
    a = flat_material("tabua_a", "#c28c52", 0.75)
    b = flat_material("tabua_b", "#ad7740", 0.75)
    for i in range(4):
        box("tabua%d" % i, a if i % 2 == 0 else b, (1.05, 0.34, 0.085), (rng.uniform(-0.05, 0.05), rng.uniform(-0.04, 0.04), i * 0.095),
            (0, 0, math.radians(rng.uniform(-7, 7))), 0.004, bevel=0.012)
    box("tabua_lado", b, (1.0, 0.085, 0.30), (0.02, -0.27, 0.10), (math.radians(14), 0, math.radians(3)), 0.004, bevel=0.012)


def ore():
    rock = flat_material("rocha", "#656a73", 0.85)
    vein = flat_material("veio", "#93aecb", 0.3, 0.75)
    rust = flat_material("ferrugem", "#a85a2c", 0.5, 0.45)
    for i, (loc, s) in enumerate((((-0.10, 0.02, 0.0), (0.40, 0.34, 0.31)), ((0.33, -0.10, -0.08), (0.24, 0.22, 0.21)),
                                  ((0.05, -0.28, -0.14), (0.19, 0.17, 0.15)))):
        o = ico("pedra%d" % i, rock, loc, s, 2, 0.05)
        o.data.materials.append(vein)
        o.data.materials.append(rust)
        for p in o.data.polygons:
            r = rng.random()
            p.material_index = 1 if r < 0.20 else (2 if r < 0.30 else 0)


def metal():
    steel = flat_material("aco", "#79818c", 0.48, 0.55)
    for i, loc in enumerate(((-0.24, 0.0, 0.0), (0.24, 0.02, 0.0), (0.0, 0.0, 0.19))):
        box("lingote%d" % i, steel, (0.40, 0.86, 0.18), loc, (0, 0, math.radians(rng.uniform(-5, 5))), 0.002, top_scale=0.72, bevel=0.018)


def tool():
    handle = flat_material("cabo", "#80522c", 0.65)
    iron = flat_material("ferro", "#6c727b", 0.38, 0.85)
    edge = flat_material("fio", "#b9c2cc", 0.28, 0.9)
    wrap = flat_material("couro", "#4a2b1b", 0.7)
    ang = math.radians(42)
    d = V((math.sin(ang), 0, math.cos(ang)))
    cyl("cabo_martelo", handle, 0.045, 0.045, 1.15, 8, (0, 0, 0), (0, ang, 0))
    box("cabeca", iron, (0.44, 0.17, 0.17), d * 0.55, (0, ang, 0), 0.004, bevel=0.025)
    cyl("empunhadura", wrap, 0.056, 0.056, 0.30, 8, d * -0.42, (0, ang, 0))
    d2 = V((-math.sin(ang), 0, math.cos(ang)))
    cyl("cabo_machado", handle, 0.045, 0.045, 1.10, 8, (0, 0.09, 0), (0, -ang, 0))
    box("olho", iron, (0.12, 0.13, 0.20), d2 * 0.50 + V((0, 0.09, 0)), (0, -ang, 0), 0.003, bevel=0.015)
    bm = bmesh.new()
    pts = [(-0.05, 0.09), (-0.30, 0.17), (-0.34, -0.15), (-0.05, -0.08)]
    front = [bm.verts.new((x, -0.035, z)) for x, z in pts]
    back = [bm.verts.new((x, 0.035, z)) for x, z in pts]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    blade = obj_from_bm(bm, "lamina", edge)
    blade.location = d2 * 0.50 + V((0, 0.09, 0))
    blade.rotation_euler = (0, -ang, 0)
    cyl("empunhadura2", wrap, 0.056, 0.056, 0.28, 8, d2 * -0.40 + V((0, 0.09, 0)), (0, -ang, 0))


def wool():
    white = flat_material("la", "#ece6d8", 0.95)
    shade = flat_material("la_sombra", "#d9d0bd", 0.95)
    rope = flat_material("corda", "#8a5a33", 0.8)
    spots = [(0, 0, 0, 0.34), (-0.30, 0.02, -0.06, 0.25), (0.30, 0.0, -0.05, 0.26), (-0.14, -0.02, 0.22, 0.23), (0.16, 0.02, 0.21, 0.24),
             (0.02, -0.22, -0.08, 0.24), (-0.20, -0.18, 0.06, 0.18), (0.22, -0.18, 0.05, 0.19), (0.0, 0.18, 0.10, 0.25)]
    for i, (x, y, z, r) in enumerate(spots):
        ico("tufo%d" % i, white if i % 3 else shade, (x, y, z), (r, r, r * 0.9), 2, 0.025)


def fabric():
    blue = flat_material("pano", "#2e6791", 0.85)
    dark = flat_material("pano_escuro", "#224d6e", 0.85)
    pale = flat_material("pano_borda", "#d8c08a", 0.85)
    rot = (0, math.radians(90), 0)
    cyl("rolo", blue, 0.26, 0.26, 1.0, 14, (0, 0, 0), rot, 0.004)
    for i, r in enumerate((0.19, 0.12, 0.055)):
        cyl("volta%d" % i, dark if i % 2 == 0 else blue, r, r, 0.012 + i * 0.006, 14, (0.505 + i * 0.004, 0, 0), rot)
    box("ponta", blue, (0.96, 0.34, 0.045), (0, -0.33, -0.235), (math.radians(4), 0, 0), 0.006, bevel=0.012)
    box("barra", pale, (0.965, 0.07, 0.052), (0, -0.46, -0.238), (math.radians(4), 0, 0), 0.002, bevel=0.01)
    for x in (-0.27, 0.27):
        cyl("fita%s" % (x > 0), pale, 0.268, 0.268, 0.055, 14, (x, 0, 0), rot)


def coin():
    gold = flat_material("ouro", "#f6c445", 0.34, 0.45)
    deep = flat_material("ouro_fundo", "#d59a22", 0.4, 0.45)
    for i in range(5):
        cyl("moeda%d" % i, gold, 0.30, 0.30, 0.07, 18, (rng.uniform(-0.02, 0.02), rng.uniform(-0.02, 0.02), i * 0.078))
        cyl("aro%d" % i, deep, 0.22, 0.22, 0.072, 18, (0, 0, i * 0.078 + 0.002))
    cyl("solta", gold, 0.30, 0.30, 0.07, 18, (0.43, -0.20, 0.14), (math.radians(72), 0, math.radians(18)))
    cyl("solta_aro", deep, 0.19, 0.19, 0.085, 18, (0.43, -0.20, 0.14), (math.radians(72), 0, math.radians(18)))
