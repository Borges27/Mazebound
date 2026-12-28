"""Shared by homestead.py and buildings.py: rough carpentry. Everything stands in Roblox axes with its front towards -z."""
import random
from types import SimpleNamespace
from shape import *

LOG, R = 1.5, 0.84 # height and radius of a course of logs

def pieces(length, openings, height):
    """the solid parts of a wall with openings (x0, x1, y0, y1), x from its middle"""
    out, x = [], -length / 2
    for x0, x1, y0, y1 in sorted(openings):
        out.append((x, x0, 0, height))
        if y0 > 0: out.append((x0, x1, 0, y0))
        out.append((x0, x1, y1, height)); x = x1
    out.append((x, length / 2, 0, height))
    return [p for p in out if p[1] - p[0] > 0.05]
def free_x(length, openings, y0, y1):
    """stretches of a wall that are not open between the heights y0 and y1"""
    out, x = [], -length / 2
    for a, b, c, d in sorted(openings):
        if c < y1 - 0.15 and d > y0 + 0.15: out.append((x, a)); x = b
    return [s for s in out + [(x, length / 2)] if s[1] - s[0] > 0.3]
def free_y(height, openings, x):
    hit = next((o for o in openings if o[0] < x < o[1]), None)
    return [(0, height)] if not hit else [s for s in ((0, hit[2]), (hit[3], height)) if s[1] - s[0] > 0.2]
def sides(w, d, inset):
    """the four walls of a room: name, frame with +z looking out, length"""
    return [("front", at(0, 0, -d / 2 + inset, 180), w), ("back", at(0, 0, d / 2 - inset), w), ("right", at(w / 2 - inset, 0, 0, 90), d), ("left", at(-w / 2 + inset, 0, 0, -90), d)]
def window(x, w=5.0, sill=3.6, head=8.2): return (x - w / 2, x + w / 2, sill, head)

def write_boxes(name, solid):
    """puts the solid boxes of a building into the generator, so what you see and what you bump into agree"""
    f = lambda x: f"{round(x, 3) + 0:g}"
    rows = []
    for kind, m, size in solid:
        t, e = m.to_translation(), m.to_euler("ZXY") # CFrame.fromOrientation order
        rows.append("\t{ " + f'"{kind}", ' + ", ".join(f(x) for x in (*t, *size, *(math.degrees(a) for a in e))) + " },")
    path = ART / "studio" / "blockout.luau"
    text = path.read_text(encoding="utf-8")
    end = "-- END OF BOXES\n"; mark = f"BOXES.{name} = {{\n"
    if mark in text:
        i = text.index(mark); text = text[:i] + text[text.index("\n}\n", i) + 3:]
    path.write_text(text.replace(end, mark + "\n".join(rows) + "\n}\n" + end), encoding="utf-8", newline="\n")
    print("BOXES", name, len(rows))

def site(name, seed, one_sheet=False):
    """the tools to build one house: its random numbers, its meshes and its solid boxes. one_sheet puts all timber in one mesh"""
    rng = random.Random(seed); g = rng.gauss; solid = []
    logs, roofs = Mesh(f"{name}_Logs", "bark", 1), Mesh(f"{name}_Roofs", "roof", 4)
    cloth, straw = Mesh(f"{name}_Cloth", "cloth"), Mesh(f"{name}_Straw", "straw")
    if one_sheet:
        walls = floors = poles = inside = Mesh(f"{name}_Boards", "boards", 2)
    else:
        walls, floors, poles, inside = (Mesh(f"{name}_{n}", "boards", s) for n, s in (("Walls", 2), ("Floors", 3), ("Poles", 5), ("Inside", 6)))
    def box(name, m, size): solid.append((name, m.copy(), size))

    def pole(mesh, a, b, r, kind=None, sides=7, bow=0.0, thin=0.88, bark=False):
        a, b = V(a), V(b); mid = a.lerp(b, 0.5) + V((g(0, 1), g(0, 1), g(0, 1))) * bow
        mesh.tube([a, mid, b], [r, r * (1 + thin) / 2 * rng.uniform(0.96, 1.05), r * thin], sides, 5.0, None if bark else (rng.randrange(6) if kind is None else kind))
    def lash(p, axis, r):
        """a few turns of rope round a joint"""
        p, axis = V(p), V(axis).normalized()
        for k in (-1, 0, 1):
            c = p + axis * k * 0.17
            poles.tube([c - axis * 0.09, c + axis * 0.09], [r * 1.16, r * 1.16], 7, 5, ROPE)
    def solid_wall(name, m, length, height, openings, thick):
        for x0, x1, y0, y1 in pieces(length, openings, height):
            box(name, m @ at((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, thick))
    def frame(m, opening, depth, shutter=False):
        """rough boards round an opening; a shutter hangs from the top, propped open with a stick"""
        x0, x1, y0, y1 = opening
        for x in (x0 - 0.05, x1 + 0.05): walls.board(m @ at(x, (y0 + y1) / 2 + 0.1, 0, roll=g(0, 0.7)), (0.35, y1 - y0 + 0.6, depth), 5)
        walls.board(m @ at((x0 + x1) / 2, y1 + 0.1, 0, roll=g(0, 0.8)), (x1 - x0 + 1.4, 0.45, depth + 0.25), 5)
        if y0 > 0: walls.board(m @ at((x0 + x1) / 2, y0 - 0.05, 0.1), (x1 - x0 + 1.0, 0.35, depth + 0.5), 5)
        if shutter:
            w, h, tilt = x1 - x0 + 0.4, y1 - y0 + 0.3, rng.uniform(28, 48)
            hinge = m @ at((x0 + x1) / 2, y1 + 0.3, depth / 2 + 0.12, pitch=-tilt)
            n = max(3, round(w / 1.3))
            for i in range(n): walls.board(hinge @ at(-w / 2 + (i + 0.5) * w / n, -h / 2 + g(0, 0.08), 0), (w / n - 0.06, h + g(0, 0.12), 0.18))
            for y in (0.2, 0.78): walls.board(hinge @ at(0, -h * y, -0.16), (w - 0.3, 0.4, 0.16), 5)
            a = m @ V((x1 - 0.5, y0 + 0.2, depth / 2)); b = hinge @ V((w / 2 - 0.7, -h * 0.9, -0.1)); pole(poles, a, b, 0.09, sides=5)
    def log_room(room, w, d, high, openings):
        """round logs, notched at the corners, with clay pressed between them. openings: side -> list of (x0, x1, y0, y1)"""
        for n, (side, m, length) in enumerate(sides(w, d, 0.75)):
            m, holes = room @ m, openings.get(side, [])
            solid_wall("Wall", m, length, high, holes, 1.5)
            for x0, x1, y0, y1 in pieces(length, holes, high): # clay pressed between the logs
                walls.board(m @ at((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, 0.7), END)
            along_x = n < 2
            y, row = 0.55 + (0 if along_x else LOG / 2), 0
            while y < high + 0.2:
                for x0, x1 in free_x(length, holes, y - R * 0.6, y + R * 0.6):
                    r = R * rng.uniform(0.95, 1.07)
                    if x0 == -length / 2: x0 -= rng.uniform(0.7, 1.8)
                    if x1 == length / 2: x1 += rng.uniform(0.7, 1.8)
                    a, b = (x0, x1) if (row + n) % 2 else (x1, x0) # thick and thin ends alternate
                    steps = max(1, round((x1 - x0) / 14))
                    pts = [m @ V((a + (b - a) * i / steps, y + g(0, 0.05), g(0, 0.07))) for i in range(steps + 1)]
                    logs.tube(pts, [r * (1 - 0.09 * i / steps) for i in range(steps + 1)], 8, 5.0)
                y += LOG; row += 1
            for o in holes: frame(m, o, 1.9, o[2] > 0)
    def board_room(room, w, d, high, openings, shutters=0.75):
        """upright boards in two layers on a frame of poles"""
        for side, m, length in sides(w, d, 0.5):
            m, holes = room @ m, openings.get(side, [])
            solid_wall("Wall", m, length, high, holes, 1)
            for layer in (0, 1): # the second layer covers the gaps of the first
                x = -length / 2 - 0.2
                while x < length / 2 + 0.1:
                    b = rng.uniform(0.9, 1.7)
                    for y0, y1 in free_y(high, holes, x + b / 2):
                        low = rng.uniform(-0.75, -0.1) if layer and y0 == 0 else y0 - 0.02
                        walls.board(m @ at(x + b / 2, (low + y1) / 2, 0.28 if layer else 0.02, roll=g(0, 0.5)), (b * (0.93 if layer else 1.02), y1 - low, 0.22))
                    x += b * (1.05 if layer else 1)
            for y in (0.5, high - 0.4): pole(poles, m @ V((-length / 2, y, -0.3)), m @ V((length / 2, y, -0.3)), 0.26)
            for x in (-length / 2 + 0.1, length / 2 - 0.1): pole(logs, m @ V((x, -0.3, 0.2)), m @ V((x + g(0, 0.1), high + 0.4, 0.2)), 0.55, bark=True)
            for o in holes: frame(m, o, 1.0, o[2] > 0 and rng.random() < shutters)
    def planks(mesh, m, w, d, y, wide=1.25, joints=3, hang=0.0):
        x = -w / 2
        while x < w / 2 - 0.05:
            b = min(wide * rng.uniform(0.8, 1.25), w / 2 - x); z = -d / 2 - rng.uniform(0, hang)
            cuts = sorted(rng.uniform(-d / 2 + 4, d / 2 - 4) for _ in range(joints - 1)) + [d / 2 + rng.uniform(0, hang)]
            for c in cuts:
                if c - z > 0.5: mesh.board(m @ at(x + b / 2, y - 0.15 + g(0, 0.025), (z + c) / 2, roll=g(0, 0.5)), (b - 0.05, 0.3, c - z - 0.04))
                z = max(z, c)
            x += b
    def roof(m, ridge, across, high, base, name, sag=0.0, course=6.5):
        """ridge along x of m, eaves at +-across/2"""
        slope = math.hypot(across / 2, high); pitch = math.degrees(math.atan2(high, across / 2))
        for s in (0, 1):
            f = m @ at(0, base, 0, 180 * s)
            solid.append((name, f @ at(0, high / 2, -across / 4), (ridge, high, across / 2)))
            face = f @ at(0, 0, -across / 2, 0, -pitch) # z up the slope from the eaves, y out of the roof
            dip = lambda x: -sag * (1 - (2 * x / ridge) ** 2)
            for i in range(6): # purlins
                z = 1.0 + i * (slope - 1.4) / 5
                poles.tube([face @ V((x, -0.45 + dip(x), z)) for x in (-ridge / 2 - 0.9, 0, ridge / 2 + 0.9)], [0.24, 0.27, 0.22], 6, 5, 4)
            rows = math.ceil(slope / (course - 1.2)); step = (slope - 0.4) / rows
            for i in range(rows):
                for layer in (0, 1):
                    x = -ridge / 2 - rng.uniform(0, 0.8)
                    while x < ridge / 2:
                        b = rng.uniform(1.1, 1.9)
                        long = step + 1.3 + rng.uniform(-0.35, 0.5) - layer * 0.5
                        start_z = i * step - rng.uniform(0.1, 0.7 if i else 1.1)
                        lift = 0.12 + layer * 0.2 + dip(x) + rng.random() * 0.05
                        if not (layer and rng.random() < 0.07): # some are gone
                            roofs.board(face @ at(x + b / 2, lift + 0.16, start_z + long / 2, turn=g(0, 0.9), pitch=1.6, roll=g(0, 1.2)), (b * 0.95, 0.17, long))
                        x += b * (1.0 if layer else 0.98)
        for s in (-1, 1): # boards along the ridge
            x = -ridge / 2 - 0.5
            while x < ridge / 2:
                long = min(rng.uniform(6, 9), ridge / 2 + 0.7 - x); cx = x + long / 2
                roofs.board(m @ at(cx, base + high + 0.3 - sag * (1 - (2 * cx / ridge) ** 2), s * 0.6, 0, s * 38, g(0, 0.6)), (long, 0.2, 1.7)); x += long * 0.93
    def gable_end(m, x, across, high, base, width):
        """fills the triangle under a roof with upright boards, over a wall of this width"""
        z = -width / 2
        while z < width / 2 - 0.3:
            b = rng.uniform(1.0, 1.7); top = high * (1 - abs(z + b / 2) / (across / 2)) - 0.3
            if top > 0.3: walls.board(m @ at(x + g(0, 0.03), base + top / 2 - 0.15, z + b / 2, 90, 0, g(0, 0.5)), (b * 0.98, top + 0.3, 0.25))
            z += b
    def lean(slope, w, d, name="Roof"):
        """a single slope of boards. slope is the middle of its underside, low towards -z"""
        box(name, slope, (w, 0.6, d))
        for z in (-0.45 * d, 0, 0.45 * d): pole(poles, slope @ V((-w / 2 - 0.6, -0.35, z)), slope @ V((w / 2 + 0.6, -0.35, z)), 0.3)
        for layer in (0, 1):
            x = -w / 2 - 0.3
            while x < w / 2:
                b = rng.uniform(1.2, 2.0); roofs.board(slope @ at(x + b / 2, 0.08 + layer * 0.2, -0.3 + g(0, 0.25), g(0, 0.6), 0, g(0, 1)), (b * 0.95, 0.17, d + 0.4 + g(0, 0.4))); x += b
    def rail(a, b, posts):
        a, b = V(a), V(b); d = (b - a).normalized()
        for t in posts:
            p = a.lerp(b, t); pole(poles, p + V((0, -0.6, 0)), p + V((g(0, 0.12), 3.9 + g(0, 0.15), g(0, 0.12))), 0.27)
            for h in (3.3, 1.7): lash(p + V((0, h, 0)), d, 0.3)
        for h, r in ((3.3, 0.22), (1.7, 0.17)): pole(poles, a + V((0, h, 0)) - d * 0.6, b + V((0, h, 0)) + d * 0.6, r, bow=0.12)
    def bunk(m, name="Bunk"):
        for x in (-3.4, 3.4):
            for z in (-1.7, 1.7): pole(inside, m @ V((x, 0, z)), m @ V((x + g(0, 0.05), 8, z)), 0.22, sides=6)
        for y in (1.5, 5.4):
            for z in (-1.7, 1.7): pole(inside, m @ V((-3.7, y - 0.15, z)), m @ V((3.7, y - 0.15, z)), 0.17, sides=6)
            for i in range(3): inside.board(m @ at(0, y + 0.1, -1.1 + i * 1.1, g(0, 0.5)), (6.9, 0.16, 1.05))
            box(name, m @ at(0, y, 0), (7.2, 0.6, 3.6))
            cloth.board(m @ at(1.9, y + 0.33, 0, g(0, 5)), (2.4, 0.3, 3.0)); cloth.board(m @ at(-2.8, y + 0.4, 0, g(0, 7)), (1.0, 0.5, 2.2))
    def eating_table(table, long=11):
        for i in range(4): inside.board(table @ at(0, 3.1, -1.95 + i * 1.3, g(0, 0.4)), (long + g(0, 0.2), 0.25, 1.26))
        for x in (1.5 - long / 2, long / 2 - 1.5):
            for s in (-1, 1): pole(inside, table @ V((x, 0, s * 2.2)), table @ V((x, 3, -s * 1.6)), 0.24, sides=6)
        box("Table", table @ at(0, 1.6, 0), (long, 3.2, 5.2))
        for z in (-4.4, 4.4): # benches: half a log on legs
            inside.board(table @ at(0, 1.6, z), (long - 1, 0.45, 1.5), 3); box("Bench", table @ at(0, 0.9, z), (long - 1, 1.8, 1.5))
            for x in (1.7 - long / 2, long / 2 - 1.7): pole(inside, table @ V((x, 0, z - 0.4)), table @ V((x, 1.5, z)), 0.2, sides=5); pole(inside, table @ V((x, 0, z + 0.4)), table @ V((x, 1.5, z)), 0.2, sides=5)
    def objects():
        """the finished meshes; Roblox takes at most 20000 triangles a mesh"""
        out = []
        for mesh in dict.fromkeys((logs, walls, floors, roofs, poles, inside, cloth, straw)):
            n = math.ceil(mesh.tris() / 18000)
            if n == 0: continue
            if n == 1: out.append(mesh.build()); continue
            whole, start_at = mesh, 0
            order = sorted(range(len(mesh.faces)), key=lambda i: 0) # as built: neighbours stay together
            for k in range(n):
                part = Mesh(f"{mesh.name}{k + 1}", mesh.texture)
                for i in order[len(order) * k // n:len(order) * (k + 1) // n]:
                    part.face([whole.verts[v] for v in whole.faces[i]], whole.uvs[i], whole.smooth[i], None)
                out.append(part.build())
        return out
    return SimpleNamespace(**locals())
