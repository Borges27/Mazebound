"""Makes the textures in ../textures. Run: python src/textures.py (from Art/Map)
concrete_*, steel_*: tiling material maps. ivy_*: the cards ivy.py renders (run it first). face_*: see-through ageing laid over a whole wall face (40 x 90 studs),
post_*: the same for the 16-stud ends, with the joints at the same heights.
bark_*: tiling, fissures run up the image. boards_*: eight strips of timber, see STRIPS in shape.py. leaves: the sheet leaves.py renders (run it first)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "textures"
N = 1024

def noise(rng, h, w, fx, fy=None, octaves=5, gain=0.5):
    """tiling value noise, 0..1; fx, fy = lumps across the image"""
    fy = fy or fx
    total = np.zeros((h, w)); amp = 1.0
    for o in range(octaves):
        cx, cy = max(1, min(fx * 2**o, w // 2)), max(1, min(fy * 2**o, h // 2))
        g = rng.random((cy, cx))
        y, x = np.arange(h) * cy / h, np.arange(w) * cx / w
        yi, xi = y.astype(int), x.astype(int)
        ty, tx = y - yi, x - xi
        ty, tx = (ty * ty * (3 - 2 * ty))[:, None], (tx * tx * (3 - 2 * tx))[None]
        a, b = g[yi % cy], g[(yi + 1) % cy]
        total += amp * ((a[:, xi % cx] * (1 - tx) + a[:, (xi + 1) % cx] * tx) * (1 - ty)
                        + (b[:, xi % cx] * (1 - tx) + b[:, (xi + 1) % cx] * tx) * ty)
        amp *= gain
    total -= total.min()
    return total / total.max()

def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def spots(rng, count, rmin, rmax, size=N):
    """tiling round pits, 0..1"""
    out = np.zeros((size, size))
    for _ in range(count):
        r = rng.uniform(rmin, rmax); cx, cy = rng.integers(0, size, 2); k = int(r + 2)
        yy, xx = np.mgrid[-k:k + 1, -k:k + 1]
        d = np.clip(1 - np.hypot(xx * rng.uniform(0.8, 1.2), yy) / r, 0, 1) ** 0.6
        iy, ix = (cy + yy) % size, (cx + xx) % size
        out[iy, ix] = np.maximum(out[iy, ix], d)
    return out

def save(name, rgb, alpha=None):
    data = np.clip(rgb, 0, 255)
    if alpha is not None:
        data = np.dstack([data, np.clip(alpha, 0, 1) * 255])
    Image.fromarray(np.round(data).astype(np.uint8)).save(OUT / f"{name}.png", optimize=True)

def normal(name, height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(dx)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    save(name, (n * 0.5 + 0.5) * 255)

def grey(name, v):
    save(name, np.repeat((v * 255)[:, :, None], 3, 2))

def mix(a, b, t):
    return a * (1 - t[..., None]) + np.array(b, float) * t[..., None]

def concrete():
    rng = np.random.default_rng(3)
    big, mid, fine = noise(rng, N, N, 3), noise(rng, N, N, 11), noise(rng, N, N, 90, octaves=3)
    pits = np.maximum(spots(rng, 900, 1.5, 4), spots(rng, 70, 4, 11))
    lines = noise(rng, N, N, 4, octaves=6, gain=0.55)
    crack = step(0.0045, 0.0, np.abs(lines - 0.5)) * step(0.52, 0.68, noise(rng, N, N, 3))
    worn = step(0.56, 0.7, noise(rng, N, N, 7, octaves=6, gain=0.62)) # skin gone, stones showing
    stones = noise(rng, N, N, 70, octaves=2)
    tone = 130 + (big - 0.5) * 34 + (mid - 0.5) * 34 + (fine - 0.5) * 20
    rgb = tone[..., None] * np.array([1.0, 0.985, 0.94])
    rgb = mix(rgb, (96, 90, 80), worn * 0.55) + (worn * (stones - 0.5) * 60)[..., None]
    rgb = mix(rgb, (84, 88, 66), step(0.55, 0.85, noise(rng, N, N, 5)) * 0.35)
    rgb = mix(rgb, (42, 40, 36), np.clip(pits * 0.75 + crack * 0.85, 0, 0.9))
    height = big * 0.4 + mid * 0.7 + fine * 0.22 - pits * 0.55 - crack * 0.8 - worn * (0.4 - stones * 0.55)
    save("concrete_color", rgb); normal("concrete_normal", height, 3.2)
    grey("concrete_roughness", 0.86 + (fine - 0.5) * 0.14 + worn * 0.06)

def steel():
    rng = np.random.default_rng(8)
    big, mid, fine = noise(rng, N, N, 4), noise(rng, N, N, 14), noise(rng, N, N, 110, octaves=3)
    rust = step(0.36, 0.62, noise(rng, N, N, 6, octaves=7, gain=0.6))
    deep = step(0.62, 0.8, noise(rng, N, N, 9, octaves=6, gain=0.6)) * rust
    pits = spots(rng, 700, 1.5, 5) * rust
    rgb = (74 + (mid - 0.5) * 26 + (fine - 0.5) * 12)[..., None] * np.array([0.98, 1.0, 1.0])
    rusty = (np.array([92, 58, 40.0]) * (0.72 + 0.55 * mid + 0.3 * (fine - 0.5))[..., None])
    rgb = rgb * (1 - rust[..., None]) + rusty * rust[..., None]
    rgb = mix(rgb, (58, 36, 27), np.clip(deep * 0.75 + pits * 0.5, 0, 0.9))
    save("steel_color", rgb); normal("steel_normal", rust * (0.35 + fine * 0.5) + mid * 0.2 - pits * 0.5 - deep * 0.3, 2.4)
    grey("steel_roughness", 0.5 + rust * 0.4 + (fine - 0.5) * 0.1); grey("steel_metalness", 0.85 * (1 - rust))

HEIGHT, JOINT = 90, 15 # studs

def face(name, seed, width, px, seam):
    """ageing of one wall face, drawn from the top down"""
    rng = np.random.default_rng(seed)
    w, h = px, N
    sx, sy = w / width, h / HEIGHT
    y = (np.arange(h)[:, None] + 0.5) / sy; x = (np.arange(w)[None] + 0.5) / sx # studs from the top left
    rgb, alpha = np.zeros((h, w, 3)), np.zeros((h, w))
    def lay(color, a):
        nonlocal rgb, alpha
        a = np.clip(a, 0, 1); out = a + alpha * (1 - a)
        rgb = np.where(out[..., None] > 1e-6, (np.array(color, float) * a[..., None] + rgb * (alpha * (1 - a))[..., None]) / np.maximum(out, 1e-6)[..., None], np.array(color, float))
        alpha = out
    def runs(top, reach, count, density):
        """water runs: thin columns of uneven length that fade as they go down from `top`"""
        col = noise(rng, 1, w, count, 1, octaves=4, gain=0.65)[0]
        length = reach * (0.25 + 1.1 * noise(rng, 1, w, max(3, count // 2), 1, octaves=3)[0])
        d = y - top
        wobble = 0.75 + 0.5 * noise(rng, h, w, count, 5, octaves=3)
        return np.where(d >= 0, np.exp(-np.maximum(d, 0) / length[None]), 0) * step(1 - density, 1 - density * 0.35, col)[None] * wobble
    blotch, grit = noise(rng, h, w, 5, 9, octaves=6), noise(rng, h, w, 50, 90, octaves=3)
    lay((38, 37, 32), step(0.5, 0.85, blotch) * 0.3)
    lay((30, 30, 27), runs(0, 26, 34, 0.72) * 0.68)
    lay((30, 30, 27), np.exp(-y / 1.6) * (0.45 + 0.4 * grit)) # wet, dirty top edge
    # joints between the cast panels, chipped here and there
    rough = (noise(rng, h, w, 30, 70, octaves=3) - 0.5)
    lines = [np.abs(y - k * JOINT + rough * 0.25) for k in range(1, 6)]
    if seam:
        lines.append(np.abs(x - width / 2 + rough * 0.25) * 1.0 + 0 * y)
    near = np.minimum.reduce([np.broadcast_to(l, (h, w)) for l in lines])
    chip = step(0.6, 0.8, noise(rng, h, w, 16, 36, octaves=4))
    lay((24, 23, 21), step(0.26 + chip * 0.75, 0.1 + chip * 0.45, near) * 0.88)
    for k in range(1, 6):
        lay((34, 33, 29), runs(k * JOINT, rng.uniform(4, 9), 30, 0.5) * 0.5)
        if rng.random() < 0.6:
            lay((176, 172, 158), runs(k * JOINT, rng.uniform(3, 6), 22, 0.2) * 0.42) # lime washed out of the joint
    # tie holes left by the formwork: lime or rust runs out of some
    columns = [width * f for f in ((0.125, 0.375, 0.625, 0.875) if seam else (0.25, 0.75))]
    for k in range(6):
        for f in (4, 11):
            for cx in columns:
                cy = k * JOINT + f; r = np.hypot(x - cx, y - cy)
                kind = rng.random()
                if kind < 0.45:
                    d = y - cy; drip = np.where(d > 0, np.exp(-np.maximum(d, 0) / rng.uniform(1.5, 5)), 0) * np.exp(-((x - cx + 0.12 * np.sin(d * 1.7 + cx)) / (0.22 + 0.03 * np.maximum(d, 0))) ** 2)
                    lay((104, 60, 36) if kind < 0.2 else (178, 174, 160), drip * 0.6)
                lay((18, 17, 16), step(0.42, 0.28, r) * 0.92)
    # algae and moss climb from the wet ground
    up = HEIGHT - y; edge = noise(rng, h, w, 7, 12, octaves=6, gain=0.6)
    lay((52, 62, 34), np.clip(np.exp(-up / 7.5) * (0.35 + 1.3 * edge), 0, 1) * 0.8)
    lay((62, 70, 38), step(0.55, 0.75, edge * np.exp(-up / 16) + grit * 0.12) * 0.75)
    lay((28, 27, 23), np.exp(-up / 0.9) * 0.8)
    save(name, rgb, alpha)

def bark():
    """old oak: hard plates longer than they are wide, with deep fissures between them"""
    rng = np.random.default_rng(41)
    warp_x, warp_y = (noise(rng, N, N, 9, octaves=6, gain=0.6) - 0.5) * 95, (noise(rng, N, N, 5) - 0.5) * 90
    first, second = np.full((N, N), 9e9), np.full((N, N), 9e9)
    tone = np.zeros((N, N))
    yy, xx = np.mgrid[0:N, 0:N]
    for cx, cy, t in zip(rng.uniform(0, N, 170), rng.uniform(0, N, 170), rng.random(170)):
        dx = (xx + warp_x - cx + N / 2) % N - N / 2; dy = (yy + warp_y - cy + N / 2) % N - N / 2
        d = np.hypot(dx, dy * 0.17)
        nearer = d < first
        second = np.where(nearer, first, np.minimum(second, d)); tone = np.where(nearer, t, tone); first = np.where(nearer, d, first)
    plate = step(0, 20, second - first + (noise(rng, N, N, 30, 12, octaves=4) - 0.5) * 16) # some fissures close up
    flakes, fine, big = noise(rng, N, N, 40, 9, octaves=4), noise(rng, N, N, 90, 60, octaves=3), noise(rng, N, N, 3)
    rgb = (108 + (tone - 0.5) * 30 + (flakes - 0.5) * 52 + (fine - 0.5) * 26 + (big - 0.5) * 18)[..., None] * np.array([1.0, 0.9, 0.77])
    rgb = mix(rgb, (50, 40, 31), (1 - plate) * 0.78)
    rgb = mix(rgb, (116, 120, 98), step(0.62, 0.74, noise(rng, N, N, 8, octaves=6, gain=0.62)) * plate * 0.45) # lichen
    rgb = mix(rgb, (66, 70, 40), step(0.55, 0.9, noise(rng, N, N, 6, octaves=7, gain=0.66)) * 0.3)
    save("bark_color", rgb); normal("bark_normal", plate * 1.5 + flakes * 0.9 + fine * 0.3, 3.5)

def timber(name, moss):
    """eight strips, each tiling along the image: 0-4 weathered boards, 5 a darker one, 6 rough-cut end, 7 rope"""
    rng = np.random.default_rng(52)
    H8 = N // 8
    rows, heights = [], []
    for i in range(8):
        v = np.arange(H8)[:, None] / H8; u = np.arange(N)[None] / N
        if i == 7:
            twist = np.abs(((u * 40 + v * 2.2) % 1) - 0.5) * 2; fibre = noise(rng, H8, N, 160, 12, octaves=2)
            h = twist ** 0.6 + fibre * 0.3
            rgb = (62 + 70 * twist + 34 * (fibre - 0.5))[..., None] * np.array([1, 0.88, 0.66])
        elif i == 6:
            h = noise(rng, H8, N, 120, 16, octaves=3); rgb = (66 + 44 * h)[..., None] * np.array([1, 0.84, 0.66])
        else:
            bend = (noise(rng, H8, N, 5, 2, octaves=3) - 0.5) * 0.35
            knots = np.zeros((H8, N))
            for _ in range(rng.integers(3, 6)):
                kx, ky, r = rng.uniform(0, 1), rng.uniform(0.2, 0.8), rng.uniform(0.07, 0.14)
                dx = ((u - kx + 0.5) % 1 - 0.5) * 8
                d = np.hypot(dx * 0.6, v - ky) / r
                bend = bend + np.exp(-(d / 2.2) ** 2) * (v - ky) * 1.6; knots = np.maximum(knots, step(1.0, 0.45, d))
            lines = np.repeat(noise(rng, 512, 1, 1, 26, octaves=5, gain=0.7), 1, 1)[:, 0] # the growth rings, bent round the knots
            grain = lines[np.clip(((v - bend * 0.6) * 380 + 60).astype(int), 0, 511)]
            streak = noise(rng, H8, N, 7, 34, octaves=4, gain=0.65); fine = noise(rng, H8, N, 60, 60, octaves=2)
            split = step(0.028, 0.0, np.abs(v - rng.uniform(0.25, 0.75) - bend * 0.5)) * step(0.45, 0.7, noise(rng, 1, N, 4, 1))
            silver = noise(rng, H8, N, 3, 2, octaves=4)[..., None]
            base = np.array([(116, 100, 82), (128, 112, 92), (104, 88, 70), (122, 110, 95), (110, 92, 70), (80, 66, 52)][i], float)
            grey = np.full(3, base.mean() * 1.06)
            rgb = (base * (1 - silver * 0.55) + grey * silver * 0.55) * (0.62 + 0.42 * grain + 0.34 * streak + 0.16 * (fine - 0.5))[..., None]
            rgb = mix(rgb, (48, 34, 24), np.clip(knots * 0.75 + split * 0.9, 0, 0.92))
            edge = step(0.09, 0.0, np.minimum(v, 1 - v)) * (0.4 + 0.6 * streak)
            rgb = mix(rgb, (44, 36, 28), np.broadcast_to(edge, knots.shape) * 0.65)
            if moss:
                patch, tuft = noise(rng, H8, N, 9, 2, octaves=7, gain=0.7), noise(rng, H8, N, 150, 20, octaves=2)
                rgb = rgb * 0.8
                moss_rgb = np.array([62, 66, 32.0]) * (0.6 + 0.8 * tuft)[..., None]
                cover = (step(0.5, 0.78, patch + (tuft - 0.5) * 0.18 + edge * 0.12) * 0.8)[..., None]
                rgb = rgb * (1 - cover) + moss_rgb * cover
            h = grain * 0.55 + streak * 0.6 - split * 1.2 - knots * 0.3 - edge * 0.4
        rows.append(np.broadcast_to(rgb, (H8, N, 3))); heights.append(np.broadcast_to(h, (H8, N)))
    save(f"{name}_color", np.concatenate(rows))
    if not moss:
        normal(f"{name}_normal", np.concatenate(heights), 2.6)

def card(kind):
    """the renders leave black under the see-through pixels; spreads the leaf colour there, so edges do not go dark"""
    source = Image.open(OUT.parent / "out" / f"{kind}.png")
    data = np.asarray(source, float); a = data[..., 3:] / 255
    color, weight = data[..., :3] * a, a * 255
    filled = data[..., :3] * (a > 0.9); done = a[..., 0] > 0.9
    for radius in (1, 3, 9, 30, 120):
        blur = lambda m: np.asarray(Image.fromarray(m.astype(np.uint8)).filter(ImageFilter.BoxBlur(radius)), float)
        total = blur(weight[..., 0]); spread = np.dstack([blur(color[..., i]) for i in range(3)]) / np.maximum(total, 1)[..., None] * 255
        ready = ~done & (total > 6)
        filled[ready] = spread[ready]; done |= ready
    save(kind, filled, a[..., 0])

OUT.mkdir(exist_ok=True)
JOBS = {"concrete": concrete, "steel": steel, "face_a": lambda: face("face_a", 21, 40, 1024, True), "face_b": lambda: face("face_b", 22, 40, 1024, True),
        "face_c": lambda: face("face_c", 23, 40, 1024, True), "post_a": lambda: face("post_a", 31, 16, 512, False),
        "ivy_hang": lambda: card("ivy_hang"), "ivy_climb": lambda: card("ivy_climb"), "ivy_clump": lambda: card("ivy_clump"),
        "bark": bark, "boards": lambda: timber("boards", False), "roof": lambda: timber("roof", True), "leaves": lambda: card("leaves")}
for job in sys.argv[1:] or JOBS:
    JOBS[job]()
