"""blender -b --python build.py -- <Tools|Goods> [draft]
Models one atlas, bakes its textures and writes out/<atlas>.glb and out/<atlas>.blend."""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import models, materials

atlas = sys.argv[sys.argv.index("--") + 1]
draft = "draft" in sys.argv
SIZE = 512 if draft else 1024
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "out")
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
prefs = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
    try:
        prefs.compute_device_type = kind
        prefs.get_devices()
        if any(d.type == kind for d in prefs.devices):
            for d in prefs.devices:
                d.use = True
            sc.cycles.device = "GPU"
            break
    except TypeError:
        pass
print("device", sc.cycles.device)

mats = materials.everything()
obs = [make().build({k: m.mat for k, m in mats.items()}) for make in models.ATLASES[atlas]]
for ob in obs:
    ob.data.calc_loop_triangles()
    print("TRIS", ob.name, len(ob.data.loop_triangles))

# ---- one unwrap for all of them
for ob in obs:
    ob.select_set(True)
bpy.context.view_layer.objects.active = obs[0]
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0)
# a rim can fold over its own wall: those faces get islands of their own
sc.tool_settings.use_uv_select_sync = True
for angle in (30, 12):
    bpy.ops.mesh.select_all(action="DESELECT")
    bpy.ops.uv.select_overlap()
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=0)
bpy.ops.mesh.select_all(action="SELECT")
sc.tool_settings.use_uv_select_sync = False
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.object.mode_set(mode="OBJECT")
for ob in obs:
    uv = ob.data.uv_layers.active.data
    a = np.empty(len(uv) * 2, np.float32)
    uv.foreach_get("uv", a)
    uv.foreach_set("uv", a * ob["density"])
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=.0022, shape_method="CONCAVE")
bpy.ops.object.mode_set(mode="OBJECT")

# ---- a joined copy, spread out so that nothing shades its neighbour
copies = []
for i, ob in enumerate(obs):
    c = ob.copy()
    c.data = ob.data.copy()
    c.location = (i * 12, 0, 0)
    bpy.context.collection.objects.link(c)
    copies.append(c)
bpy.ops.object.select_all(action="DESELECT")
for c in copies:
    c.select_set(True)
bpy.context.view_layer.objects.active = copies[0]
bpy.ops.object.join()
whole = copies[0]
for ob in obs:
    ob.hide_render = True

sc.world = bpy.data.worlds.new("w")
sc.world.light_settings.distance = .7
sc.render.bake.margin = 6


def bake(kind, name, samples, data=True):
    img = bpy.data.images.new(name, SIZE, SIZE, float_buffer=True, is_data=True)
    for m in mats.values():
        node = m.t.nodes.get("target") or m.t.nodes.new("ShaderNodeTexImage")
        node.name, node.image = "target", img
        m.t.nodes.active = node
    sc.cycles.samples = samples
    bpy.ops.object.bake(type=kind)
    a = np.empty(SIZE * SIZE * 4, np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(SIZE, SIZE, 4)[..., :3].copy()


parts = {}
for what in ("color", "rough", "metal"):
    for m in mats.values():
        m.emit(what)
    parts[what] = bake("EMIT", what, 8 if draft else 24)
for m in mats.values():
    m.emit(None)
normal = bake("NORMAL", "normal", 8 if draft else 32)
ao = bake("AO", "ao", 16 if draft else 96)[..., :1]

color = np.clip(parts["color"], 0, 1) * (.38 + .62 * np.clip(ao, 0, 1))
srgb = np.where(color < .0031308, color * 12.92, 1.055 * np.maximum(color, 1e-6) ** (1 / 2.4) - .055)
rough = np.clip(parts["rough"][..., :1] + .12 * (1 - ao), .04, 1)
orm = np.concatenate([np.ones_like(rough), rough, np.clip(parts["metal"][..., :1], 0, 1)], -1)


def save(name, a, space):
    img = bpy.data.images.new(name, SIZE, SIZE, alpha=False)
    img.colorspace_settings.name = space
    img.pixels.foreach_set(np.concatenate([a, np.ones((SIZE, SIZE, 1))], -1).astype(np.float32).ravel())
    img.filepath_raw = os.path.join(OUT, f"{name}.png")
    img.file_format = "PNG"
    img.save()
    return bpy.data.images.load(img.filepath_raw)


ci, ni, oi = save(atlas + "_color", srgb, "sRGB"), save(atlas + "_normal", normal, "Non-Color"), save(atlas + "_orm", orm, "Non-Color")
ni.colorspace_settings.name = oi.colorspace_settings.name = "Non-Color"

# ---- the finished material, one for the whole atlas
fin = bpy.data.materials.new(atlas)
fin.use_nodes = True
t = fin.node_tree
bsdf = t.nodes["Principled BSDF"]
def tex(img):
    n = t.nodes.new("ShaderNodeTexImage")
    n.image = img
    return n.outputs[0]
t.links.new(tex(ci), bsdf.inputs["Base Color"])
nm = t.nodes.new("ShaderNodeNormalMap")
t.links.new(tex(ni), nm.inputs["Color"])
t.links.new(nm.outputs[0], bsdf.inputs["Normal"])
sep = t.nodes.new("ShaderNodeSeparateColor")
t.links.new(tex(oi), sep.inputs[0])
t.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
t.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])

bpy.data.objects.remove(whole)
bpy.ops.object.select_all(action="DESELECT")
info = {}
for ob in obs:
    ob.hide_render = False
    ob.data.materials.clear()
    ob.data.materials.append(fin)
    ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
    for a in ("G", "W"):
        ob.data.attributes.remove(ob.data.attributes[a])
    ob.select_set(True)
    co = np.array([v.co[:] for v in ob.data.vertices])
    lo, hi = co.min(0), co.max(0)
    info[ob.name] = {"size": [round(float(x), 4) for x in hi - lo], "centre": [round(float(x), 4) for x in (hi + lo) / 2], "tris": len(ob.data.loop_triangles)}
json.dump(info, open(os.path.join(OUT, atlas + ".json"), "w"), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, atlas + ".blend"))
# the game's axes are already y up
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, atlas + ".glb"), use_selection=True, export_yup=False, export_format="GLB")
print("DONE", atlas, sum(i["tris"] for i in info.values()))
