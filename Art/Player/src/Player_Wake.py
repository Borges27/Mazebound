"""Coming to on the floor of the Box and getting up, in time with what the player sees (LOOKS in Client/Box.local.luau).

Out cold on the back; stirs; a hand against the lights; up on the elbows, sitting; over the left knee and the left hand; up.
Everything is placed in studs from the HumanoidRootPart, heights from the floor, so hands, knees and feet stay where they
touch it. Keys are in seconds of the ride, and the curves run smoothly through them.
"""
import math

import animkit as ak
import checks
from _air import REST
from _r15 import RIG, _two_bone, angles_of, fk, foot_offset, orient, reach, rot
from mathutils import Vector

LENGTH = 13.4
STEP = 2 # frames between keys
STANDING = 11.3 # from here on only the feet touch the floor
TAU = 2 * math.pi

# hips: pitch (90 = on the back), turn, tilt, x, height, z    chest, head: degrees on top of that
# *_ankle: x, height, z    *_foot: pitch, yaw    *_knee: where it points
# *_wrist: x, height, z    *_elbow: where it points    *_palm: 1 = flat on the floor
LIE = {
    "hips": (89, 0, 0, 0, 0.5, -0.45), "chest": (1, 0, 5), "head": (-19, 24, 4),
    "r_ankle": (1.05, 0.3, -1.5), "r_foot": (12, -48), "r_knee": (1, 0.55, -0.3),
    "l_ankle": (-0.72, 0.5, -2.05), "l_foot": (62, 26), "l_knee": (-0.5, 1, 0),
    "r_wrist": (2.15, 0.55, 1.75), "r_elbow": (0.6, 0, -1), "r_palm": (0.0,),
    "l_wrist": (-0.42, 1.55, 0.62), "l_elbow": (-1, 0.5, 0), "l_palm": (0.0,),
}
KEYS = [
    (0.0, {}),
    (2.1, {}),
    (2.6, {"head": (-17, 15, 3), "l_wrist": (-0.46, 1.62, 0.58)}), # stirs
    (3.1, {"head": (-18, 21, 4), "r_wrist": (2.1, 0.55, 1.55)}),
    (4.1, {"head": (-12, -4, 0), "chest": (1, 0, 1), "l_wrist": (-0.58, 1.52, 0.5)}), # the face turns up
    (4.9, {"head": (-13, -6, 0), "r_wrist": (1.5, 1.35, 1.35), "r_elbow": (1, -0.6, 0.2)}),
    (5.6, {"head": (-15, 6, 2), "r_wrist": (0.5, 2.15, 1.72), "r_elbow": (1, 0.1, -0.5), "r_ankle": (0.8, 0.3, -1.35), "r_knee": (0.5, 1, -0.2)}), # a hand against the lights
    (6.7, {"head": (-15, 2, 2), "r_wrist": (0.62, 2.1, 1.62)}),
    (7.4, {"head": (-16, -4, 0), "chest": (-4, 0, 0), "r_wrist": (1.6, 0.75, 0.75), "r_elbow": (0.7, -0.1, 1),
           "l_wrist": (-1.5, 0.7, 0.75), "l_elbow": (-0.7, -0.1, 1), "l_ankle": (-0.66, 0.34, -1.75), "l_foot": (20, 18)}),
    (8.2, {"hips": (74, 3, 2, 0, 0.56, -0.5), "chest": (-24, 3, 0), "head": (-22, -4, 0), # on the elbows
           "r_wrist": (1.6, 0.4, 0.5), "r_palm": (0.8,), "l_wrist": (-1.6, 0.4, 0.45), "l_palm": (0.8,),
           "l_ankle": (-0.62, 0.28, -1.62), "l_foot": (0, 14), "r_foot": (0, -18), "r_ankle": (0.72, 0.28, -1.42)}),
    (8.7, {"hips": (70, 2, 1, 0, 0.56, -0.5), "chest": (-26, 2, 0), "head": (-18, 6, 0)}), # gathers strength
    (9.5, {"hips": (24, 0, 0, 0, 0.52, -0.45), "chest": (-22, 0, 0), "head": (6, 0, 0), # sitting, hands behind
           "r_wrist": (1.6, 0.3, 0.55), "r_palm": (1,), "r_elbow": (0.7, 0.1, 1), "l_wrist": (-1.6, 0.3, 0.5), "l_palm": (1,), "l_elbow": (-0.7, 0.1, 1)}),
    (9.85, {"hips": (16, 8, 2, 0, 0.53, -0.45), "chest": (-26, 4, 0), "head": (8, -14, 0), "r_wrist": (1.55, 0.85, -0.45), "r_palm": (0.4,), "r_elbow": (1, -0.2, 0.6),
            "l_ankle": (-0.5, 0.35, -1.25), "l_foot": (-10, -10), "l_knee": (-1, 0.5, -0.5)}),
    (10.35, {"hips": (-26, 26, 12, -0.25, 1.15, -0.25), "chest": (-20, 6, 4), "head": (24, -24, -8), # over the left hand, the leg comes under
             "l_wrist": (-1.35, 0.3, -0.55), "l_elbow": (-1, 0.1, 0.5), "r_wrist": (1.0, 1.7, -1.35), "r_palm": (0,), "r_elbow": (1, -0.2, 0.3),
             "l_ankle": (-0.35, 0.42, 0.35), "l_foot": (-60, 8), "l_knee": (-0.5, -0.5, -1), "r_ankle": (0.72, 0.26, -1.15), "r_knee": (0.35, 0.2, -1)}),
    (10.75, {"hips": (-20, 10, 4, -0.1, 1.42, -0.2), "chest": (-24, 2, 2), "head": (26, -8, -2), # one knee down, a hand on the other
             "l_wrist": (-1.1, 0.62, -1.0), "l_palm": (0.5,), "r_wrist": (0.95, 1.66, -1.45), "l_ankle": (-0.5, 0.45, 0.72), "l_foot": (-70, 4), "l_knee": (-0.1, -0.4, -1)}),
    (11.3, {"hips": (-32, 0, 0, 0, 1.62, 0.05), "chest": (-26, -2, 0), "head": (30, 6, 0), # pushes off it
            "l_wrist": (-0.8, 1.45, -0.95), "l_palm": (0,), "l_elbow": (-1, -0.3, 0.6), "r_wrist": (1.05, 1.55, -1.25), "r_elbow": (1, 0, 0.6),
            "l_ankle": (-0.58, 0.5, 0.45), "l_foot": (-38, 6), "r_ankle": (0.7, 0.26, -0.75), "r_foot": (0, -20), "r_knee": (0.25, 0, -1)}),
    (11.9, {"hips": (-14, 5, -3, -0.08, 1.8, 0.12), "chest": (-16, 4, -3), "head": (14, 14, 2), # up, and not steady yet
            "l_wrist": (-1.35, 1.75, -0.5), "r_wrist": (1.45, 1.8, -0.45), "r_elbow": (0.7, -0.4, 1), "l_elbow": (-0.7, -0.4, 1),
            "l_ankle": (-0.66, 0.36, -0.1), "l_foot": (-8, 8), "l_knee": (-0.2, 0, -1)}),
    (12.4, {"hips": (-6, -6, 2, 0.08, 1.74, 0.06), "chest": (-16, -2, 2), "head": (14, -10, -1),
            "l_ankle": (-0.6, 0.26, -0.5), "l_foot": (0, 6), "r_ankle": (0.7, 0.3, -0.2), "r_foot": (-6, -26)}),
]
LAST = { # the first frame of Player_Idle
    "hips": (*REST["hips"][:3], 0, 2 + REST["hips"][3], 0), "chest": REST["chest"], "head": REST["head"],
    "r_ankle": (REST["right_foot"][0], 0.26, REST["right_foot"][2]), "r_foot": (0, REST["right_foot"][4]), "r_knee": (0.35, 0, -1),
    "l_ankle": (REST["left_foot"][0], 0.26, REST["left_foot"][2]), "l_foot": (0, REST["left_foot"][4]), "l_knee": (-0.2, 0, -1),
}


def curve(keys):
    """Through every key without overshooting it (monotone cubic), one curve per number."""
    times, n = [k[0] for k in keys], len(keys)
    h = [times[i + 1] - times[i] for i in range(n - 1)]

    def channel(v):
        d = [(v[i + 1] - v[i]) / h[i] for i in range(n - 1)]
        m = [0.0] * n
        for i in range(1, n - 1):
            if d[i - 1] * d[i] > 0:
                a, b = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
                m[i] = (a + b) / (a / d[i - 1] + b / d[i])
        return v, m
    chans = {k: [channel([key[1][k][j] for key in keys]) for j in range(len(keys[0][1][k]))] for k in keys[0][1]}

    def at(name, t):
        t = min(max(t, times[0]), times[-1])
        i = min(max(j for j in range(n) if times[j] <= t), n - 2)
        u = (t - times[i]) / h[i]
        out = []
        for v, m in chans[name]:
            out.append((2 * u ** 3 - 3 * u ** 2 + 1) * v[i] + (u ** 3 - 2 * u ** 2 + u) * h[i] * m[i]
                       + (-2 * u ** 3 + 3 * u ** 2) * v[i + 1] + (u ** 3 - u ** 2) * h[i] * m[i + 1])
        return tuple(out)
    return at


def last_hands():
    x, y, z, height = REST["hips"]
    pose = {"LowerTorso": (x, y, z, 0, height, 0), "UpperTorso": REST["chest"], "Head": REST["head"]}
    chest = fk(pose)["UpperTorso"]
    out = {}
    for side, s in (("Right", 1), ("Left", -1)):
        w = chest @ Vector(REST[side.lower() + "_hand"])
        out[side[0].lower() + "_wrist"] = (w.x, w.y + 3, w.z)
        out[side[0].lower() + "_elbow"] = tuple(chest.to_3x3() @ Vector((1.3 * s, -1, 0.7)))
        out[side[0].lower() + "_palm"] = (0.0,)
    return out


def limb(pose, at, t, side, arm, up):
    """One arm or leg. `up` (0 to 1) lifts it where its thickness would go into the floor."""
    k, s = side[0].lower(), 1 if side == "Right" else -1
    if arm:
        x, y, z = at(k + "_wrist", t)
        ex, ey, ez = at(k + "_elbow", t)
        reach(pose, side, (x, y - 3 + 0.5 * up, z), elbow=(ex, ey + 1.6 * up, ez))
        palm = at(k + "_palm", t)[0]
        flat = dict(pose)
        orient(flat, f"{side}Hand", 0, -20 * s)
        a, b = rot(10, 0, 6 * s).to_quaternion(), rot(*flat[f"{side}Hand"]).to_quaternion()
        pose[f"{side}Hand"] = angles_of(a.slerp(b, palm).to_matrix())
        return f"{side}UpperArm", f"{side}LowerArm"
    pitch, yaw = at(k + "_foot", t)
    x, y, z = at(k + "_ankle", t)
    kx, ky, kz = at(k + "_knee", t)
    low = foot_offset(pitch, yaw, "flat").y
    _two_bone(pose, f"{side}UpperLeg", f"{side}LowerLeg", f"{side}Foot", Vector((x, max(y, low) - 3 + 0.25 * up, z)), (kx, ky + 1.6 * up, kz), -1, min_bend=2)
    orient(pose, f"{side}Foot", pitch, yaw)
    return f"{side}UpperLeg", f"{side}LowerLeg"


def lowest(pose, parts):
    frames = fk(pose)
    return min(c.y for p in parts for c in checks._corners(frames[p], RIG["parts"][p])) + 3


LIMBS = [(side, arm) for side in ("Right", "Left") for arm in (True, False)]


def trunk(at, t):
    breath = math.sin(TAU * t / 3.1) * (1.2 if t < 7 else 2.2) * min(1, (LENGTH - t) / 1.5)
    hx, hy, hz, x, h, z = at("hips", t)
    cx, cy, cz = at("chest", t - 0.05)
    ax, ay, az = at("head", t - 0.09)
    return {"LowerTorso": (hx, hy, hz, x, h - 2, z), "UpperTorso": (cx + breath, cy, cz), "Head": (ax - 0.7 * breath, ay, az)}


def lifts(at, times):
    """How far each limb has to be lifted at each moment, smoothed so that it never twitches."""
    out = {}
    for side, arm in LIMBS:
        raw = []
        for t in times:
            pose = trunk(at, t)
            a, b = 0.0, 1.0
            if (arm or t < STANDING) and lowest(pose, limb(pose, at, t, side, arm, 0)) < -0.08:
                for _ in range(7):
                    m = (a + b) / 2
                    if lowest(pose, limb(pose, at, t, side, arm, m)) < -0.08:
                        a = m
                    else:
                        b = m
                raw.append(b)
            else:
                raw.append(0.0)
        wide = [max(raw[max(0, i - 4):i + 5]) for i in range(len(raw))]
        out[side, arm] = [sum(wide[max(0, i - 5):i + 6]) / len(wide[max(0, i - 5):i + 6]) for i in range(len(wide))]
    return out


def build():
    full, last = [], LIE
    for t, change in KEYS + [(LENGTH, {**LAST, **last_hands()})]:
        last = {**last, **change}
        full.append((t, last))
    at = curve(full)
    a = ak.Anim("Player_Wake", rig="R15", length=round(LENGTH * 60), loop=False, priority="Action2", slides=True)
    worst = {}
    frames = range(0, round(LENGTH * 60) + 1, STEP)
    up = lifts(at, [f / 60 for f in frames])
    for i, f in enumerate(frames):
        pose = trunk(at, f / 60)
        for side, arm in LIMBS:
            limb(pose, at, f / 60, side, arm, up[side, arm][i])
        a.full(f, pose, ease="linear")
        for part, frame in fk(pose).items():
            if part == "HumanoidRootPart":
                continue
            low = min(c.y for c in checks._corners(frame, RIG["parts"][part])) + 3
            second = int(f / 30) / 2
            if low < -0.12:
                worst[(second, part)] = min(worst.get((second, part), 0), low)
    for (second, part), low in sorted(worst.items()):
        print(f"  under the floor at {second:4.1f} s: {part} {low:.2f}")
    return a
