"""Draws the marks of the infection: the stinger wound on the chest and the veins that grow out of it.

    blender -b --factory-startup --python Art/Player/src/infection.py -- <part>      part: torso or head (run them side by side)

The veins are grown in 3D over the body, so they run from the chest to the neck and the face without a break. They are
then painted into the UV space of Roblox's body cages, which every R15 body and head shares: Roblox fits them to each
player with a WrapTextureTransfer. Each stage is a complete picture (colour with alpha, and a normal map for the relief).

Needs the public cage meshes in Art/Player/ref: torso_cage 7430071117 and head_cage 11445808011 (Roblox asset ids).
The arms and hands stay clean: a classic shirt covers them and a script cannot tell how far down its sleeves go.
"""
import heapq
import math
import os
import struct
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
REF, OUT = os.path.join(HERE, "..", "ref"), os.path.join(HERE, "..", "out", "infection")

# studs, in the space of the upper torso: x right of the player, y up, z back
WOUND = Vector((0.33, 0.3, -0.52))
# the UV rectangle must hold the whole cage: Roblox drops the mark when it cuts through the cage
PARTS = { # scale of the part in the game over its mesh, centre, UV rectangle of the cage, picture size
    "torso": ((0.834, 1.0725, 1.013), (0, -0.023, 0), ((3.05, -3.954), (3.95, -2.022)), (1024, 1024)),
    "head": ((1.132, 1.132, 1.132), (0, 1.46, 0), ((3.109, 0.111), (3.891, 0.889)), (1024, 1024)),
}
STAGES = {"Infection": (0.62, 0.8), "Symptoms": (1.75, 0.95), "Critical": (9.0, 1.15)} # how far the veins reach, how thick


def load(name):
    """positions, UVs and triangles of a Roblox mesh file (versions 2 to 4)"""
    b = open(os.path.join(REF, name + "_cage.mesh"), "rb").read()
    o = b.index(b"\n") + 1
    version, bones, lods = int(b[8:9]), 0, 0
    if version == 2:
        head, size, _, nv, nf = struct.unpack_from("<HBBII", b, o)
    elif version == 4:
        head, _, nv, nf, lods, bones = struct.unpack_from("<HHIIHH", b, o)
        size = 40
    else:
        raise ValueError(f"{name}: mesh version {version}")
    o += head
    v = np.frombuffer(b, np.uint8, nv * size, o).reshape(nv, size)[:, :32].copy().view("<f4")
    o += nv * size + (nv * 8 if bones else 0)
    f = np.frombuffer(b, "<u4", nf * 3, o).reshape(nf, 3).astype(int)
    if lods > 1:
        f = f[: np.frombuffer(b, "<u4", 2, o + nf * 12)[1]]
    scale, centre, uv, size = PARTS[name]
    p = v[:, :3] * np.array(scale) + np.array(centre)
    lo, hi = np.array(uv[0]), np.array(uv[1])
    return p, (v[:, 6:8] - lo) / (hi - lo), f, size


class Noise:
    """smooth 3D noise around 0, from waves in random directions"""
    def __init__(self, seed, scale, waves=14):
        r = np.random.default_rng(seed)
        d = r.normal(size=(waves, 3))
        self.k = d / np.linalg.norm(d, axis=1)[:, None] * r.uniform(0.6, 1.6, (waves, 1)) * scale
        self.a = r.uniform(0, math.tau, waves)

    def __call__(self, p):
        return np.sin(p @ self.k.T + self.a).sum(1) / math.sqrt(len(self.a) / 2)


def smooth(lo, hi, x):
    u = np.clip((x - lo) / (hi - lo), 0, 1)
    return u * u * (3 - 2 * u)


def grow(meshes, start, targets, seed, want, avoid=lambda p: 1):
    """veins as shortest paths over a rough surface: paths to different places share their beginning, so they branch
    like a river. Returns points, distance from the wound and how many ends each point feeds."""
    rng = np.random.default_rng(seed)
    cloud = []
    for p, f in meshes:
        a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
        area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
        n = int(area.sum() * 1500)
        i = rng.choice(len(f), n, p=area / area.sum())
        u, w = rng.random((2, n))
        flip = u + w > 1
        u[flip], w[flip] = 1 - u[flip], 1 - w[flip]
        cloud.append(a[i] + (b - a)[i] * u[:, None] + (c - a)[i] * w[:, None])
    cloud = np.vstack([np.array(start)[None], *cloud])
    tree = KDTree(len(cloud))
    for i, p in enumerate(cloud):
        tree.insert(p, i)
    tree.balance()
    rough = np.exp(0.5 * Noise(seed, 9)(cloud) + 0.42 * Noise(seed + 1, 24)(cloud) + rng.normal(0, 0.3, len(cloud)))
    rough *= avoid(cloud)
    dist, cost, back = np.full(len(cloud), np.inf), np.full(len(cloud), np.inf), np.full(len(cloud), -1)
    dist[0] = cost[0] = 0
    queue = [(0.0, 0)]
    while queue:
        c, i = heapq.heappop(queue)
        if c > cost[i]:
            continue
        for _, j, d in tree.find_n(cloud[i], 11):
            step = c + d * (rough[i] + rough[j]) / 2
            if step < cost[j]:
                cost[j], dist[j], back[j] = step, dist[i] + d, i
                heapq.heappush(queue, (step, j))
    ends = [i for i in rng.permutation(len(cloud)) if np.isfinite(cost[i]) and rng.random() < want(cloud[i], dist[i])][:targets]
    flow = np.zeros(len(cloud))
    for i in ends:
        while i >= 0:
            flow[i] += 1
            i = back[i]
    # lines from each end to where it joins a vein that is already drawn, rounded and laid back on the skin
    skins = [BVHTree.FromPolygons([tuple(q) for q in p], [tuple(t) for t in f]) for p, f in meshes]
    done, lines = set(), []
    for i in sorted(ends, key=lambda e: -dist[e]):
        line = []
        while i >= 0:
            line.append((*cloud[i], dist[i], flow[i]))
            if i in done:
                break
            done.add(i)
            i = back[i]
        if len(line) < 3:
            continue
        line = np.array(line)
        for _ in range(3):
            line = np.vstack([line[:1], np.stack([line[:-1] * 0.75 + line[1:] * 0.25, line[:-1] * 0.25 + line[1:] * 0.75], 1).reshape(-1, 5), line[-1:]])
        for q in line:
            q[:3] = min((s.find_nearest(Vector(q[:3])) for s in skins), key=lambda h: h[3])[0]
        lines.append(line)
    return np.vstack(lines)


def texels(p, uv, f, size):
    """3D position of each pixel of the picture; pixels just outside a triangle get one too, so seams do not show"""
    w, h = size
    where, best = np.zeros((h, w, 3)), np.full((h, w), -9.0)
    for t in f:
        q = uv[t] * (w, h) - 0.5
        lo, hi = np.floor(q.min(0)).astype(int) - 3, np.ceil(q.max(0)).astype(int) + 4
        x0, y0, x1, y1 = max(lo[0], 0), max(lo[1], 0), min(hi[0], w), min(hi[1], h)
        m = np.array([q[1] - q[0], q[2] - q[0]]).T
        if x0 >= x1 or y0 >= y1 or abs(np.linalg.det(m)) < 1e-6:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        b = np.linalg.solve(m, np.stack([gx.ravel() - q[0, 0], gy.ravel() - q[0, 1]]))
        l = np.stack([1 - b[0] - b[1], b[0], b[1]], 1)
        side = np.linalg.norm(m, axis=0).max()
        inside = (np.minimum(l.min(1), 0) * side).reshape(gx.shape)
        old = best[y0:y1, x0:x1]
        better = (inside > old) & (inside > -3)
        where[y0:y1, x0:x1][better] = (l @ p[t]).reshape(*gx.shape, 3)[better]
        old[better] = inside[better]
    return where, best > -3


def veins(points, where, mask, reach, thick):
    """height of the veins (0 to 1), their bruise (0 to 1) at each pixel"""
    dist, flow = points[:, 3], points[:, 4]
    radius = np.clip(0.0068 * flow ** 0.34, 0.0068, 0.0215) * thick * smooth(0, 0.4, reach - dist)
    keep = radius > 0.003
    pts, radius = points[keep, :3], radius[keep]
    height, bruise = np.zeros(mask.shape), np.zeros(mask.shape)
    if not len(pts):
        return height, bruise
    tree = KDTree(len(pts))
    for i, q in enumerate(pts):
        tree.insert(q, i)
    tree.balance()
    for y, x in zip(*np.nonzero(mask)):
        h = b = 0.0
        for _, i, d in tree.find_n(where[y, x], 7):
            r = radius[i]
            if d < r:
                h = max(h, math.sqrt(1 - (d / r) ** 2) * min(1, r / 0.02) ** 0.6)
            if d < 0.11:
                b = max(b, math.exp(-((d - r * 0.6) / (r * 1.5 + 0.005)) ** 2) if d > r * 0.6 else 1.0)
        height[y, x], bruise[y, x] = h, b
    return height, bruise


def over(rgb, alpha, colour, a):
    """lays a colour over the picture"""
    a = np.clip(a, 0, 1)
    out = a + alpha * (1 - a)
    mixed = (np.array(colour) * a[..., None] + rgb * (alpha * (1 - a))[..., None]) / np.maximum(out, 1e-6)[..., None]
    return mixed, out


def blur(a, n):
    for _ in range(n):
        p = np.pad(a, 1, mode="edge")
        a = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:] + 4 * p[1:-1, 1:-1]) / 8
    return a


def save(name, rgb, alpha=None):
    h, w = rgb.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=True)
    img.alpha_mode = "CHANNEL_PACKED"
    px = np.ones((h, w, 4), np.float32)
    px[..., :3] = rgb
    if alpha is not None:
        px[..., 3] = alpha
    img.pixels.foreach_set(px[::-1].ravel())
    img.filepath_raw, img.file_format = os.path.join(OUT, name + ".png"), "PNG"
    img.save()


def tear(where):
    """how far inside the rip in the shirt a point of the chest is (studs, negative outside)"""
    p = where.reshape(-1, 3)
    x, y, z = p.T
    # a rip from the collar down over the wound, wider at the top
    middle = 0.27 + 0.1 * (0.86 - y)
    half = 0.27 + 0.27 * np.clip((y + 0.12) / 0.95, 0, 1)
    side = half - np.abs(x - middle)
    d = np.minimum(np.minimum(side, y + 0.16), (0.12 - z) * 1.0)
    d = d + 0.03 * Noise(5, 12)(p) + 0.014 * Noise(6, 45)(p) + 0.007 * np.abs(Noise(7, 130)(p))
    return d.reshape(where.shape[:2])


def paint(part, stage, points, where, mask):
    reach, thick = STAGES[stage]
    late = {"Infection": 0.0, "Symptoms": 0.5, "Critical": 1.0}[stage]
    height, bruise = veins(points, where, mask, reach, thick)
    p = where.reshape(-1, 3)
    blotch = (0.5 + 0.35 * Noise(11, 7)(p) + 0.2 * Noise(12, 26)(p)).reshape(mask.shape)
    speck = (Noise(13, 70)(p) * 0.6 + Noise(14, 150)(p) * 0.5).reshape(mask.shape)
    rgb, alpha = np.zeros((*mask.shape, 3)), np.zeros(mask.shape)
    wide = np.clip(blur(bruise, 40) * 1.5, 0, 1)
    # skin gone bad between the veins, then the red edge of each vein, then the vein itself
    rgb, alpha = over(rgb, alpha, (0.40, 0.38, 0.20), wide * smooth(0.4, 0.95, blotch) * (0.42 + 0.14 * late))
    rgb, alpha = over(rgb, alpha, (0.36, 0.11, 0.10), wide * smooth(0.5, 1.0, 1 - blotch) * (0.46 + 0.14 * late))
    rgb, alpha = over(rgb, alpha, (0.25, 0.075, 0.075), bruise * (0.52 + 0.1 * speck))
    rgb, alpha = over(rgb, alpha, (0.12, 0.045, 0.075), smooth(0.05, 0.6, height) * (0.74 + 0.12 * late))
    rgb, alpha = over(rgb, alpha, (0.45, 0.27, 0.25), smooth(0.8, 1.0, height) * 0.45) # light on the top of the vein
    relief = blur(height, 1) * 1.0 + 0.05 * speck * wide
    if part == "torso":
        d = np.linalg.norm(where - np.array(WOUND), axis=2) * (1 + 0.16 * Noise(21, 22)(p) + 0.07 * Noise(22, 60)(p)).reshape(mask.shape)
        d[~mask] = 9
        rgb, alpha = over(rgb, alpha, (0.58, 0.47, 0.20), smooth(0.24, 0.09, d) * (0.5 + 0.25 * blotch)) # pus
        rgb, alpha = over(rgb, alpha, (0.38, 0.05, 0.04), smooth(0.125, 0.075, d) * 0.92)
        rgb, alpha = over(rgb, alpha, (0.20, 0.015, 0.02), smooth(0.085, 0.06, d))
        rgb, alpha = over(rgb, alpha, (0.035, 0.004, 0.008), smooth(0.068, 0.04, d))
        relief = relief * smooth(0.06, 0.13, d) + 1.5 * smooth(0.15, 0.095, d) * smooth(0.045, 0.085, d) - 1.6 * smooth(0.06, 0.02, d)
        # blood runs down from the wound
        x, y = where[..., 0] - WOUND.x - 0.02 * np.sin(where[..., 1] * 21), where[..., 1] - WOUND.y
        run = 0
        for dx, long, wd in ((-0.035, 0.42, 0.016), (0.02, 0.6, 0.021), (0.06, 0.27, 0.012)):
            run = np.maximum(run, smooth(wd, wd * 0.45, np.abs(x - dx)) * smooth(-long, -long + 0.06, y) * smooth(0.0, -0.05, y))
        run = run * (where[..., 2] < -0.45)
        rgb, alpha = over(rgb, alpha, (0.23, 0.02, 0.02), run * 0.85)
        # outside the rip there is cloth: only what soaked through, and the shadow of the torn edge
        inside = tear(where)
        skin = smooth(-0.004, 0.004, inside)
        soak = smooth(0.62, 0.2, d + 0.09 * (blotch - 0.5)) * smooth(-0.28, -0.0, inside)
        crgb, calpha = over(np.zeros_like(rgb), np.zeros_like(alpha), (0.17, 0.03, 0.03), np.maximum(soak * 0.7, run * 0.8))
        crgb, calpha = over(crgb, calpha, (0.05, 0.035, 0.03), smooth(-0.03, 0.0, inside) * 0.55)
        rgb, alpha = over(rgb, alpha, (0.05, 0.02, 0.02), smooth(0.05, 0.0, inside) * 0.6) # the cloth's shadow on the skin
        rgb = rgb * skin[..., None] + crgb * (1 - skin)[..., None]
        alpha = alpha * skin + calpha * (1 - skin)
        relief = relief * skin + 0.9 * smooth(-0.035, -0.005, inside) * (1 - skin)
    if part == "head": # the eyes and the mouth keep showing what the player feels
        x, y, z = np.abs(where[..., 0]), where[..., 1], where[..., 2]
        eyes = np.hypot((x - 0.17) / 0.17, (y - 1.5) / 0.14)
        mouth = np.hypot(x / 0.3, (y - 1.14) / 0.17)
        alpha = alpha * (1 - 0.8 * smooth(1.25, 0.7, np.minimum(eyes, mouth)) * (z < 0))
    alpha = np.where(mask, alpha, 0)
    gy, gx = np.gradient(blur(relief, 1))
    n = np.stack([-gx * 2.6, gy * 2.6, np.ones_like(gx)], 2)
    n /= np.linalg.norm(n, axis=2)[..., None]
    flat = alpha < 0.004
    filled = rgb.copy()
    filled[flat] = (0.3, 0.12, 0.1) # so the clear pixels do not bleed a black edge
    save(f"{part}_{stage}", filled, alpha)
    save(f"{part}_{stage}_n", n * 0.5 + 0.5)


def body(only):
    torso, head = load("torso"), load("head")

    def want(p, d):
        if p[1] < -0.05 or (p[1] < 0.75 and p[2] > 0.1):
            return 0.02
        right = smooth(-0.55, 0.25, p[0])
        return (0.06 + 0.24 * right) * (0.8 if p[1] > 0.8 else 1.6) * (0.5 if p[2] > 0.2 else 1)

    def avoid(p): # the big veins go round the eyes, the nose and the mouth
        return 1 + 3 * smooth(0.34, 0.16, np.abs(p[:, 0])) * smooth(-0.35, -0.5, p[:, 2]) * smooth(0.95, 1.1, p[:, 1])

    points = grow([(torso[0], torso[2]), (head[0], head[2])], WOUND, 720, 4, want, avoid)
    print("vein points", len(points), "reach", points[:, 3].max())
    for part, (p, uv, f, size) in (("torso", torso), ("head", head)):
        if part != only:
            continue
        where, mask = texels(p, uv, f, size)
        for stage in STAGES:
            if part == "torso" or stage != "Infection":
                paint(part, stage, points, where, mask)
        if part == "torso":
            patch = np.where(mask, smooth(-0.004, 0.004, tear(where)), 0)
            save("torso_skin", np.ones((*mask.shape, 3)), patch)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    body(sys.argv[sys.argv.index("--") + 1])
