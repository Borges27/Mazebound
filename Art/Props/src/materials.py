"""Procedural materials, drawn in each piece's own coordinates (attribute G). Each gives colour, roughness, metal and relief."""
import bpy


def rgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[x / 12.92 if x < .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)


class M:
    def __init__(self, name):
        self.mat = bpy.data.materials.new(name)
        self.mat.use_nodes = True
        self.t = self.mat.node_tree
        self.t.nodes.clear()
        self.G = self.attr("G", "Vector")
        self.W = self.attr("W", "Fac")

    def n(self, kind, inputs=None, out=0, **props):
        node = self.t.nodes.new("ShaderNode" + kind)
        for k, v in props.items():
            setattr(node, k, v)
        for k, v in (inputs or {}).items():
            if isinstance(v, bpy.types.NodeSocket):
                self.t.links.new(v, node.inputs[k])
            else:
                node.inputs[k].default_value = v
        return node.outputs[out]

    def attr(self, name, out):
        return self.n("Attribute", out=out, attribute_name=name)

    def math(self, op, a, b=0.0, c=0.0):
        return self.n("Math", {0: a, 1: b, 2: c}, operation=op)

    def noise(self, scale=(1, 1, 1), detail=4, rough=.55, distort=0.0):
        v = self.n("VectorMath", {0: self.G, 1: scale}, operation="MULTIPLY")
        return self.n("TexNoise", {"Vector": v, "Scale": 1.0, "Detail": detail, "Roughness": rough, "Distortion": distort})

    def ramp(self, fac, stops):
        node = self.t.nodes.new("ShaderNodeValToRGB")
        self.t.links.new(fac, node.inputs[0])
        e = node.color_ramp.elements
        while len(e) < len(stops):
            e.new(.5)
        for el, (p, c) in zip(e, stops):
            el.position, el.color = p, rgb(c) if isinstance(c, str) else (c, c, c, 1)
        return node.outputs[0]

    def mix(self, f, a, b, mode="MIX"):
        node = self.t.nodes.new("ShaderNodeMix")
        node.data_type, node.blend_type = "RGBA", mode
        for i, v in ((0, f), (6, a), (7, b)):
            if isinstance(v, bpy.types.NodeSocket):
                self.t.links.new(v, node.inputs[i])
            else:
                node.inputs[i].default_value = rgb(v) if isinstance(v, str) else (v if i else v)
        return node.outputs[2]

    def edge(self, radius=.03):
        """1 on the edges that rub against things, 0 on the flats, broken up by noise."""
        b = self.n("Bevel", {"Radius": radius}, samples=8)
        geo = self.t.nodes.new("ShaderNodeNewGeometry").outputs["Normal"]
        d = self.n("VectorMath", {0: b, 1: geo}, out="Value", operation="DOT_PRODUCT")
        e = self.math("SUBTRACT", 1, d)
        e = self.math("MULTIPLY", e, 9)
        return self.math("MULTIPLY", e, self.ramp(self.noise((9, 9, 9), 3), [(.35, .25), (.6, 1.0)]), 0)

    def done(self, color, rough, metal=0.0, height=None, strength=.5, distance=.03, soft=.02):
        base = self.n("Bevel", {"Radius": soft}, samples=8) if soft else None
        normal = base
        if height is not None:
            inp = {"Height": height, "Strength": strength, "Distance": distance}
            if base:
                inp["Normal"] = base
            normal = self.n("Bump", inp)
        shader = self.t.nodes.new("ShaderNodeBsdfPrincipled")
        for k, v in (("Base Color", color), ("Roughness", rough), ("Metallic", metal), ("Normal", normal)):
            if isinstance(v, bpy.types.NodeSocket):
                self.t.links.new(v, shader.inputs[k])
            elif v is not None:
                shader.inputs[k].default_value = v
        out = self.t.nodes.new("ShaderNodeOutputMaterial")
        self.t.links.new(shader.outputs[0], out.inputs[0])
        self.shader, self.out, self.parts = shader, out, {"color": color, "rough": rough, "metal": metal}
        return self

    def emit(self, what):
        """Shows one of the parts as plain light, to be baked; None puts the material back."""
        if what is None:
            self.t.links.new(self.shader.outputs[0], self.out.inputs[0])
            return
        e = self.t.nodes.new("ShaderNodeEmission")
        v = self.parts[what]
        if isinstance(v, bpy.types.NodeSocket):
            self.t.links.new(v, e.inputs[0])
        else:
            e.inputs[0].default_value = (v, v, v, 1)
        self.t.links.new(e.outputs[0], self.out.inputs[0])


def wood(name, dark, mid, light, rough=.62, grain=(26, 26, 1.3), grime=None, worn="d0ac7c", strength=.35):
    m = M(name)
    fibre = m.noise(grain, 6, .62, .4)
    col = m.ramp(fibre, [(.28, dark), (.5, mid), (.72, light)])
    blotch = m.noise((3, 3, .8), 3)
    col = m.mix(m.ramp(blotch, [(.35, .55), (.65, 0.0)]), col, dark)
    if grime:
        col = m.mix(m.ramp(m.noise((5, 5, 2.4), 4), [(.42, 0.0), (.66, .7)]), col, grime)
    e = m.math("MINIMUM", m.math("ADD", m.math("MULTIPLY", m.edge(.035), .8), m.math("MULTIPLY", m.W, .7)), .8)
    col = m.mix(e, col, worn)
    return m.done(col, m.ramp(fibre, [(.3, rough + .12), (.7, rough - .06)]), 0.0, fibre, strength, .02)


def metal(name, dark, mid, bright, rust=None, rough=(.62, .3), hammered=.35, dents=6):
    m = M(name)
    skin = m.noise((7, 7, 7), 6, .6)
    col = m.ramp(skin, [(.3, dark), (.7, mid)])
    if rust:
        col = m.mix(m.ramp(m.noise((4, 4, 4), 7, .68), [(.56, 0.0), (.68, .75)]), col, rust)
    scratch = m.noise((60, 4, 60), 3)
    shine = m.math("MINIMUM", m.math("ADD", m.math("MULTIPLY", m.edge(.03), .75), m.math("MULTIPLY", m.W, m.ramp(scratch, [(.3, .7), (.6, 1.0)]))), 1.0)
    col = m.mix(shine, col, bright)
    v = m.n("VectorMath", {0: m.G, 1: (dents, dents, dents)}, operation="MULTIPLY")
    dent = m.n("TexVoronoi", {"Vector": v, "Scale": 1.0}, feature="SMOOTH_F1")
    r = m.mix(shine, m.ramp(skin, [(.3, rough[0] + .1), (.7, rough[0] - .06)]), (rough[1],) * 3 + (1,))
    me = m.mix(shine, m.ramp(skin, [(.3, .7), (.7, .85)]), (1, 1, 1, 1))
    return m.done(col, r, me, m.math("ADD", dent, m.math("MULTIPLY", skin, .4)), hammered, .04)


def plain(name, stops, scale, rough, strength=.4, detail=5, distort=0.0, soft=.02, spots=None, dist=.03, metal=0.0):
    m = M(name)
    n = m.noise(scale, detail, .6, distort)
    col = m.ramp(n, stops)
    if spots:
        s = m.noise(spots[1], 3)
        col = m.mix(m.ramp(s, [(spots[2], 0.0), (spots[2] + .08, spots[3])]), col, spots[0])
    return m.done(col, rough, metal, n, strength, dist, soft)


def rings(name, dark, light, dense=17, rough=.8):
    """Sawn end of a trunk: rings, a few cracks from the middle."""
    m = M(name)
    x = m.n("SeparateXYZ", {0: m.G})
    sep = x.node
    d = m.math("SQRT", m.math("ADD", m.math("POWER", sep.outputs[0], 2.0), m.math("POWER", sep.outputs[1], 2.0)))
    d = m.math("ADD", d, m.math("MULTIPLY", m.noise((4, 4, 1), 2), .16))
    ring = m.math("MULTIPLY_ADD", m.math("SINE", m.math("MULTIPLY", d, dense * 6.283)), .5, .5)
    col = m.mix(ring, dark, light)
    angle = m.math("ARCTAN2", sep.outputs[0], sep.outputs[1])
    crack = m.math("ADD", angle, m.math("MULTIPLY", m.noise((9, 9, 1), 3), 1.1))
    crack = m.math("GREATER_THAN", m.math("COSINE", m.math("MULTIPLY", crack, 5.0)), .985)
    col = m.mix(m.math("MULTIPLY", crack, .75), col, "2c1f15")
    col = m.mix(m.ramp(m.noise((5, 5, 1), 4), [(.4, 0.0), (.75, .5)]), col, "6b5136")
    return m.done(col, rough, 0.0, m.math("SUBTRACT", m.math("MULTIPLY", ring, .3), crack), .4, .02)


def weave():
    """Willow rods going in front of and behind the stakes, row by row."""
    m = M("wicker")
    sep = m.n("SeparateXYZ", {0: m.attr("G", "Vector")}).node
    # the piece's offset is along z, here the height: too large to matter only for the phase of the rows
    turns = m.math("MULTIPLY", m.math("ARCTAN2", sep.outputs[0], sep.outputs[1]), 26 / 6.28319)
    row = m.math("MULTIPLY", sep.outputs[2], 11.0)
    row = m.math("ADD", row, m.math("MULTIPLY", m.noise((3, 3, 0), 2), .5))
    n = m.math("FLOOR", row)
    across = m.math("SINE", m.math("MULTIPLY", m.math("FRACT", row), 3.14159))
    over = m.math("SINE", m.math("MULTIPLY", m.math("ADD", turns, n), 3.14159))
    rod = m.math("MULTIPLY", m.math("POWER", across, .5), m.math("MULTIPLY_ADD", over, .3, .7))
    tone = m.n("TexWhiteNoise", {"W": n}, noise_dimensions="1D")
    col = m.mix(tone, "8a6236", "b58a55")
    col = m.mix(m.ramp(m.noise((14, 14, 20), 4), [(.35, .5), (.6, 0.0)]), col, "5a3d22")
    col = m.mix(m.ramp(rod, [(.15, 1.0), (.55, 0.0)]), col, "22160c")
    return m.done(col, .72, 0.0, rod, 1.0, .06, 0)


def staves():
    m = M("staves")
    sep = m.n("SeparateXYZ", {0: m.G}).node
    turns = m.math("MULTIPLY", m.math("ARCTAN2", sep.outputs[0], sep.outputs[1]), 15 / 6.28319)
    gap = m.math("ABSOLUTE", m.math("SUBTRACT", m.math("FRACT", turns), .5))
    tone = m.n("TexWhiteNoise", {"W": m.math("FLOOR", turns)}, noise_dimensions="1D")
    fibre = m.noise((22, 22, 1.4), 6, .62, .3)
    col = m.ramp(fibre, [(.28, "4d3826"), (.52, "7b5c3e"), (.74, "9a7a55")])
    col = m.mix(m.math("MULTIPLY", tone, .45), col, "4a3727")
    seam = m.ramp(gap, [(.44, 0.0), (.49, 1.0)])
    col = m.mix(seam, col, "17100a")
    col = m.mix(m.math("MULTIPLY", m.W, .6), col, "b8976c")
    return m.done(col, .7, 0.0, m.math("SUBTRACT", m.math("MULTIPLY", fibre, .3), seam), .6, .03)


def roll():
    """The end of a rolled bandage."""
    m = M("roll")
    sep = m.n("SeparateXYZ", {0: m.G}).node
    d = m.math("SQRT", m.math("ADD", m.math("POWER", sep.outputs[0], 2.0), m.math("POWER", sep.outputs[1], 2.0)))
    turn = m.math("DIVIDE", m.math("ARCTAN2", sep.outputs[0], sep.outputs[1]), 6.28319)
    s = m.math("MULTIPLY_ADD", m.math("SINE", m.math("MULTIPLY", m.math("ADD", m.math("MULTIPLY", d, 27.0), turn), 6.28319)), .5, .5)
    return m.done(m.mix(s, "7d705a", "cfc3a6"), .92, 0.0, s, .8, .02)


def cloth():
    m = M("cloth")
    sep = m.n("SeparateXYZ", {0: m.G}).node
    threads = m.math("MULTIPLY", m.math("SINE", m.math("MULTIPLY", sep.outputs[2], 170.0)), m.math("SINE", m.math("MULTIPLY", sep.outputs[0], 170.0)))
    n = m.noise((5, 5, 5), 5)
    col = m.ramp(n, [(.3, "a8997b"), (.5, "cbbfa3"), (.7, "d9cfb6")])
    return m.done(col, .92, 0.0, threads, .25, .01)


def everything():
    made = [
        wood("haft", "6d4726", "99693b", "b98a55", .55, grime="3f2b1a"),
        wood("handle", "4a2a17", "6f4224", "8d5a33", .48, (3, 26, 5), "2e1b10", "b07c4a"),
        wood("spoonwood", "74502f", "a2764a", "bd935f", .6, grime="4a301c"),
        wood("bowlwood", "5c3c22", "845a34", "a37548", .55, (12, 12, 12), "38241a"),
        wood("board", "7d5f3f", "a98659", "c4a273", .78, (16, 16, .9), "6a5138", strength=.5),
        wood("split", "9a7244", "c49a63", "dcb981", .82, (20, 20, .8), worn="e0c28f", strength=.9),
        wood("willow", "6b4826", "966b3c", "b68b56", .66, (20, 20, 3)),
        rings("end", "9b7446", "cda671"),
        metal("iron", "33302d", "55514d", "c4c3be", "5a3520"),
        metal("cast", "1b1a1a", "302e2d", "6d6a66", "46301f", (.7, .42), .25, 9),
        metal("blade", "6a6763", "8d8a85", "d2d1cc", "6a4427", (.42, .24), .06),
        metal("brass", "6a4f24", "97742f", "d6b25c", None, (.45, .28), .1),
        plain("stone", [(.3, "67645d"), (.5, "87837a"), (.7, "a19d92")], (11, 11, 11), .82, .5, 8, spots=("4e4b46", (30, 30, 30), .6, .6)),
        plain("coal", [(.3, "0d0c0c"), (.6, "211f1f"), (.8, "3a3837")], (16, 16, 6), .7, .9, 6),
        plain("paste", [(.3, "2e3a1c"), (.5, "4c5c2b"), (.7, "6d7a3d")], (24, 24, 24), .8, .9),
        plain("stew", [(.3, "4f2711"), (.55, "7a4019"), (.75, "96571f")], (9, 9, 9), .28, .25, 4, 1.0),
        plain("glass", [(.3, "2a1b0c"), (.7, "46300f")], (3, 3, 3), .16, .05),
        plain("cork", [(.3, "7b5836"), (.6, "a87f52")], (22, 22, 22), .9, .6),
        plain("paper", [(.3, "a3916c"), (.6, "c9b88f")], (6, 6, 6), .9, .15, spots=("4a3a28", (90, 90, 26), .56, .85)),
        plain("twine", [(.3, "6a5435"), (.6, "a08457")], (40, 40, 40), .92, .8),
        plain("soil", [(.3, "20160e"), (.6, "38281a")], (14, 14, 14), .95, .9),
        plain("potato", [(.3, "8a683d"), (.55, "ab8652"), (.75, "bd9c67")], (6, 6, 6), .8, .3, 7, spots=("5a4025", (13, 13, 13), .62, .8)),
        plain("carrot", [(.3, "a84a12"), (.55, "cc6419"), (.75, "db7d2c")], (3, 3, 26), .62, .5, 4, spots=("5d3114", (4, 4, 40), .64, .7)),
        plain("cabbage", [(.3, "5f7a3a"), (.55, "8aa35a"), (.75, "b3c184")], (9, 2, 9), .6, .5),
        plain("berry", [(.3, "2a0a1c"), (.55, "4c1230"), (.75, "6b1f3a")], (5, 5, 5), .3, .1),
        plain("leaf", [(.3, "2f451d"), (.55, "4a6529"), (.78, "6d853f")], (3, 5, 3), .68, .4),
        plain("herbs", [(.35, "1c2a12"), (.55, "35491f"), (.7, "4d6630")], (15, 15, 15), .8, 1.0),
        plain("stem", [(.3, "4c5a2a"), (.7, "74793f")], (9, 9, 3), .75, .3),
        plain("water", [(.3, "27383a"), (.7, "3e5557")], (3, 3, 3), .06, .1),
        bark(), weave(), staves(), roll(), cloth(),
    ]
    return {m.mat.name: m for m in made}


def bark():
    m = M("bark")
    ridge = m.noise((9, 9, 1.5), 7, .6, .5)
    v = m.n("VectorMath", {0: m.G, 1: (7, 7, 1.7)}, operation="MULTIPLY")
    v = m.n("VectorMath", {0: v, 1: m.n("TexNoise", {"Vector": v, "Scale": 1.4, "Detail": 3.0}, out=1)}, operation="ADD")
    crack = m.n("TexVoronoi", {"Vector": v, "Scale": 1.0}, feature="DISTANCE_TO_EDGE")
    crack = m.ramp(crack, [(.0, 0.0), (.22, 1.0)])
    col = m.ramp(ridge, [(.3, "4a3a2b"), (.5, "6e5a45"), (.72, "8d7a63")])
    col = m.mix(m.ramp(crack, [(.0, .9), (.6, 0.0)]), col, "1f1610")
    col = m.mix(m.ramp(m.noise((2, 2, 2), 5), [(.6, 0.0), (.72, .5)]), col, "5f6a3d")  # a little moss
    return m.done(col, .92, 0.0, m.math("ADD", crack, m.math("MULTIPLY", ridge, .5)), 1.0, .05, .01)
