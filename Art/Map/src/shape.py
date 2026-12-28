"""Builds meshes in Roblox axes (x right, y up, front = -z), one stud per unit."""
import json, math, random
from pathlib import Path
import bpy
from mathutils import Matrix, Vector

ART = Path(__file__).resolve().parent.parent
BOARD, STRIPS = 16, 8 # the timber sheet is 16 studs long and holds 8 strips
END, ROPE = 6, 7
PLAIN = {"cloth": (0.33, 0.29, 0.22, 1), "straw": (0.42, 0.31, 0.11, 1)} # no image: a material of Roblox
V = Vector

def at(x=0, y=0, z=0, turn=0, pitch=0, roll=0):
    """turn, pitch and roll in degrees, in the order of CFrame.Angles(0, turn, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, roll)"""
    r = math.radians
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(r(turn), 4, "Y") @ Matrix.Rotation(r(pitch), 4, "X") @ Matrix.Rotation(r(roll), 4, "Z")

class Mesh:
    def __init__(self, name, texture, seed=1):
        self.name, self.texture, self.rng = name, texture, random.Random(seed)
        self.verts, self.faces, self.uvs, self.smooth, self.normals = [], [], [], [], []

    def face(self, points, uvs, smooth=False, normal=None):
        n = len(self.verts)
        self.verts += [V(p) for p in points]; self.faces.append(list(range(n, n + len(points))))
        self.uvs.append(uvs); self.smooth.append(smooth); self.normals.append(normal)

    def strip(self, k, v):
        return 1 - (k + 0.03 + 0.94 * v) / STRIPS # strip 0 is at the top of the image

    def board(self, m, size, kind=None, taper=0.0):
        """a plank whose grain runs along its longest side; taper makes one end narrower"""
        w, h, d = (s / 2 for s in size)
        long = max(range(3), key=lambda i: size[i])
        k = self.rng.randrange(6) if kind is None else kind
        shift = self.rng.random()
        corner = [V((x * w, y * h, z * d)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        if taper:
            wide = max((i for i in range(3) if i != long), key=lambda i: size[i])
            for c in corner:
                if c[long] > 0: c[wide] *= 1 - taper
        for axis, quads in ((0, ([0, 1, 3, 2], [4, 6, 7, 5])), (1, ([0, 4, 5, 1], [2, 3, 7, 6])), (2, ([0, 2, 6, 4], [1, 5, 7, 3]))):
            for quad in quads:
                pts = [corner[i] for i in quad]
                if axis == long:
                    a, b = [i for i in range(3) if i != axis]
                    uv = [(p[a] / BOARD, self.strip(END, 0.5 + max(-0.5, min(0.5, p[b] / 2)))) for p in pts]
                else:
                    across = next(i for i in range(3) if i not in (axis, long))
                    # a thin edge shows only as much of the strip as it is thick
                    part = min(1, size[across] / 1.2)
                    uv = [(p[long] / BOARD + shift, self.strip(k, 0.5 + part * p[across] / size[across])) for p in pts]
                self.face([m @ p for p in pts], uv)

    def tube(self, points, radii, sides, tile=5.0, kind=None, caps=(True, True), lobes=None):
        """a log or branch. Bark unless kind names a strip of the timber sheet"""
        points = [V(p) for p in points]
        rings, length, turn = [], 0, None
        around = max(1, round(2 * math.pi * max(radii) / tile))
        shift, spin = self.rng.random(), self.rng.random() * 6.28
        for i, p in enumerate(points):
            ahead = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            side = (turn - ahead * turn.dot(ahead)) if turn else ahead.cross(V((0.3, 0.2, 1)) if abs(ahead.y) > 0.9 else V((0, 1, 0)))
            turn = side.normalized(); other = ahead.cross(turn)
            if i: length += (p - points[i - 1]).length
            ring = []
            for s in range(sides + 1):
                a = spin + (s % sides) / sides * 2 * math.pi
                r = radii[i] * (lobes(i, a) if lobes else 1)
                ring.append(p + turn * math.cos(a) * r + other * math.sin(a) * r)
            rings.append((ring, length))
        for i in range(len(rings) - 1):
            (r0, l0), (r1, l1) = rings[i], rings[i + 1]
            for s in range(sides):
                u0, u1 = s / sides, (s + 1) / sides
                if kind is None:
                    uv = [(u0 * around, l0 / tile + shift), (u1 * around, l0 / tile + shift), (u1 * around, l1 / tile + shift), (u0 * around, l1 / tile + shift)]
                else:
                    uv = [(l0 / BOARD + shift, self.strip(kind, u0)), (l0 / BOARD + shift, self.strip(kind, u1)), (l1 / BOARD + shift, self.strip(kind, u1)), (l1 / BOARD + shift, self.strip(kind, u0))]
                self.face([r0[s], r0[s + 1], r1[s + 1], r1[s]], uv, True)
        for wanted, (ring, _), flip in ((caps[0], rings[0], True), (caps[1], rings[-1], False)):
            if wanted:
                pts = ring[:-1][::-1] if flip else ring[:-1]
                mid = sum(pts, V((0, 0, 0))) / len(pts)
                uv = [((p - mid).x / tile, (p - mid).z / tile) if kind is None else (0.5 + (p - mid).x / BOARD, self.strip(END, 0.5)) for p in pts]
                self.face(pts, uv)

    def tris(self):
        return sum(len(f) - 2 for f in self.faces)

    def build(self):
        """makes the Blender object, centred like a MeshPart, and returns where its centre belongs"""
        lo = V([min(v[i] for v in self.verts) for i in range(3)]); hi = V([max(v[i] for v in self.verts) for i in range(3)])
        mid = (lo + hi) / 2
        me = bpy.data.meshes.new(self.name)
        blend = lambda p: (p[0], -p[2], p[1])
        me.from_pydata([blend(v - mid) for v in self.verts], [], self.faces)
        layer = me.uv_layers.new(name="UVMap")
        for poly, uv, smooth in zip(me.polygons, self.uvs, self.smooth):
            poly.use_smooth = smooth
            for loop, c in zip(poly.loop_indices, uv): layer.data[loop].uv = c
        if any(n is not None for n in self.normals):
            me.normals_split_custom_set([blend(n) for f, ns in zip(self.faces, self.normals) for n in ns])
        elif any(self.smooth): # weld, so that round things shade as round; flat faces keep their edges
            import bmesh
            bm = bmesh.new(); bm.from_mesh(me)
            for e in bm.edges: e.smooth = True
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
            for e in bm.edges:
                if len(e.link_faces) == 2 and not all(f.smooth for f in e.link_faces): e.smooth = False
            bm.to_mesh(me); bm.free()
        me.materials.append(material(self.texture))
        ob = bpy.data.objects.new(self.name, me); bpy.context.scene.collection.objects.link(ob)
        ob["centre"] = [round(c, 4) for c in mid]; ob["size"] = [round(c, 4) for c in hi - lo]
        return ob

def material(name):
    if name in bpy.data.materials: return bpy.data.materials[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    b = nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.95
    if name in PLAIN:
        b.inputs["Base Color"].default_value = PLAIN[name]
        return m
    t = nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(str(ART / "textures" / f"{name}{'' if name == 'leaves' else '_color'}.png"))
    links.new(t.outputs["Color"], b.inputs["Base Color"])
    if name == "leaves": links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    return m

def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def export(name, objects):
    """geometry only: the images are uploaded once and shared. Prints what blockout.luau needs"""
    (ART / "models").mkdir(exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(ART / "models" / f"{name}.glb"), export_format="GLB", use_selection=True, export_yup=True, export_materials="NONE", export_normals=True)
    for o in objects:
        print("MESH", o.name, "tris", sum(len(p.vertices) - 2 for p in o.data.polygons), "size", list(o["size"]), "centre", list(o["centre"]))

def preview(name, views, res=(1100, 700), samples=24, lamp=None):
    """views: (camera, target) in Roblox axes. Objects must stand where they belong"""
    scene = bpy.context.scene
    blend = lambda p: V((p[0], -p[2], p[1]))
    sun = bpy.data.lights.new("Sun", "SUN"); sun.energy = 4; sun.angle = 0.02
    ob = bpy.data.objects.new("Sun", sun); ob.rotation_euler = (math.radians(48), 0, math.radians(35)); scene.collection.objects.link(ob)
    world = bpy.data.worlds.new("World"); scene.world = world; world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.7, 1, 1); world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8
    bpy.ops.mesh.primitive_plane_add(size=600); g = bpy.data.materials.new("Ground"); g.diffuse_color = (0.1, 0.12, 0.05, 1); g.use_nodes = True
    g.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.09, 0.11, 0.045, 1); bpy.context.object.data.materials.append(g)
    if lamp:
        light = bpy.data.lights.new("Lamp", "POINT"); light.energy = 9000; light.shadow_soft_size = 1
        lo = bpy.data.objects.new("Lamp", light); lo.location = blend(lamp); scene.collection.objects.link(lo)
    cam = bpy.data.cameras.new("Cam"); cam.angle = math.radians(70); co = bpy.data.objects.new("Cam", cam); scene.collection.objects.link(co); scene.camera = co
    r = scene.render; r.engine = "CYCLES"; scene.cycles.samples = samples; scene.cycles.max_bounces = 3; scene.cycles.transparent_max_bounces = 24; scene.view_settings.view_transform = "Standard"
    scene.cycles.use_denoising = True; r.resolution_x, r.resolution_y = res
    for i, (eye, target) in enumerate(views):
        co.location = blend(eye); co.rotation_euler = (blend(target) - blend(eye)).to_track_quat("-Z", "Y").to_euler()
        r.filepath = str(ART / "out" / f"{name}_{i}.png"); bpy.ops.render.render(write_still=True)
