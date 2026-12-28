"""Renders one ivy card with transparency. Run from Art/Map:
blender -b --factory-startup --python src/ivy.py -- <hang|climb|clump> <seed>
The card is 20 x 32 studs (clump: 14 x 14). Every leaf is a real, folded, five-lobed leaf on a stem."""
import math, random, sys
from pathlib import Path
import bpy
from mathutils import Euler, Matrix, Vector

kind, seed = sys.argv[-2], int(sys.argv[-1])
rng = random.Random(seed)
W, H = (14, 14) if kind == "clump" else (20, 32)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def material(name, color, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    return m

# old leaves dark, young ones light, a few dead
greens = [material("L0", (0.022, 0.05, 0.012), 0.5), material("L1", (0.034, 0.075, 0.016), 0.5), material("L2", (0.052, 0.1, 0.022), 0.5),
          material("L3", (0.09, 0.14, 0.032), 0.55), material("Dead", (0.12, 0.07, 0.03), 0.8)]
vein, bark = material("Vein", (0.12, 0.17, 0.07), 0.6), material("Bark", (0.05, 0.036, 0.024), 0.9)

# half outline of an ivy leaf, from the stalk to the tip: (across, along)
HALF = [(0, 0.0), (0.16, -0.1), (0.4, -0.06), (0.36, 0.12), (0.56, 0.34), (0.3, 0.42), (0.2, 0.62), (0.0, 1.0)]
def leaf_mesh(index, mat, wide):
    verts, faces, mats = [], [], []
    rib = [(0, y, 0.0) for y in (0.0, 0.2, 0.42, 0.66, 1.0)]
    verts += rib
    for side in (1, -1):
        base = len(verts)
        verts += [(side * x * wide, y, -abs(x) * 0.32 - 0.22 * y * y) for x, y in HALF[1:-1]]
        b = base
        for f in ([0, b, b + 1, 1], [1, b + 1, b + 2], [1, b + 2, b + 3, 2], [2, b + 3, b + 4], [2, b + 4, b + 5, 3], [3, b + 5, 4]):
            faces.append(f if side == 1 else f[::-1]); mats.append(0)
    verts = [(x, y, z if i >= 5 else -0.22 * y * y) for i, (x, y, z) in enumerate(verts)]
    v = len(verts) # pale midrib
    verts += [(-0.018, 0, 0.012), (0.018, 0, 0.012), (0.004, 0.85, -0.15), (-0.004, 0.85, -0.15)]
    faces.append([v, v + 1, v + 2, v + 3]); mats.append(1)
    me = bpy.data.meshes.new(f"Leaf{index}"); me.from_pydata(verts, [], faces)
    me.materials.append(mat); me.materials.append(vein)
    for p, k in zip(me.polygons, mats):
        p.material_index = k
    return me
leaves = [leaf_mesh(i, m, w) for i, m in enumerate(greens) for w in (1.0, 1.25)]
WEIGHTS = [5, 5, 7, 7, 5, 5, 2.2, 2.2, 0.35, 0.35]

def leaf(at, down, size, depth):
    ob = bpy.data.objects.new("leaf", rng.choices(leaves, WEIGHTS)[0]); scene.collection.objects.link(ob)
    # leaves face out and up to the light and hang with the tip down
    turn = Matrix.Rotation(down + rng.gauss(0, 0.5), 4, "Z") @ Euler((rng.gauss(0.45, 0.25), rng.gauss(0, 0.3), 0)).to_matrix().to_4x4()
    ob.matrix_world = Matrix.Translation(Vector((at[0], at[1], depth))) @ turn @ Matrix.Scale(size, 4)

def stem(points, thick):
    c = bpy.data.curves.new("stem", "CURVE"); c.dimensions = "3D"; c.bevel_depth = thick; c.bevel_resolution = 1
    s = c.splines.new("POLY"); s.points.add(len(points) - 1)
    for i, p in enumerate(points):
        s.points[i].co = (*p, 1); s.points[i].radius = 1 - 0.75 * i / len(points)
    c.materials.append(bark); scene.collection.objects.link(bpy.data.objects.new("stem", c))

def shoot(x, y, heading, length, thick, density, branch):
    """one shoot that wanders, carrying leaves on both sides and side shoots"""
    points, travelled, bend = [], 0, 0
    while travelled < length:
        points.append((x, y, 0.1 + 0.25 * travelled / length))
        bend = bend * 0.8 + rng.gauss(0, 0.09); angle = heading + bend
        x += math.cos(angle) * 0.3; y += math.sin(angle) * 0.3; travelled += 0.3
        if not (0.5 < x + W / 2 < W - 0.5 and 0.5 < y + H / 2 < H - 0.4):
            break
        young = travelled / length
        for _ in range(density):
            if rng.random() < 0.8:
                spread = 1.0 * (1 - 0.65 * young)
                leaf((x + rng.gauss(0, spread), y + rng.gauss(0, spread * 0.7)), math.pi, rng.uniform(0.75, 1.3) * (1 - 0.4 * young), rng.uniform(0.2, 1.3 - 0.7 * young))
        if branch and rng.random() < 0.09:
            shoot(x, y, angle + rng.choice((-1, 1)) * rng.uniform(0.4, 0.9), length * rng.uniform(0.2, 0.45), thick * 0.6, density, False)
    if len(points) > 1:
        stem(points, thick)

if kind == "hang": # falls from the top of the wall in uneven tails
    for i in range(19):
        x = -W / 2 + 1.6 + (W - 3.2) * i / 18 + rng.gauss(0, 0.3)
        body = 1 - abs(x) / (W / 2) * 0.55
        shoot(x, H / 2 - 0.5, -math.pi / 2 + rng.gauss(0, 0.06), H * body * rng.uniform(0.35, 0.98), 0.09, 4, False)
elif kind == "climb": # fans out from a few old stems at the foot of the wall
    for i in range(9):
        x = rng.gauss(0, 2.2)
        shoot(x, -H / 2 + 0.6, math.pi / 2 - x * 0.05 + rng.gauss(0, 0.2), H * rng.uniform(0.45, 0.97), 0.16, 4, True)
    for i in range(10):
        shoot(rng.uniform(-W / 2 + 1.5, W / 2 - 1.5), -H / 2 + 0.6, math.pi / 2 + rng.gauss(0, 0.3), rng.uniform(3, 11), 0.08, 4, False)
else:
    for i in range(16):
        a = i / 16 * 2 * math.pi + rng.gauss(0, 0.15)
        shoot(rng.gauss(0, 0.7), rng.gauss(0.5, 0.7), a, rng.uniform(2.5, 6), 0.07, 4, False)

camera = bpy.data.cameras.new("Camera"); camera.type = "ORTHO"; camera.ortho_scale = max(W, H)
ob = bpy.data.objects.new("Camera", camera); ob.location = (0, 0, 30); scene.collection.objects.link(ob); scene.camera = ob
sun = bpy.data.lights.new("Sun", "SUN"); sun.energy = 3.2; sun.angle = 0.6
ob = bpy.data.objects.new("Sun", sun); ob.rotation_euler = (math.radians(-38), math.radians(12), 0); scene.collection.objects.link(ob)
world = bpy.data.worlds.new("World"); scene.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1); world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.1
r = scene.render; r.engine = "CYCLES"; scene.cycles.samples = 24; scene.cycles.max_bounces = 3; scene.cycles.use_denoising = False
r.film_transparent = True; scene.view_settings.view_transform = "Standard"
r.resolution_x, r.resolution_y = 1024 * W // max(W, H) , 1024 * H // max(W, H)
r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"
r.filepath = str(Path(__file__).resolve().parent.parent / "out" / f"ivy_{kind}.png")
bpy.ops.render.render(write_still=True)
print("LEAVES", sum(o.name.startswith("leaf") for o in scene.objects))
