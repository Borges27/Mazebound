"""Renders the leaf sheet: four different leafy twigs in a 2 x 2 grid, each growing up from the middle of its bottom edge.
Run from Art/Map: blender -b --factory-startup --python src/leaves.py    (then python src/textures.py leaves)"""
import math, random
from pathlib import Path
import bpy
from mathutils import Euler, Matrix, Vector

rng = random.Random(12)
CELL = 8
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def material(name, color, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    return m
greens = [material("L0", (0.05, 0.085, 0.02), 0.6), material("L1", (0.07, 0.115, 0.026), 0.6), material("L2", (0.1, 0.15, 0.035), 0.6),
          material("L3", (0.15, 0.19, 0.05), 0.65), material("Dry", (0.17, 0.12, 0.045), 0.8)]
vein, bark = material("Vein", (0.17, 0.21, 0.09), 0.7), material("Twig", (0.075, 0.055, 0.038), 0.9)

# half outline of an oak leaf: round lobes, widest past the middle
HALF = [(0, 0), (0.07, 0.1), (0.17, 0.2), (0.12, 0.29), (0.27, 0.41), (0.19, 0.49), (0.33, 0.62), (0.23, 0.71), (0.27, 0.83), (0.13, 0.93), (0, 1.0)]
def leaf_mesh(index, mat, wide):
    verts, faces, mats = [], [], []
    n = len(HALF)
    drop = lambda x, y: -0.3 * abs(x) - 0.25 * y * y
    for x, y in HALF:
        verts += [(0, y, drop(0, y)), (x * wide, y, drop(x, y)), (-x * wide, y, drop(x, y))]
    for i in range(n - 1):
        a, b = i * 3, i * 3 + 3
        faces += [[a, a + 1, b + 1, b], [a, b, b + 2, a + 2]]; mats += [0, 0]
    v = len(verts)
    verts += [(-0.016, -0.12, 0.012), (0.016, -0.12, 0.012), (0.004, 0.9, -0.19), (-0.004, 0.9, -0.19)]
    faces.append([v, v + 1, v + 2, v + 3]); mats.append(1)
    me = bpy.data.meshes.new(f"Leaf{index}"); me.from_pydata(verts, [], faces); me.validate()
    me.materials.append(mat); me.materials.append(vein)
    if len(me.polygons) == len(mats):
        for p, k in zip(me.polygons, mats): p.material_index = k
    return me
leaves = [leaf_mesh(i, m, w) for i, m in enumerate(greens) for w in (1.0, 1.3)]
WEIGHTS = [5, 5, 7, 7, 6, 6, 2.5, 2.5, 0.25, 0.25]

def leaf(at, heading, size):
    ob = bpy.data.objects.new("leaf", rng.choices(leaves, WEIGHTS)[0]); scene.collection.objects.link(ob)
    turn = Matrix.Rotation(heading - math.pi / 2, 4, "Z") @ Euler((rng.gauss(0.1, 0.4), rng.gauss(0, 0.45), 0)).to_matrix().to_4x4()
    ob.matrix_world = Matrix.Translation(Vector((at[0], at[1], rng.uniform(0.1, 1.2)))) @ turn @ Matrix.Scale(size, 4)

def stem(points, thick):
    c = bpy.data.curves.new("stem", "CURVE"); c.dimensions = "3D"; c.bevel_depth = thick; c.bevel_resolution = 1
    s = c.splines.new("POLY"); s.points.add(len(points) - 1)
    for i, p in enumerate(points):
        s.points[i].co = (*p, 0.1, 1); s.points[i].radius = 1 - 0.75 * i / len(points)
    c.materials.append(bark); scene.collection.objects.link(bpy.data.objects.new("stem", c))

def twig(ox, oy, x, y, heading, length, thick, level):
    points, gone, bend, side = [], 0, 0, rng.choice((-1, 1))
    while gone < length:
        points.append((x, y))
        bend = bend * 0.8 + rng.gauss(0, 0.05)
        x += math.cos(heading + bend) * 0.2; y += math.sin(heading + bend) * 0.2; gone += 0.2
        if math.hypot((x - ox) / 3.1, (y - oy - 4) / 3.4) > 1 and y - oy > 1: # an uneven oval, not the square of the cell
            break
        if gone > (1.1 if level == 0 else 0.3): # leaves on alternate sides, close together at the tip
            for _ in range(2 if gone > length * 0.75 else rng.choice((0, 1, 1))):
                side = -side
                size = rng.uniform(0.7, 1.1)
                angle = heading + bend + side * rng.uniform(0.5, 1.2)
                tx, ty = x + math.cos(angle) * size - ox, y + math.sin(angle) * size - oy
                if abs(tx) < CELL / 2 - 0.12 and 0.1 < ty < CELL - 0.12:
                    leaf((x, y), angle, size)
        if level < 2 and gone > 0.8 and rng.random() < (0.3 if level == 0 else 0.13):
            twig(ox, oy, x, y, heading + bend + rng.choice((-1, 1)) * rng.uniform(0.45, 1.0), length * rng.uniform(0.35, 0.55), thick * 0.6, level + 1)
    if len(points) > 1:
        stem(points, thick)

for i in range(4):
    ox, oy = (i % 2 - 0.5) * CELL, (i // 2 - 1) * CELL
    twig(ox, oy, ox, oy, math.pi / 2, CELL * 0.92, 0.085, 0)

camera = bpy.data.cameras.new("Camera"); camera.type = "ORTHO"; camera.ortho_scale = CELL * 2
ob = bpy.data.objects.new("Camera", camera); ob.location = (0, 0, 30); scene.collection.objects.link(ob); scene.camera = ob
sun = bpy.data.lights.new("Sun", "SUN"); sun.energy = 2.2; sun.angle = 0.9
ob = bpy.data.objects.new("Sun", sun); ob.rotation_euler = (math.radians(-25), math.radians(10), 0); scene.collection.objects.link(ob)
world = bpy.data.worlds.new("World"); scene.world = world; world.use_nodes = True
back = world.node_tree.nodes["Background"]
back.inputs["Color"].default_value = (1, 1, 1, 1); back.inputs["Strength"].default_value = 1.5
r = scene.render; r.engine = "CYCLES"; scene.cycles.samples = 24; scene.cycles.max_bounces = 3; scene.cycles.use_denoising = False
r.film_transparent = True; scene.view_settings.view_transform = "Standard"
r.resolution_x = r.resolution_y = 1024
r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"
r.filepath = str(Path(__file__).resolve().parent.parent / "out" / "leaves.png")
bpy.ops.render.render(write_still=True)
print("LEAVES", sum(o.name.startswith("leaf") for o in scene.objects))
