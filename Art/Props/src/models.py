"""The things themselves. Sizes in studs; a hand is about 0.6 wide."""
import math, random
from mathutils import Vector, Matrix
from kit import Prop, around, move, TAU

PI = math.pi


def axe():
    p = Prop("Axe", 1.3, 3)
    # hickory haft: slim in the middle, a fawn's foot at the end so that it cannot slip out of the hand
    p.sweep([(0, -.13, 1.24, .05, .10), (0, -.10, 1.17, .068, .135), (0, -.05, 1.03, .066, .112), (0, -.005, .84, .06, .09), (0, .025, .5, .06, .088),
             (0, .015, .1, .062, .09), (0, -.012, -.35, .062, .092), (0, -.01, -.8, .064, .1), (0, 0, -1.12, .07, .115), (0, 0, -1.6, .062, .108)], "haft", 10, caps="end")
    head = [(.27, .1, .14, 0, .5), (.24, .118, .158, 0, .2), (.13, .13, .165, 0, 0), (-.02, .135, .158, 0, 0), (-.14, .108, .152, 0, 0), (-.27, .066, .168, .0, 0), (-.40, .042, .208, .01, .15),
            (-.47, .031, .238, .025, .85), (-.575, .014, .285, .05, 1), (-.625, .003, .3, .065, 1)]
    verts, g, w, n = [], [], [], 16
    for y, hx, hz, bow, wear in head:
        for k in range(n):
            a = TAU * (k + .5) / n
            c, s = math.cos(a), math.sin(a)
            c, s = math.copysign(abs(c) ** .55, c), math.copysign(abs(s) ** .55, s)
            z = hz * s
            verts.append((hx * c, y + bow * s * s, -1.37 + z)); g.append((hx * c, y, z)); w.append(wear)
    f = [[i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k] for i in range(len(head) - 1) for k in range(n)]
    f += [list(range(n)), list(range((len(head) - 1) * n, len(head) * n))]
    p.add(verts, f, "iron", g, w)
    p.sweep([(0, 0, -1.55, .012, .075), (0, 0, -1.615, .016, .08)], "iron", 4, power=9, wear=[.4, .6])
    return p


def saw():
    p = Prop("Saw", 1.15, 4)
    teeth, z = [], -.62
    n = 27
    step = (2.44 - .66) / n
    for i in range(n):
        z0 = -.66 - i * step
        teeth += [(z0, -.25), (z0 - step * .5, -.31)]
    outline = [(-.47, .27), (-.47, -.2), (-.62, -.25)] + teeth + [(-2.44, -.25), (-2.47, -.2), (-2.47, .03), (-2.42, .075), (-1.5, .2)]
    p.plate(outline, .03, "blade", wear=lambda y, z: 1.0 if y < -.24 and z < -.6 else 0.0)
    outer = [(.21, .41), (-.08, .36), (-.36, .37), (-.58, .29), (-.68, .12), (-.57, -.02), (-.63, -.17), (-.52, -.34), (-.22, -.35), (.02, -.37), (.21, -.45), (.17, -.27), (.095, -.1), (.095, .1), (.16, .27)]
    hole = [(-.13, .22), (-.27, .23), (-.385, .1), (-.37, -.08), (-.27, -.23), (-.13, -.22), (-.1, 0)]
    p.plate(outer, .17, "handle", [hole], .045, True, 3)
    for z, y in ((-.5, .2), (-.52, .07), (-.5, -.2)):
        for s in (-1, 1):
            p.revolve([(0, .02), (.032, .018), (.042, .004), (.042, -.03), (0, -.03)][::-1], "brass", 10, at=move(s * .083, y, z) @ around("Z", -s * PI / 2), wear=[.5] * 5)
    return p


def hammer():
    p = Prop("Hammer", 1.35, 5)
    p.sweep([(0, 0, .37, .055, .075), (0, 0, .32, .074, .1), (0, 0, .15, .072, .1), (0, 0, -.1, .062, .086), (0, 0, -.45, .05, .07), (0, 0, -.75, .054, .078), (0, 0, -1.1, .056, .082)], "haft", 10, caps="end")
    c = -.98
    p.sweep([(0, .16, c, .07, .085), (0, .1, c, .098, .112), (0, -.08, c, .1, .112), (0, -.15, c, .078, .085), (0, -.21, c, .076, .08), (0, -.245, c, .118, .122), (0, -.345, c, .122, .126), (0, -.37, c, .104, .108)],
            "iron", 12, up=(0, 0, 1), power=2.8, wear=[0, .1, 0, 0, 0, .35, .7, 1])
    for s in (-1, 1):
        p.sweep([(s * .04, .1, c, .05, .1), (s * .047, .22, c + .012, .045, .085), (s * .06, .34, c + .055, .038, .06), (s * .075, .43, c + .125, .032, .036), (s * .088, .49, c + .215, .024, .01)],
                "iron", 8, up=(0, 0, 1), power=3, wear=[0, 0, .1, .45, 1])
    return p


def spoonish(name, wood, start, bowl_z, r, long, thick, seed, dens):
    p = Prop(name, dens, seed)
    near = bowl_z + r * long * .8
    span = start - near
    path = [(0, .02, start, thick * .7, thick * .55), (0, .02, start - .05 * span, thick * 1.25, thick * .95), (0, .01, start - .3 * span, thick, thick * .85), (0, 0, start - .7 * span, thick * .85, thick * .85), (0, .02, near, thick * 1.05, thick * .8)]
    p.sweep(path, wood, 8)
    prof = [(0, -r * .82), (r * .5, -r * .72), (r * .85, -r * .4), (r, 0), (r * .98, .1 * r), (r * .84, .08 * r), (r * .7, -r * .28), (r * .4, -r * .52), (0, -r * .58)]
    p.revolve(prof, wood, 14, at=move(0, .03, bowl_z) @ Matrix.Diagonal((1, 1, long, 1)), wear=[0, 0, 0, .3, .6, .3, 0, 0, 0])
    return p


def pestle():
    p = Prop("Pestle", 1.1, 7)
    p.revolve([(0, .23), (.075, .215), (.11, .16), (.105, .08), (.078, -.05), (.078, -.28), (.11, -.44), (.152, -.58), (.15, -.67), (.1, -.735), (0, -.75)], "stone", 14, axis="z", wear=[.2, .3, .2, 0, 0, 0, 0, .3, .8, 1, 1])
    return p


def mortar():
    p = Prop("Mortar", .9, 8)
    p.revolve([(0, 0), (.27, 0), (.3, .03), (.29, .09), (.22, .14), (.3, .27), (.385, .43), (.42, .6), (.405, .63), (.345, .625), (.31, .5), (.25, .38), (0, .34)], "stone", 22, wear=[0, 0, .3, 0, 0, 0, 0, .3, .8, .5, .3, 0, 0])
    r = random.Random(3)
    p.disc(.3, .47, "paste", 14, 3, lambda x, z: .03 * math.sin(x * 21) * math.cos(z * 17) + .1 * (x * x + z * z))
    for i in range(7):
        a = r.random() * TAU
        p.leaf((.15 * math.cos(a), .49, .15 * math.sin(a)), (math.cos(a + 1), .3, math.sin(a + 1)), .16, .08)
    return p


def charcoal():
    p = Prop("Charcoal", 1.2, 9)
    p.sweep([(0, 0, .13, .035, .03), (.004, 0, .1, .058, .05), (-.006, .008, -.05, .06, .054), (.006, 0, -.2, .056, .052), (0, -.006, -.36, .054, .046), (.004, 0, -.45, .036, .034), (0, 0, -.5, .008, .008)], "coal", 7, wobble=.22)
    return p


def bandage():
    p = Prop("Bandage", 1, 10)
    p.sweep([(-.21, 0, -.15, .185, .185), (-.2, 0, -.15, .2, .2), (0, 0, -.15, .203, .203), (.2, 0, -.15, .2, .2), (.21, 0, -.15, .185, .185)], "cloth", 18, up=(0, 1, 0), caps="roll")
    path = []
    for i in range(9):
        t = i / 8
        path.append((.02 * math.sin(t * 5), .2 - .17 * t * t + .03 * math.sin(t * 7), -.18 - .85 * t, .185 - .012 * math.sin(t * 9), .008))
    p.sweep(path, "cloth", 4, power=9)
    return p


def stew(p, r, y, bits, seg=18):
    p.disc(r, y, "stew", seg, 4, lambda x, z: .012 * math.sin(x * 9 / r) * math.cos(z * 7 / r))
    for i in range(bits):
        a, d = p.rng.random() * TAU, r * .8 * math.sqrt(p.rng.random())
        s = (.05 + .035 * p.rng.random()) * (.6 + .7 * r)
        p.ball((d * math.cos(a), y + s * .15, d * math.sin(a)), (s, s * .6, s * .8), ("carrot", "potato", "potato", "leaf")[i % 4], 6, 4, .25, around("Y", a))


def bowl():
    p = Prop("Bowl", .9, 11)
    p.revolve([(0, -.17), (.17, -.17), (.18, -.2), (.21, -.2), (.22, -.15), (.31, -.04), (.365, .1), (.36, .13), (.335, .13), (.3, .03), (.24, -.04), (0, -.05)], "bowlwood", 20, wear=[0, 0, 0, 0, 0, 0, .3, .9, .5, 0, 0, 0])
    stew(p, .32, .075, 7, 14)
    return p


def bail(p, r, y, back, thick, mat="iron", grip=False):
    """An iron handle folded down behind the rim, and the ears that hold it."""
    path = []
    for i in range(15):
        a = PI * i / 14
        path.append((r * math.cos(a), y - back * math.sin(a), (r * 1.02) * math.sin(a), thick, thick))
    p.sweep(path, mat, 6)
    for s in (-1, 1):
        p.sweep([(s * (r - .1), y + .13, 0, thick * 1.7, thick), (s * (r - .02), y + .1, 0, thick * 1.9, thick), (s * (r + .015), y, 0, thick * 2, thick), (s * (r - .02), y - .1, 0, thick * 1.9, thick), (s * (r - .1), y - .13, 0, thick * 1.7, thick)], mat, 6, up=(1, 0, 0), power=3)


def pot():
    p = Prop("Pot", .75, 12)
    p.revolve([(0, -.86), (.42, -.82), (.74, -.64), (.93, -.33), (1, .02), (.965, .36), (.85, .62), (.84, .7), (.93, .84), (.94, .9), (.88, .905), (.8, .78), (.77, .68), (0, .62)], "cast", 28, wear=[0, 0, 0, 0, .15, .1, 0, 0, .5, .8, .6, 0, 0, 0])
    p.revolve([(.955, .3), (.995, .32), (.985, .37), (.945, .38)], "cast", 28, wear=[0, .7, .7, 0], closed=False)
    stew(p, .81, .76, 16, 22)
    for i in range(3):
        a = TAU * i / 3 + PI / 2
        p.sweep([(.5 * math.cos(a), -.6, .5 * math.sin(a), .14, .14), (.6 * math.cos(a), -.82, .6 * math.sin(a), .095, .095), (.66 * math.cos(a), -1, .66 * math.sin(a), .075, .075)], "cast", 7, up=(math.cos(a), 0, math.sin(a)))
    bail(p, 1.0, .62, .16, .035)
    return p


def bottle():
    p = Prop("Bottle", .8, 13)
    p.revolve([(0, .02), (.13, 0), (.17, .015), (.18, .06), (.18, .34), (.165, .41), (.11, .47), (.07, .515), (.064, .62), (.085, .635), (.085, .685), (.055, .69), (0, .69)], "glass", 16)
    p.revolve([(0, .64), (.052, .66), (.06, .76), (.05, .775), (0, .775)], "cork", 9)
    p.revolve([(.183, .1), (.186, .1), (.186, .285), (.183, .285)], "paper", 11, arc=(-1.9, 1.7), closed=False)
    for y in (.548, .575):
        p.revolve([(.075, y - .012), (.088, y), (.075, y + .012)], "twine", 12, closed=False)
    return p


def basket(p, fill, inside="soil"):
    """Willow: the weave is drawn by the material, the braided rim and the two handles are modelled."""
    p.revolve([(0, -.45), (.66, -.45), (.73, -.4), (.79, -.1), (.845, .2), (.87, .42)], "wicker", 26, gscale=1.0, closed=False)
    p.revolve([(.87, .42), (.80, .42), (.76, .1)], "wicker", 26, gscale=1.0, closed=False)
    for ph in (0, PI):
        path = [((.845 + .03 * math.cos(9 * a + ph)) * math.cos(a), .425 + .035 * math.sin(9 * a + ph), (.845 + .03 * math.cos(9 * a + ph)) * math.sin(a), .036, .036) for a in (TAU * i / 45 for i in range(46))]
        p.sweep(path, "willow", 5)
    for s in (-1, 1):
        p.sweep([(s * (.86 + .1 * math.sin(PI * i / 8)), .36 + .17 * math.sin(PI * i / 8), -.24 + .06 * i, .035, .035) for i in range(9)], "willow", 6)
    p.disc(.8, fill, inside, 16, 3, lambda x, z: .1 * (1 - (x * x + z * z) / .64))


def potato(p, x, y, z, s):
    p.ball((x, y, z), (s * 1.25, s * .85, s), "potato", 10, 7, .1, around("Y", p.rng.random() * 6))


def carrot(p, x, y, z, yaw, pitch, l=.62):
    way = Vector((math.cos(yaw) * math.cos(pitch), math.sin(pitch), math.sin(yaw) * math.cos(pitch)))
    q = Vector((x, y, z))
    path = [(*(q + way * (l * t)), r, r) for t, r in ((0, .03), (.03, .085), (.12, .1), (.45, .075), (.8, .04), (1, .006))]
    p.sweep(path, "carrot", 8, up=(.1, 1, .2))
    for i in range(4):
        p.leaf(q, -way + Vector((p.rng.random() - .5, .35 + p.rng.random() * .3, p.rng.random() - .5)) * .8, .32, .09)


def vegetables():
    p = Prop("Vegetables", .62, 14)
    basket(p, .3)
    for a in ((-.42, .5, .3, .2), (-.1, .52, .5, .17), (.42, .5, .38, .19), (.18, .56, .12, .2), (-.5, .48, -.12, .18)):
        potato(p, *a)
    carrot(p, .55, .56, -.1, 2.7, -.05); carrot(p, .48, .62, -.32, 2.95, .02, .7); carrot(p, .3, .56, -.52, 2.5, 0, .55)
    # a cabbage: leaves closing round a heart
    c = Vector((-.32, .66, -.38))
    p.ball(c, (.25, .22, .25), "cabbage", 12, 8, .05)
    for i in range(7):
        a = TAU * i / 7
        for t in (0,):
            p.leaf(c + Vector((.12 * math.cos(a), -.2, .12 * math.sin(a))), (math.cos(a) * .9, 1.0, math.sin(a) * .9), .42, .4, "cabbage", .1)
    return p


def berries():
    p = Prop("Berries", .6, 15)
    basket(p, .32)
    n = 58
    for i in range(n):
        d, a = .74 * math.sqrt((i + .5) / n), i * 2.39996
        s = .085 + .02 * p.rng.random()
        p.ball((d * math.cos(a), .45 + .13 * (1 - (d / .74) ** 2) + .03 * p.rng.random(), d * math.sin(a)), (s, s, s), "berry", 7, 4, 0, around("X", p.rng.random() * 2))
    for x, z, a in ((-.3, .35, 2.4), (.4, -.2, -.5), (.05, -.5, 4.5)):
        for k in range(2):
            p.leaf((x, .6, z), (math.cos(a + k), .35, math.sin(a + k)), .32, .17)
    return p


def herbs():
    p = Prop("Herbs", .62, 16)
    basket(p, .3, "herbs")
    for i in range(24):  # cut and thrown in, lying across each other
        d, a = .6 * math.sqrt((i + .5) / 24), i * 2.39996
        root = Vector((d * math.cos(a), .37, d * math.sin(a)))
        b0 = p.rng.random() * TAU
        lean = Vector((math.cos(b0), .42 + .3 * p.rng.random(), math.sin(b0))).normalized()
        root -= lean * .16
        h = .42 + .12 * p.rng.random()
        p.sweep([(*root, .014, .014), (*(root + lean * h), .008, .008)], "stem", 3, up=(1, 0, .1))
        for k in range(4):
            b = a + k * 2.4
            p.leaf(root + lean * h * (.4 + .19 * k), lean + Vector((math.cos(b), .25, math.sin(b))) * .9, .28 - .02 * k, .14)
    return p


def bucket():
    p = Prop("Water", .75, 17)
    R = lambda y: .665 + .085 * (y + .65) / 1.3
    p.revolve([(0, -.6), (R(-.6) - .07, -.6), (R(-.65) - .06, -.65), (R(-.65), -.65), (R(0), 0), (R(.65), .65), (R(.65) - .075, .65), (R(.4) - .075, .4)], "staves", 24, gscale=1.0, closed=False, wear=[0, 0, .2, .5, 0, .8, .6, .1])
    for y in (-.42, .34):
        p.revolve([(R(y - .06), y - .06), (R(y) + .02, y - .055), (R(y) + .022, y + .055), (R(y + .06), y + .06)], "iron", 24, closed=False, wear=[0, .3, .3, 0])
    p.disc(R(.45) - .06, .47, "water", 20, 3, lambda x, z: .008 * math.sin(x * 11 + z * 5))
    bail(p, .775, .5, .12, .028)
    return p


def billet(p, length, r, span, at, seed=0):
    """A split of firewood along x: bark on the round side, torn wood on the two others."""
    n, m = 6, 5
    rows, rng = [], p.rng
    off = [(rng.random() - .5) * .05 for _ in range(n)]
    for i in range(n):
        x = length * (i / (n - 1) - .5)
        ring = [(x, -r * .32 + off[i] * .6, off[i])]
        for k in range(m + 1):
            a = PI / 2 - span / 2 + span * k / m
            q = r * (1 + (rng.random() - .5) * .07)
            ring.append((x, q * math.sin(a) - r * .32, q * math.cos(a)))
        rows.append(ring)
    c = m + 2
    verts = [v for ring in rows for v in ring]
    quad = lambda i, k: [i * c + k, i * c + (k + 1) % c, (i + 1) * c + (k + 1) % c, (i + 1) * c + k]
    bark = [quad(i, k) for i in range(n - 1) for k in range(1, c - 1)]
    split = [quad(i, k) for i in range(n - 1) for k in (0, c - 1)]
    ends = [list(range(c)), list(range((n - 1) * c, n * c))]
    along = [(v[1], v[2], v[0]) for v in verts]
    p.body(verts, [(bark, "bark", None), (split, "split", None), (ends, "end", [(v[1] + r * .32, v[2], 7.) for v in verts])], along, at)


def firewood():
    p = Prop("Firewood", .6, 18)
    X = lambda a: around("X", a)
    billet(p, 2.55, .42, 1.7, move(0, -.28, -.3) @ X(.2))
    billet(p, 2.35, .4, 1.6, move(.1, -.26, .28) @ X(-.5) @ around("Y", .06))
    billet(p, 2.6, .44, 1.5, move(-.08, .12, .02) @ around("Y", -.08) @ X(2.9))
    billet(p, 2.2, .36, 1.9, move(.12, .36, .27) @ around("Y", .12) @ X(.5))
    billet(p, 2.3, .34, 1.7, move(-.05, .38, -.24) @ around("Y", -.05) @ X(-.7))
    return p


def stick():
    p = Prop("Stick", .5, 19)
    billet(p, 2.6, .36, 1.9, move(0, -.06, 0))
    return p


def log():
    p = Prop("Log", .42, 20)
    path = [(-2.6 + 5.2 * i / 7, .02 * math.sin(i * 1.7), .025 * math.cos(i * 1.3), .5 + .018 * math.sin(i * 2.1) + .012 * (3.5 - i) / 3.5, .5 + .015 * math.cos(i * 1.7)) for i in range(8)]
    p.sweep(path, "bark", 16, caps="end", wobble=.05)
    for x, a, l in ((-1.1, .7, .64), (.9, 3.3, .62), (1.7, 5.2, .6)):
        d = Vector((.25, math.sin(a), math.cos(a)))
        p.sweep([(x, *(d.yz * .4), .13, .13), (x + .06, *(d.yz * l), .095, .095)], "bark", 7, up=(1, 0, 0), caps="end", wobble=.1)
    return p


def planks():
    p = Prop("Planks", .5, 21)
    for l, w, at in ((5.4, .95, move(0, -.2, 0)), (5.1, .93, move(.12, 0, .04) @ around("Y", .03)), (5.3, .9, move(-.1, .2, -.05) @ around("Y", -.04))):
        path = [(l * (i / 5 - .5), .012 * math.sin(i * 1.4 + l), 0, w / 2, .085) for i in range(6)]
        p.sweep(path, "board", 8, power=14, caps="end", at=at)
    return p


def bunch():
    p = Prop("Bunch", .75, 22)
    for i in range(13):
        a, s = i * 2.4, .09 * math.sqrt(i / 13)
        x, y = s * math.cos(a), .13 + s * math.sin(a)
        fan = Vector((x * 2.6 + (p.rng.random() - .5) * .1, .13 + abs(y - .13) * 1.6 + .04, -.12 - .28 * p.rng.random()))
        p.sweep([(x * 1.5, max(.02, y), .62 + .1 * p.rng.random(), .013, .013), (x * .7, .13 + (y - .13) * .7, .32, .013, .013), (*fan, .008, .008)], "stem", 3)
        for k in range(4):
            q = Vector((x * .7, .13, .32)).lerp(fan, .4 + .2 * k)
            b = a + k * 2.4
            p.leaf(q, (math.cos(b) * .9, .15 + .4 * abs(math.sin(b)), -.75), .27, .12)
    for z in (.29, .32, .35):
        p.revolve([(.075, z - .016), (.094, z), (.075, z + .016)], "twine", 12, axis="z", at=move(0, .13, 0), closed=False)
    return p


def scrap():
    """A plate torn off the Alpha: bent, one edge ripped, with a piece of its frame and the hose that fed it."""
    p = Prop("Scrap", 1.0, 31)
    across, along = 9, 12
    def sheet(u, v, side):
        x, z = (u - .5) * 1.9 * (1 - .22 * v), (v - .5) * 3.1
        torn = p_edge[min(along, int(v * along + .5))]
        if u > .99:
            x += torn
        y = .25 + .55 * max(0, v - .55) ** 1.5 * 2.2 + .3 * (u - .5) ** 2 - .35 * max(0, u - .8) * (1 - v)
        y += .06 * math.sin(7 * u + 5 * v)
        return Vector((x, y + side * .035, z))
    p_edge = [(p.rng.random() - .5) * .62 - .05 for _ in range(along + 1)]
    verts, g, w = [], [], []
    for side in (1, -1):
        for j in range(along + 1):
            for i in range(across + 1):
                q = sheet(i / across, j / along, side)
                verts.append(q)
                g.append((q.x, side * .1, q.z))
                w.append(1.0 if i == across else .55 if i == 0 or j in (0, along) else .08)
    n, size = across + 1, (across + 1) * (along + 1)
    faces = []
    for j in range(along):
        for i in range(across):
            a = j * n + i
            faces += [[a, a + 1, a + n + 1, a + n], [size + a, size + a + n, size + a + n + 1, size + a + 1]]
    rim = [i for i in range(n)] + [j * n + across for j in range(1, along + 1)] + [along * n + i for i in range(across - 1, -1, -1)] + [j * n for j in range(along - 1, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        faces.append([a, b, size + b, size + a])
    p.add(verts, faces, "iron", g, w)
    for k in range(6):  # rivets along the whole edge, one of them gone
        if k != 3:
            q = sheet(.07, .07 + k * .17, 1)
            p.revolve([(0, .05), (.045, .042), (.07, .0), (.07, -.02), (0, -.02)][::-1], "blade", 10, at=move(*q), wear=[.5] * 5)
    # the rib it was bolted to, snapped
    p.sweep([(-.3, .36, -1.75, .1, .09), (-.27, .38, -.9, .12, .1), (-.2, .42, .2, .12, .1), (-.1, .6, .95, .1, .09), (-.02, .74, 1.2, .05, .03)], "blade", 8, power=6, wear=[.9, .1, .1, .4, 1])
    p.sweep([(.35, .42, -1.1, .17, .17), (.35, .44, -.35, .17, .17)], "iron", 14, caps="blade", wear=[.5, .2])
    p.sweep([(.35, .44, -.35, .085, .085), (.37, .47, .35, .085, .085), (.42, .5, .55, .03, .02)], "brass", 10, wear=[.3, .3, 1])
    # the hose, pulled until it gave
    p.sweep([(.35, .46, -1.1, .075, .075), (.38, .6, -1.5, .075, .075), (.62, .5, -1.85, .075, .075), (.98, .17, -1.8, .075, .075), (1.3, .08, -1.45, .075, .075), (1.42, .08, -.95, .07, .07), (1.3, .08, -.5, .085, .06)], "coal", 10, caps="brass")
    return p


ATLASES = {
    "Tools": [axe, saw, hammer, lambda: spoonish("Ladle", "spoonwood", .4, -1.6, .23, 1.0, .062, 6, .85), lambda: spoonish("Spoon", "spoonwood", .16, -.62, .1, 1.35, .036, 2, 1.0),
              pestle, mortar, charcoal, bandage, bowl, pot, bottle],
    "Goods": [vegetables, berries, herbs, bucket, firewood, stick, log, planks, bunch],
    "Clues": [scrap],
}
