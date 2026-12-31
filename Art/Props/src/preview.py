"""blender -b out/<atlas>.blend --python preview.py -- <picture.png> [names...]: the props side by side, each filling its cell."""
import math, sys
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
sc = bpy.context.scene
obs = [o for o in sc.objects if o.type == "MESH" and (len(args) == 1 or o.name in args[1:])]
for o in sc.objects:
    o.hide_render = o not in obs
cols = 4 if len(obs) > 3 else len(obs)
rows = math.ceil(len(obs) / cols)
# y up -> z up, turned to show the side and the top
for i, o in enumerate(obs):
    long = o.dimensions.z > o.dimensions.y * 1.6 and o.dimensions.z > o.dimensions.x * 1.2
    rot = Matrix.Rotation(math.radians(24), 4, "X") @ Matrix.Rotation(math.radians(58 if long else 28), 4, "Y")
    pts = [rot @ v.co for v in o.data.vertices]
    lo, hi = Vector([min(p[k] for p in pts) for k in range(3)]), Vector([max(p[k] for p in pts) for k in range(3)])
    s = .9 / max(hi.x - lo.x, hi.y - lo.y)
    o.matrix_world = Matrix.Translation((i % cols, -(i // cols), 0)) @ Matrix.Scale(s, 4) @ Matrix.Translation(-(lo + hi) / 2) @ rot
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
cam.data.type, cam.data.ortho_scale = "ORTHO", max(cols, rows)
cam.location = ((cols - 1) / 2, -(rows - 1) / 2, 10)
sc.camera = cam
for (x, y, z), e, s in (((-3, 5, 6), 420, 2), ((8, 1, 5), 160, 4), ((2, -8, 6), 90, 5)):
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA"))
    l.data.energy, l.data.size = e, s
    l.location = (x, y, z)
    l.rotation_euler = (Vector(((cols - 1) / 2, -(rows - 1) / 2, 0)) - l.location).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(l)
sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.16, .17, .18, 1)
sc.world.node_tree.nodes["Background"].inputs[1].default_value = 1
sc.render.engine = "CYCLES"
sc.cycles.samples, sc.cycles.use_denoising = 48, True
sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y = 420 * cols, 420 * rows
sc.render.filepath = args[0]
bpy.ops.render.render(write_still=True)
