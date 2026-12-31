"""Modelling kit for the props. Everything is in the game's own axes: y up, tools pointing along -z from the fist.
A Prop is a list of pieces; each vertex also carries G, the coordinates its material is drawn in, and W, how worn it is."""
import math, random
import bpy, bmesh
from mathutils import Vector, Matrix

TAU = math.tau


class Prop:
    def __init__(self, name, density=1.0, seed=1):
        self.name, self.density = name, density
        self.v, self.f, self.m, self.g, self.w, self.mats = [], [], [], [], [], []
        self.rng = random.Random(seed)

    def add(self, verts, faces, mat, g, w=None, closed=True, at=None):
        """One piece. A closed one gets its faces turned outwards; an open one keeps the order it was given."""
        verts = [Vector(p) for p in verts]
        if at is not None:
            verts = [at @ p for p in verts]
        if closed:
            bm = bmesh.new()
            vs = [bm.verts.new(p) for p in verts]
            fs = [bm.faces.new([vs[i] for i in f]) for f in faces]
            bm.verts.index_update()
            bmesh.ops.recalc_face_normals(bm, faces=fs)
            if bm.calc_volume(signed=True) < 0:
                bmesh.ops.reverse_faces(bm, faces=fs)
            faces = [[v.index for v in f.verts] for f in fs]
            bm.free()
        base = len(self.v)
        if mat not in self.mats:
            self.mats.append(mat)
        off = Vector((0, 0, self.rng.random() * 40))
        self.v += verts
        self.g += [Vector(x) + off for x in g]
        self.w += w or [0.0] * len(verts)
        self.f += [[i + base for i in f] for f in faces]
        self.m += [self.mats.index(mat)] * len(faces)

    def body(self, verts, groups, g, at=None):
        """A closed piece of several materials: groups = [(faces, material, g)], its corners not shared between them."""
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in verts]
        fs = [bm.faces.new([vs[i] for i in f]) for faces, _, _ in groups for f in faces]
        bm.verts.index_update()
        bmesh.ops.recalc_face_normals(bm, faces=fs)
        if bm.calc_volume(signed=True) < 0:
            bmesh.ops.reverse_faces(bm, faces=fs)
        out = [[v.index for v in f.verts] for f in fs]
        bm.free()
        for faces, mat, own in groups:
            mine, out = out[:len(faces)], out[len(faces):]
            used = sorted({i for f in mine for i in f})
            to = {i: k for k, i in enumerate(used)}
            self.add([verts[i] for i in used], [[to[i] for i in f] for f in mine], mat, [(own or g)[i] for i in used], closed=False, at=at)

    def sweep(self, path, mat, sides=10, up=(0, 1, 0), power=2.0, caps=None, wear=None, at=None, wobble=0.0, turn=0.0):
        """A tube through path = [(x, y, z, half width, half height)]. caps: material of the ends, or None for the same."""
        pts = [Vector(p[:3]) for p in path]
        rings, g, w, run = [], [], [], 0.0
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            n = Vector(up) - Vector(up).dot(t) * t
            n.normalize()
            b = t.cross(n)
            run += (p - pts[i - 1]).length if i else 0
            a, h = path[i][3], path[i][4]
            for k in range(sides):
                an = TAU * (k + 0.5) / sides + turn
                c, s = math.cos(an), math.sin(an)
                c, s = math.copysign(abs(c) ** (2 / power), c), math.copysign(abs(s) ** (2 / power), s)
                r = 1 + wobble * (self.rng.random() - 0.5)
                rings.append(p + b * (a * c * r) + n * (h * s * r))
                g.append((a * c, h * s, run))
                w.append(wear[i] if wear else 0.0)
        n = len(pts)
        faces = [[i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k]
                 for i in range(n - 1) for k in range(sides)]
        ends = [list(range(sides)), list(range((n - 1) * sides, n * sides))]
        if caps is None or caps == mat:
            self.add(rings, faces + ends, mat, g, w, True, at)
        else:
            # one closed body to get the directions right, then the ends in their own material
            self.add(rings, faces + ends, mat, g, w, True, at)
            other = len(self.mats) if caps not in self.mats else self.mats.index(caps)
            if caps not in self.mats:
                self.mats.append(caps)
            for f, end in ((len(self.f) - 2, 0), (len(self.f) - 1, 1)):
                idx = self.f[f]
                new = []
                for i in idx:
                    new.append(len(self.v))
                    self.v.append(self.v[i].copy())
                    q = self.g[i]
                    self.g.append(Vector((q.x, q.y, 7.0 + end)))
                    self.w.append(self.w[i])
                # a centre vertex keeps the rings of the wood round
                mid = len(self.v)
                self.v.append(sum((self.v[i] for i in new), Vector()) / len(new))
                self.g.append(Vector((0, 0, 7.0 + end)))
                self.w.append(0.0)
                self.f[f] = [new[0], new[1], mid]
                self.m[f] = other
                for k in range(1, len(new)):
                    self.f.append([new[k], new[(k + 1) % len(new)], mid])
                    self.m.append(other)

    def revolve(self, profile, mat, seg=20, axis="y", at=None, wear=None, arc=None, gscale=None, closed=True, bump=None):
        """profile = [(radius, height)] from the bottom outside, over the rim, to the inside. gscale: G in (turns, height)."""
        a0, a1 = arc or (0, TAU)
        full = arc is None
        cols = seg if full else seg + 1
        verts, g, w, faces, idx, run = [], [], [], [], [], 0.0
        for i, (r, h) in enumerate(profile):
            if i:
                run += math.hypot(r - profile[i - 1][0], h - profile[i - 1][1])
            row = []
            for k in range(1 if r < 1e-6 else cols):
                an = a0 + (a1 - a0) * k / seg
                q = r * (bump(an, h) if bump else 1)
                p = (q * math.cos(an), h, q * math.sin(an)) if axis == "y" else (q * math.cos(an), q * math.sin(an), h)
                row.append(len(verts))
                verts.append(p)
                g.append((q * math.cos(an), q * math.sin(an), run) if not gscale else (math.cos(an) * gscale, math.sin(an) * gscale, h))
                w.append(wear[i] if wear else 0.0)
            idx.append(row)
        for a, b in zip(idx, idx[1:]):
            n = max(len(a), len(b))
            for k in range(n if full else n - 1):
                j = (k + 1) % n if full else k + 1
                quad = [a[k % len(a)], a[j % len(a)], b[j % len(b)], b[k % len(b)]]
                quad = list(dict.fromkeys(quad))
                if len(quad) > 2:
                    faces.append(quad[::-1] if axis == "y" else quad)
        self.add(verts, faces, mat, g, w, closed, at)

    def disc(self, r, y, mat, seg=16, rings=3, height=None, at=None):
        """A surface that looks up: stew, water, what fills a basket."""
        verts, g, faces = [(0, y + (height(0, 0) if height else 0), 0)], [(0, 0, 0)], []
        for i in range(1, rings + 1):
            for k in range(seg):
                an = TAU * k / seg
                x, z = r * i / rings * math.cos(an), r * i / rings * math.sin(an)
                verts.append((x, y + (height(x, z) if height else 0), z))
                g.append((x, z, 0))
        for k in range(seg):
            j = (k + 1) % seg
            faces.append([0, 1 + j, 1 + k])
            for i in range(rings - 1):
                a, b = 1 + i * seg, 1 + (i + 1) * seg
                faces.append([a + k, a + j, b + j, b + k])
        self.add(verts, faces, mat, g, closed=False, at=at)

    def ball(self, centre, radii, mat, seg=10, rings=7, lump=0.0, at=None):
        rot = Matrix.Translation(centre) @ (at or Matrix())
        ph = [self.rng.random() * 9 for _ in range(4)]
        prof = [(math.sin(math.pi * i / rings), -math.cos(math.pi * i / rings)) for i in range(rings + 1)]
        prof[0], prof[-1] = (0, -1), (0, 1)
        scale = Matrix.Diagonal((*radii, 1))
        self.revolve(prof, mat, seg, at=rot @ scale, bump=(lambda an, h: 1 + lump * (math.sin(an * 2 + ph[0] + h * 2) + math.sin(an * 3 + ph[1] - h * 3)) / 2) if lump else None)

    def plate(self, outline, thick, mat, holes=(), bevel=0.0, smooth=False, res=2, wear=None):
        """A flat shape in the (z, y) plane, given a thickness along x."""
        curve = bpy.data.curves.new("p", "CURVE")
        curve.dimensions, curve.fill_mode = "2D", "BOTH"
        curve.extrude, curve.bevel_depth, curve.bevel_resolution = thick / 2 - bevel, bevel, 1 if bevel else 0
        for poly in (outline, *holes):
            s = curve.splines.new("BEZIER" if smooth else "POLY")
            pts = s.bezier_points if smooth else s.points
            pts.add(len(poly) - 1)
            for p, (z, y) in zip(pts, poly):
                if smooth:
                    p.co = (z, y, 0)
                    p.handle_left_type = p.handle_right_type = "AUTO"
                else:
                    p.co = (z, y, 0, 1)
            s.use_cyclic_u = True
            s.resolution_u = res
        ob = bpy.data.objects.new("p", curve)
        bpy.context.collection.objects.link(ob)
        me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bmesh.ops.dissolve_limit(bm, angle_limit=0.01, verts=bm.verts, edges=bm.edges)
        bm.verts.index_update()
        verts = [(v.co.z, v.co.y, v.co.x) for v in bm.verts]
        faces = [[v.index for v in f.verts] for f in bm.faces]
        bm.free()
        bpy.data.objects.remove(ob)
        self.add(verts, faces, mat, [(x, y, z) for x, y, z in verts], [wear(y, z) if wear else 0.0 for x, y, z in verts])

    def leaf(self, base, way, length, width, mat="leaf", droop=0.35):
        way = Vector(way).normalized()
        side = way.cross(Vector((self.rng.random() - 0.5, 1, self.rng.random() - 0.5))).normalized()
        up = side.cross(way)
        base = Vector(base)
        prof = [(0, 0.12), (0.35, 1), (0.7, 0.75), (1, 0)]
        verts, g = [], []
        for t, wd in prof:
            c = base + way * (length * t) + up * (0.12 * length * math.sin(math.pi * t) - droop * length * t * t)
            for s in ((-1, 0, 1) if wd else (0,)):
                verts.append(c + side * (s * width / 2 * wd) + up * (abs(s) * width * 0.18))
                g.append((s * wd, t * 3, 0))
        f = []
        for i in range(2):
            a, b = i * 3, i * 3 + 3
            f += [[a, a + 1, b + 1, b], [a + 1, a + 2, b + 2, b + 1]]
        f += [[6, 7, 9], [7, 8, 9]]
        self.add(verts, f, mat, g, closed=False)
        self.add([v - up * 0.004 for v in verts], [x[::-1] for x in f], mat, g, closed=False)

    def build(self, materials):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(self.v, [], self.f)
        for m in self.mats:
            me.materials.append(materials[m])
        me.polygons.foreach_set("material_index", self.m)
        a = me.attributes.new("G", "FLOAT_VECTOR", "POINT")
        a.data.foreach_set("vector", [c for p in self.g for c in p])
        a = me.attributes.new("W", "FLOAT", "POINT")
        a.data.foreach_set("value", self.w)
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(38))
        # round things stay round however few faces they have
        soft = {i for i, m in enumerate(self.mats) if m in ("berry", "potato", "cabbage", "carrot", "water")}
        bm = bmesh.new()
        bm.from_mesh(me)
        for e in bm.edges:
            if e.link_faces and all(f.material_index in soft for f in e.link_faces):
                e.smooth = True
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(self.name, me)
        ob["density"] = self.density
        bpy.context.collection.objects.link(ob)
        return ob


def around(axis, angle):
    return Matrix.Rotation(angle, 4, axis)


def move(x, y, z):
    return Matrix.Translation((x, y, z))
