"""Cena, câmera, luz e materiais da arte provisória da interface (usado por render_inventory_art.py)."""
import math

import bpy
import mathutils

# ------------------------------------------------------------------ câmera, luz e materiais
V = mathutils.Vector


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_to_linear(c):
    return tuple(((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c)


def hex_color(h):
    h = h.lstrip("#")
    return srgb_to_linear(tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))) + (1.0,)


def flat_material(name, hexcolor, rough=0.7, metal=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = hex_color(hexcolor)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def vcol_material(name="vcol", attr="Color", rough=0.55, metal=0.15):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    a = nt.nodes.new("ShaderNodeAttribute")
    a.attribute_name = attr
    nt.links.new(a.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o, do_unlink=True)
    return [o for o in bpy.data.objects if o not in before]


def use_vcol(objs, rough=0.55, metal=0.15):
    mat = vcol_material(rough=rough, metal=metal)
    for o in objs:
        if o.type == "MESH" and o.data.color_attributes:
            o.data.materials.clear()
            o.data.materials.append(mat)
            for p in o.data.polygons:
                p.use_smooth = False


def meshes():
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.hide_render]


def world_points():
    deps = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in meshes():
        ev = o.evaluated_get(deps)
        me = ev.to_mesh()
        pts.extend(ev.matrix_world @ v.co for v in me.vertices)
        ev.to_mesh_clear()
    return pts


def sun(name, direction, strength, hexcolor, angle=8.0):
    d = bpy.data.lights.new(name, "SUN")
    d.energy = strength
    d.color = hex_color(hexcolor)[:3]
    d.angle = math.radians(angle)
    o = bpy.data.objects.new(name, d)
    bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = V(direction).normalized().to_track_quat("Z", "Y").to_euler()
    return o


def setup(width, height, samples=96, key=3.2, fill=1.1, rim=3.0, ambient=0.55, key_hex="#fff0dc", fill_hex="#cfe0ff", rim_hex="#ffffff"):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "METAL"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception as exc:  # sem GPU: CPU
        print("sem GPU:", exc)
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x = width
    sc.render.resolution_y = height
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_color("#8a8f99")
    bg.inputs["Strength"].default_value = ambient
    sun("key", (-0.55, -0.75, 0.65), key, key_hex, 12)
    sun("fill", (0.8, -0.55, 0.15), fill, fill_hex, 30)
    sun("rim", (0.35, 0.75, 0.55), rim, rim_hex, 5)


def camera(azimuth=25.0, elevation=12.0, margin=0.08, shift_y=0.0):
    pts = world_points()
    az, el = math.radians(azimuth), math.radians(elevation)
    forward = V((-math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), -math.sin(el)))
    right = forward.cross(V((0, 0, 1))).normalized()
    up = right.cross(forward).normalized()
    xs = [p.dot(right) for p in pts]
    ys = [p.dot(up) for p in pts]
    zs = [p.dot(forward) for p in pts]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    w, h = max(xs) - min(xs), max(ys) - min(ys)
    sc = bpy.context.scene
    rx, ry = sc.render.resolution_x, sc.render.resolution_y
    aspect = rx / ry
    scale = max(w / aspect, h) if rx < ry else max(w, h * aspect)
    scale *= (1 + 2 * margin)
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = scale
    ob = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(ob)
    sc.camera = ob
    dist = (max(zs) - min(zs)) + 10
    center = right * cx + up * (cy + shift_y) + forward * (min(zs) + max(zs)) / 2
    ob.location = center - forward * dist
    ob.rotation_euler = forward.to_track_quat("-Z", "Y").to_euler()
    return ob


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("OK", path)
