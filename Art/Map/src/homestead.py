"""Builds the Homestead: a log house that got a boarded floor and then a loft on top, each by different hands.
Run from Art/Map: blender -b --factory-startup --python src/homestead.py [-- preview]
Its solid boxes go into studio/blockout.luau, between the HOMESTEAD marks, so what you see and what you bump into agree."""
import math, random, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from shape import *

rng = random.Random(77)
start()
logs, walls = Mesh("Home_Logs", "bark", 1), Mesh("Home_Walls", "boards", 2)
floors, roofs = Mesh("Home_Floors", "boards", 3), Mesh("Home_Roofs", "roof", 4)
poles, inside = Mesh("Home_Poles", "boards", 5), Mesh("Home_Inside", "boards", 6)
solid = []
g = rng.gauss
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

def sides(w, d, inset):
    """the four walls of a room: name, frame with +z looking out, length"""
    return [("front", at(0, 0, -d / 2 + inset, 180), w), ("back", at(0, 0, d / 2 - inset), w), ("right", at(w / 2 - inset, 0, 0, 90), d), ("left", at(-w / 2 + inset, 0, 0, -90), d)]
def window(x, w=5.0, sill=3.6, head=8.2): return (x - w / 2, x + w / 2, sill, head)

# GROUND FLOOR, 66 x 44: round logs, notched at the corners
GROUND = {"front": [(-5, 5, 0, 9), window(-14.5), window(-24), window(17, 7)], "back": [window(-19), window(3, 7), window(22)], "right": [window(15.5, 5)], "left": [window(2, 6)]}
LOG, R = 1.5, 0.84
for n, (side, m, length) in enumerate(sides(66, 44, 0.75)):
    holes = GROUND[side]
    solid_wall("Wall", m, length, 14, holes, 1.5)
    for x0, x1, y0, y1 in pieces(length, holes, 14): # clay pressed between the logs
        walls.board(m @ at((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, 0.7), END)
    along_x = n < 2
    y, row = 0.55 + (0 if along_x else LOG / 2), 0
    while y < 14.2:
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

# floors: boards on logs. The deck over the ground floor is also the terrace
def planks(mesh, m, w, d, y, wide=1.25, joints=3, hang=0.0):
    x = -w / 2
    while x < w / 2 - 0.05:
        b = min(wide * rng.uniform(0.8, 1.25), w / 2 - x); z = -d / 2 - rng.uniform(0, hang)
        cuts = sorted(rng.uniform(-d / 2 + 4, d / 2 - 4) for _ in range(joints - 1)) + [d / 2 + rng.uniform(0, hang)]
        for c in cuts:
            if c - z > 0.5: mesh.board(m @ at(x + b / 2, y - 0.15 + g(0, 0.025), (z + c) / 2, roll=g(0, 0.5)), (b - 0.05, 0.3, c - z - 0.04))
            z = max(z, c)
        x += b
planks(floors, at(), 64, 42, 0.35)
box("Floor", at(0, 0.05, 0), (66, 0.6, 44))
planks(floors, at(), 68, 46, 15.02, hang=0.7)
box("Deck", at(0, 14.5, 0), (68, 1, 46))
for x in range(-30, 31, 6): pole(logs, (x + g(0, 0.3), 14.05, -24.2 + g(0, 0.4)), (x + g(0, 0.3), 14.05, 24.2 + g(0, 0.4)), 0.55, bark=True)
for x in (-16, 16): # posts and the beam they carry
    pole(logs, (x, -0.5, 0), (x + 0.2, 13, 0), 0.75, sides=9, bow=0.1, bark=True); box("Post", at(x, 6.8, 0), (1.4, 13, 1.4))
    for s in (-1, 1): pole(poles, (x, 9.6, 0), (x + s * 3.4, 12.7, 0), 0.32)
pole(logs, (-33.5, 13, 0), (33.5, 13, 0.1), 0.62, sides=9, bark=True)

# UPPER FLOOR: upright boards, turned a little against the floor below. Its door opens on the terrace
upper = at(-7, 15, 0, -88.5)
UPPER = {"front": [(-3.5, 3.5, 0, 8.6), window(11, 5)], "back": [window(-9, 4.5), window(8, 6)], "right": [window(-13), window(9)], "left": [window(-10), window(13)]}
for side, w, length in sides(38, 48, 0.5):
    m, holes = upper @ w, UPPER[side]
    solid_wall("Wall", m, length, 12, holes, 1)
    for layer in (0, 1): # the second layer covers the gaps of the first
        x = -length / 2 - 0.2
        while x < length / 2 + 0.1:
            b = rng.uniform(0.9, 1.7)
            for y0, y1 in free_y(12, holes, x + b / 2):
                low = rng.uniform(-0.75, -0.1) if layer and y0 == 0 else y0 - 0.02
                walls.board(m @ at(x + b / 2, (low + y1) / 2, 0.28 if layer else 0.02, roll=g(0, 0.5)), (b * (0.93 if layer else 1.02), y1 - low, 0.22))
            x += b * (1.05 if layer else 1)
    for y in (0.5, 11.6): pole(poles, m @ V((-length / 2, y, -0.3)), m @ V((length / 2, y, -0.3)), 0.26)
    for x in (-length / 2 + 0.1, length / 2 - 0.1): pole(logs, m @ V((x, -0.3, 0.2)), m @ V((x + g(0, 0.1), 12.4, 0.2)), 0.55, bark=True)
    for o in holes: frame(m, o, 1.0, o[2] > 0 and rng.random() < 0.75)

# ROOFS: courses of split boards on poles, laid from the eaves up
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
            long = rng.uniform(6, 9); cx = min(x + long / 2, ridge / 2)
            roofs.board(m @ at(cx, base + high + 0.3 - sag * (1 - (2 * cx / ridge) ** 2), s * 0.6, 0, s * 38, g(0, 0.6)), (long, 0.2, 1.7)); x += long * 0.93
def gable_end(m, x, across, high, base, width):
    """fills the triangle under a roof with upright boards, over a wall of this width"""
    z = -width / 2
    while z < width / 2 - 0.3:
        b = rng.uniform(1.0, 1.7); top = high * (1 - abs(z + b / 2) / (across / 2)) - 0.3
        if top > 0.3: walls.board(m @ at(x + g(0, 0.03), base + top / 2 - 0.15, z + b / 2, 90, 0, g(0, 0.5)), (b * 0.98, top + 0.3, 0.25))
        z += b
main = upper @ at(turn=90)
roof(main, 52, 43, 13, 12, "Roof", 0.7)
for x in (-23.6, 23.6): gable_end(main, x, 43, 13, 12, 38)
for x in (-18, -6, 6, 18): pole(poles, main @ V((x, 12.1, -20)), main @ V((x, 12.1, 20)), 0.42) # tie beams

# LOFT: whatever boards were left, laid flat, leaning
loft = at(-15, 27, -2, 5, 0, 2.5)
box("Loft", loft @ at(0, 8.5, 0), (20, 17, 26))
for side, w, length in sides(20, 26, 0.2):
    m = loft @ w; y = 2.0
    while y < 17.2:
        b = rng.uniform(0.9, 1.6); x = -length / 2 - rng.uniform(0, 0.4); end = length / 2 + rng.uniform(0, 0.4)
        while x < end - 0.1:
            long = min(rng.uniform(5, 15), end - x)
            walls.board(m @ at(x + long / 2, y + b / 2, 0.12 + rng.random() * 0.08, roll=g(0, 0.7), pitch=-3), (long - 0.05, b + 0.25, 0.2)); x += long
        y += b
    for x in (-length / 2, length / 2): pole(logs, m @ V((x, 0, 0)), m @ V((x + g(0, 0.1), 17.3, 0)), 0.5, bark=True)
    if side in ("front", "right"): # a hatch nailed shut
        for i in range(4): walls.board(m @ at(-2.4 + i * 1.6, 11.2, 0.45, roll=g(0, 0.8)), (1.5, 5 + g(0, 0.2), 0.2))
        for y, r in ((9.6, 3), (12.8, -5)): walls.board(m @ at(0, y, 0.65, roll=r), (7.6, 0.7, 0.18), 5)
peak = loft @ at(turn=90)
roof(peak, 30, 25, 12, 17, "Roof", 0.3, 5.2)
for x in (-13, 13): gable_end(peak, x, 25, 12, 17, 20)

# TERRACE RAIL, stairs and landing
def rail(a, b, posts):
    a, b = V(a), V(b); d = (b - a).normalized()
    for t in posts:
        p = a.lerp(b, t); pole(poles, p + V((0, -0.6, 0)), p + V((g(0, 0.12), 3.9 + g(0, 0.15), g(0, 0.12))), 0.27)
        for h in (3.3, 1.7): lash(p + V((0, h, 0)), d, 0.3)
    for h, r in ((3.3, 0.22), (1.7, 0.17)): pole(poles, a + V((0, h, 0)) - d * 0.6, b + V((0, h, 0)) + d * 0.6, r, bow=0.12)
rail((33.4, 15, -22.4), (33.4, 15, 11.5), (0, 0.25, 0.5, 0.75, 1)); box("Rail", at(33.4, 16.8, -5.5), (0.6, 3.6, 34.4))
for s in (-1, 1):
    rail((18, 15, s * 22.4), (33.4, 15, s * 22.4), (0, 0.5) if s < 0 else (0, 0.5, 1)); box("Rail", at(25.8, 16.8, s * 22.4), (15.8, 3.6, 0.6))
for i in range(1, 15):
    m = at(36.6, i - 0.5, -9 + i * 1.5)
    box("Step", m, (5, 1, 2)); floors.board(m @ at(g(0, 0.08), 0.38, 0, g(0, 0.8)), (5.4 + g(0, 0.15), 0.28, 1.8))
for x in (34.6, 38.6): pole(logs, (x, -0.7, -9.4), (x, 14.3, 13.2), 0.42, bark=True)
planks(floors, at(36.6, 0, 17), 5, 8, 15.02, joints=1, hang=0.2); box("Landing", at(36.6, 14.5, 17), (5, 1, 8))
for z in (13.6, 20.4): pole(logs, (38.5, -0.8, z), (38.5, 18.6 if z > 15 else 18.4, z), 0.45, bark=True); lash((38.5, 14, z), (0, 1, 0), 0.47)
box("Post", at(38.5, 7, 20.4), (1, 14, 1))
rail((38.8, 0.2, -7.2), (38.8, 0.2, -7.0), (0,))
pole(poles, (38.8, 3.6, -8.2), (38.7, 18.3, 13.6), 0.2); pole(poles, (38.6, 18.3, 13.2), (38.6, 18.3, 21), 0.2); pole(poles, (34.2, 18.3, 20.9), (39, 18.3, 20.9), 0.2)
box("Rail", at(38.8, 16.8, 17), (0.5, 3.6, 8)); box("Rail", at(36.6, 16.8, 20.9), (5, 3.6, 0.5))

# PORCH
planks(floors, at(-4, 0, -28.6, 90), 12, 43, 0.35, joints=4); box("Floor", at(-4, 0.05, -28.6), (43, 0.6, 12))
slope = at(-4, 11.2, -28.6, 0, -10, 1)
box("PorchRoof", slope, (44, 0.6, 14))
for z in (-6.3, 0, 6.3): pole(poles, slope @ V((-22.6, -0.35, z)), slope @ V((22.6, -0.35, z)), 0.3)
for layer in (0, 1):
    x = -22.3
    while x < 22:
        b = rng.uniform(1.2, 2.0); roofs.board(slope @ at(x + b / 2, 0.08 + layer * 0.2, -0.3 + g(0, 0.25), g(0, 0.6), 0, g(0, 1)), (b * 0.95, 0.17, 14.4 + g(0, 0.4))); x += b
for x in (-24, -10.5, 6.8, 16.5): # forked trunks
    foot, top = V((x, -0.8, -34)), V((x + g(0, 0.35), 9.6, -34 + g(0, 0.2)))
    pole(logs, foot, top, 0.6, sides=8, bow=0.15, bark=True); box("PorchPost", at(x, 5, -34), (1.1, 10, 1.1))
    for s in (-1, 1): pole(logs, V((x, 7.4, -34)), V((x + s * 2.4, 10.3 + (x + s * 2.4 + 4) * 0.017, -34.2)), 0.3, sides=6, bark=True)
    lash(top - V((0, 0.4, 0)), (0, 1, 0), 0.56)

# INSIDE: bunks along the walls, a table. Blankets are folded cloth, one per bed
def bunk(m, name="Bunk"):
    for x in (-3.4, 3.4):
        for z in (-1.7, 1.7): pole(inside, m @ V((x, 0, z)), m @ V((x + g(0, 0.05), 8, z)), 0.22, sides=6)
    for y in (1.5, 5.4):
        for z in (-1.7, 1.7): pole(inside, m @ V((-3.7, y - 0.15, z)), m @ V((3.7, y - 0.15, z)), 0.17, sides=6)
        for i in range(3): inside.board(m @ at(0, y + 0.1, -1.1 + i * 1.1, g(0, 0.5)), (6.9, 0.16, 1.05))
        box(name, m @ at(0, y, 0), (7.2, 0.6, 3.6))
        inside.board(m @ at(1.9, y + 0.33, 0, g(0, 5)), (2.4, 0.3, 3.0), ROPE); inside.board(m @ at(-2.8, y + 0.4, 0, g(0, 7)), (1.0, 0.5, 2.2), ROPE)
lift = 0.35
for x in (-28, -12, 12): bunk(at(x, lift, 19))
bunk(at(-30, lift, -9, 90)); bunk(at(-30, lift, 11, 90)); bunk(at(30, lift, 10, 90))
for m in (at(-15, 0, 10.5), at(-24, 0, 15.8)): bunk(at(0, 15, 0) @ m)
bunk(at(-28.6, 15, -4, 91.5)); bunk(at(4, 15, -16.6))
table = at(18, lift, -8, 4)
for i in range(4): inside.board(table @ at(0, 3.1, -1.95 + i * 1.3, g(0, 0.4)), (11 + g(0, 0.2), 0.25, 1.26))
for x in (-4, 4):
    for s in (-1, 1): pole(inside, table @ V((x, 0, s * 2.2)), table @ V((x, 3, -s * 1.6)), 0.24, sides=6)
box("Table", table @ at(0, 1.6, 0), (11, 3.2, 5.2))
for z in (-4.4, 4.4): # benches: half a log on legs
    inside.board(table @ at(0, 1.6, z), (10, 0.45, 1.5), 3); box("Bench", table @ at(0, 0.9, z), (10, 1.8, 1.5))
    for x in (-3.8, 3.8): pole(inside, table @ V((x, 0, z - 0.4)), table @ V((x, 1.5, z)), 0.2, sides=5); pole(inside, table @ V((x, 0, z + 0.4)), table @ V((x, 1.5, z)), 0.2, sides=5)

objects = []
for mesh in (logs, walls, floors, roofs, poles, inside):
    n = math.ceil(mesh.tris() / 18000) # Roblox takes at most 20000 triangles a mesh
    if n == 1: objects.append(mesh.build()); continue
    whole, start_at = mesh, 0
    order = sorted(range(len(mesh.faces)), key=lambda i: 0) # as built: neighbours stay together
    for k in range(n):
        part = Mesh(f"{mesh.name}{k + 1}", mesh.texture)
        for i in order[len(order) * k // n:len(order) * (k + 1) // n]:
            part.face([whole.verts[v] for v in whole.faces[i]], whole.uvs[i], whole.smooth[i], None)
        objects.append(part.build())
export("homestead", objects)

# the solid boxes, for the generator
rows = []
f = lambda x: f"{round(x, 3):g}"
for name, m, size in solid:
    t, e = m.to_translation(), m.to_euler("ZXY") # CFrame.fromOrientation order
    rows.append("\t{ " + f'"{name}", ' + ", ".join(f(x) for x in (*t, *size, *(math.degrees(a) for a in e))) + " },")
path = ART / "studio" / "blockout.luau"
text = path.read_text(encoding="utf-8")
a, b = "-- HOMESTEAD BOXES, written by ../src/homestead.py: name, position, size, orientation\n", "-- END OF HOMESTEAD BOXES\n"
if a in text:
    head, rest = text.split(a); tail = rest.split(b)[1]
    path.write_text(head + a + "local HOME_BOXES = {\n" + "\n".join(rows) + "\n}\n" + b + tail, encoding="utf-8", newline="\n")
print("BOXES", len(rows))
if "preview" in sys.argv:
    for o in objects:
        c = o["centre"]; o.location = (c[0], -c[2], c[1])
    which = sys.argv[-1]
    VIEWS = {"front": ((6, 7, -78), (-2, 20, 0)), "stairs": ((74, 9, -40), (10, 17, 0)), "inside": ((26, 6, 14), (-14, 5, 0)), "upper": ((14, 20.5, 0), (-24, 21, 3))}
    preview(f"home_{which}", [VIEWS[which]], (1000, 640), 16)
