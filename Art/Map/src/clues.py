"""Makes the see-through marks that lead to the Alpha, and the numbers of the sectors. Run: python src/clues.py (from Art/Map)
clue_print: where one blade of a leg went into the concrete, the way it went up the image. clue_claws: a climb, towards the top right.
clue_oil: a leak that runs to the right. clue_drawing: the sheet in the hand of the earlier Glader. number_1 to number_8: stencils."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from textures import noise, save, step


def soft(mask, r):
    return np.asarray(Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), float) / 255


def groove(h, w, lines, rng, scale=1.0):
    """lines = [(points, width)]: depth of the gouges, deepest in the middle, with broken edges"""
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    rough = noise(rng, h, w, 40, octaves=4) - 0.5
    fine = noise(rng, h, w, 120, octaves=2) - 0.5
    depth = np.zeros((h, w))
    for points, widths in lines:
        best = np.zeros((h, w))
        p = np.array(points, float)
        for k in range(len(p) - 1):
            a, b = p[k], p[k + 1]
            d = b - a
            t = np.clip(((xx - a[0]) * d[0] + (yy - a[1]) * d[1]) / max(d @ d, 1e-6), 0, 1)
            away = np.hypot(xx - a[0] - t * d[0], yy - a[1] - t * d[1])
            wide = widths[k] * (1 - t) + widths[k + 1] * t
            best = np.maximum(best, 1 - (away + (rough * 9 + fine * 5) * scale) / np.maximum(wide, 0.1) * 1.0)
        depth = np.maximum(depth, best)
    return depth


def carved(name, depth, rng, rim, dust):
    """broken concrete: dark inside, lit on the lower edge, pale and powdery around"""
    h, w = depth.shape
    cut = step(0.0, 0.18, depth)
    solid = soft(cut, 1.2)
    light = np.roll(solid, -rim, 0) - np.roll(solid, rim, 0)  # lit from above: the lower lip shines
    grain = noise(rng, h, w, 90, octaves=3)
    inside = 62 - 40 * step(0.1, 0.75, depth) + 26 * (grain - 0.5) + 105 * np.clip(-light, 0, 1) - 30 * np.clip(light, 0, 1)
    halo = soft(cut, dust) * (0.35 + 0.9 * step(0.45, 0.7, noise(rng, h, w, 26, octaves=4)))
    chips = step(0.72, 0.78, noise(rng, h, w, 70, octaves=2)) * soft(cut, dust * 0.8)
    powder = np.clip(halo * 0.5 + chips * 0.9, 0, 0.8)
    value = inside * cut + (186 + 24 * (grain - 0.5)) * (1 - cut)
    alpha = np.maximum(cut * 0.96, powder * (1 - cut))
    edge = np.minimum.reduce([step(0, 20, np.mgrid[0:h, 0:w][1]), step(0, 20, w - 1 - np.mgrid[0:h, 0:w][1]), step(0, 20, np.mgrid[0:h, 0:w][0]), step(0, 20, h - 1 - np.mgrid[0:h, 0:w][0])])
    save(name, np.dstack([value * 1.0, value * 0.97, value * 0.9]), alpha * edge)


def prints():
    rng = np.random.default_rng(3)
    # dragged in from below, deepest where it pushed off, and a second, smaller point beside it
    carved("clue_print", groove(512, 512, [
        ([(216, 430), (226, 330), (250, 230), (262, 130)], [5, 20, 40, 16]),
        ([(330, 360), (322, 290), (312, 232)], [3, 15, 7]),
        ([(262, 130), (270, 84)], [14, 3]),
    ], rng, 0.9), rng, 4, 22)


def claws():
    rng = np.random.default_rng(5)
    lines = []
    for x, y0, y1, wide in ((90, 930, 300, 17), (232, 985, 120, 25), (372, 900, 70, 22), (520, 800, 210, 14)):
        n = 7
        pts = [(x + 190 * (k / n) ** 1.35 + rng.uniform(-9, 9), y0 + (y1 - y0) * k / n) for k in range(n + 1)]
        lines.append((pts, [wide * (0.2 + 0.95 * np.sin(np.pi * min(1, (k + 0.5) / n) ** 0.7)) for k in range(n)] + [2]))
    # one blade slipped and bit again
    lines.append(([(470, 640), (520, 600), (600, 520), (640, 430)], [3, 12, 11, 2]))
    carved("clue_claws", groove(1024, 768, lines, rng, 1.1), rng, 5, 16)


def oil():
    rng = np.random.default_rng(9)
    h, w = 512, 1024
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    lump = (noise(rng, h, w, 10, 5, octaves=4) - 0.5)
    wet = 1 - np.hypot((xx - 170) / 1.25, yy - 262) / 105 + lump * 1.2
    x, y = 250.0, 262.0
    k = 0
    while x < 985:
        r = rng.uniform(7, 24) * (1 - 0.6 * (x - 250) / 735)
        wet = np.maximum(wet, 1 - np.hypot((xx - x) / rng.uniform(1.1, 2.3), yy - y) / r + lump * 0.5)
        if k % 3 == 0:  # a run between two drops
            wet = np.maximum(wet, 1 - np.hypot(np.maximum(np.abs(xx - x - 26) - 26, 0), yy - y) / (r * 0.4) + lump * 0.6)
        for _ in range(3):
            wet = np.maximum(wet, 1 - np.hypot(xx - x - rng.normal(0, 30), yy - y - rng.normal(0, 30)) / rng.uniform(2, 5))
        x += rng.uniform(34, 62) + 0.06 * (x - 250)
        y = 262 + (y - 262) * 0.7 + rng.normal(0, 9)
        k += 1
    body = step(0, 0.12, wet)
    shine = step(0.55, 0.75, noise(rng, h, w, 14, 7, octaves=3)) * step(0.15, 0.5, wet)
    stain = soft(body, 14) * 0.45
    value = 20 + 34 * shine
    save("clue_oil", np.dstack([value * 1.15, value, value * 0.82]), np.maximum(body * 0.93, stain))


def drawing():
    rng = np.random.default_rng(11)
    N = 512
    page = Image.new("L", (N * 2, N * 2), 0)
    d = ImageDraw.Draw(page)

    def stroke(points, width, passes=2):
        for _ in range(passes):
            last = None
            for a, b in zip(points, points[1:]):
                n = max(2, int(np.hypot(b[0] - a[0], b[1] - a[1]) / 9))
                for k in range(n + 1):
                    q = (a[0] + (b[0] - a[0]) * k / n + rng.normal(0, 1.5), a[1] + (b[1] - a[1]) * k / n + rng.normal(0, 1.5))
                    if last:
                        d.line([last, q], fill=int(rng.uniform(150, 250)), width=max(1, int(width + rng.normal(0, 1))))
                    last = q

    def wall(x, y, w, h):
        stroke([(x, y), (x + w, y + 6), (x + w - 4, y + h), (x + 3, y + h - 5), (x, y)], 6)
        for k in range(12):
            t = y + 20 + k * (h - 40) / 12
            stroke([(x + 8, t + 26), (x + w - 9, t)], 3, 1)

    def arrow(x0, x1, y):
        s = 1 if x1 > x0 else -1
        stroke([(x0, y), (x1, y - 4)], 8)
        stroke([(x1 - 34 * s, y - 28), (x1, y - 4), (x1 - 30 * s, y + 22)], 8)

    wall(270, 250, 90, 500)
    wall(664, 240, 90, 510)
    arrow(372, 440, 330), arrow(654, 584, 330)
    # the thing between them
    stroke([(470, 560), (452, 500), (476, 440), (520, 420), (560, 446), (574, 510), (552, 566), (506, 580), (470, 560)], 9, 3)
    for a, b, c in (((462, 470), (420, 420), (412, 490)), ((458, 530), (414, 540), (404, 610)), ((568, 470), (604, 416), (618, 492)), ((566, 536), (606, 548), (622, 616))):
        stroke([a, b, c], 7)
    stroke([(520, 420), (500, 372), (540, 350), (570, 384)], 8)
    # a crank on each side, and somebody at it
    for x, s in ((140, 1), (884, -1)):
        stroke([(x + 46 * np.cos(t), 520 + 46 * np.sin(t)) for t in np.linspace(0, 6.5, 22)], 7)
        stroke([(x - 46, 520), (x + 46, 520)], 5, 1), stroke([(x, 474), (x, 566)], 5, 1)
        px = x
        stroke([(px + 20 * np.cos(t), 640 + 20 * np.sin(t)) for t in np.linspace(0, 6.4, 12)], 5)
        stroke([(px, 660), (px, 730), (px - 22, 790)], 6), stroke([(px, 730), (px + 24, 788)], 6), stroke([(px - 28, 640 + 46), (px, 676), (px + 28, 640 + 40)], 5)
    stroke([(200, 860), (830, 846)], 5, 1)
    ink = np.asarray(page.filter(ImageFilter.GaussianBlur(1.4)).resize((N, N), Image.LANCZOS), float) / 255
    tooth = noise(rng, N, N, 130, octaves=2)
    ink = ink * (0.55 + 0.75 * tooth)
    fibres, age = noise(rng, N, N, 60, octaves=3), noise(rng, N, N, 4, octaves=5)
    tone = 1 - 0.1 * (fibres - 0.5) - 0.28 * step(0.5, 0.9, age)
    yy, xx = np.mgrid[0:N, 0:N]
    for fold in (np.abs(xx - 258 + 3 * (fibres - 0.5)), np.abs(yy - 250)):
        tone = tone * (1 - 0.2 * np.exp(-(fold / 1.6) ** 2)) + 0.05 * np.exp(-((fold - 4) / 3) ** 2)
    side = np.minimum.reduce([xx, yy, N - 1 - xx, N - 1 - yy]) + 16 * (noise(rng, N, N, 22, octaves=4) - 0.5)
    tone = tone * (0.72 + 0.28 * step(0, 70, side))
    paper = np.dstack([tone * 206, tone * 184, tone * 142])
    save("clue_drawing", paper * (1 - 0.86 * np.clip(ink, 0, 1))[..., None], step(7, 10, side + 2))


def numbers():
    font = ImageFont.truetype("C:/Windows/Fonts/impact.ttf", 560)
    for n in range(1, 9):
        rng = np.random.default_rng(20 + n)
        N = 512
        page = Image.new("L", (N, N), 0)
        d = ImageDraw.Draw(page)
        d.text((N / 2, N / 2), str(n), font=font, fill=255, anchor="mm")
        if n in (4, 6, 8):  # the bridges that hold the middle of a stencil
            d.rectangle((N / 2 - 9, 0, N / 2 + 9, N), fill=0)
        mask = np.asarray(page.filter(ImageFilter.GaussianBlur(2)), float) / 255
        peel = noise(rng, N, N, 7, octaves=6)
        scratch = noise(rng, N, N, 60, 8, octaves=3)
        runs = noise(rng, N, N, 34, 2, octaves=3)
        keep = step(0.25, 0.37, peel) * (0.55 + 0.45 * step(0.28, 0.4, scratch)) * (1 - 0.35 * step(0.55, 0.8, runs))
        over = soft(mask, 9) * 0.16  # sprayed under the edge
        value = 196 + 30 * (noise(rng, N, N, 50, octaves=3) - 0.5)
        save(f"number_{n}", np.dstack([value, value * 0.94, value * 0.8]), np.maximum(mask * keep * 0.86, over * keep))


if __name__ == "__main__":
    prints(), claws(), oil(), drawing(), numbers()
