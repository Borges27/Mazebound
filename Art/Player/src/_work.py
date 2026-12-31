"""Shared by the work animations: loops played while a job is being done, with the tool in the hands.

Hands are placed in character space (studs from the HumanoidRootPart, floor at -3, forward is -z), because the work is in the
world, not on the body. "tool" is where the tool points (pitch up, yaw left, degrees): the fist turns so that a tool welded
along its own -z does. "left_on" puts the left hand on the same handle, that far along it from the right one.
"""
from mathutils import Matrix, Vector

import animkit as ak
from _air import REST
from _r15 import _JOINT, _pivot, angles_of, fk, plant, reach, rot

OUT = (0, -0.4, -0.65) # between where the poses put the hands and where the work is
STAND = {
    "hips": REST["hips"], "chest": REST["chest"], "head": REST["head"],
    "out": OUT,
    "right_foot": (0.72, 0, 0.55, 0, -28), "left_foot": (-0.62, 0, -0.5, 0, 6),
}
CHEST = -0.4 # as far forward as the chest goes
PALM = -_JOINT["RightHand"][2].to_translation() # wrist to the middle of the fist


def grip(pose, side, at, elbow, direction=None, palm=None):
    """The fist at `at`; `direction` is where a tool in it points, or `palm` where the fingers point when it is open."""
    at, wrist = Vector(at), Vector(at)
    for _ in range(4):
        reach(pose, side, wrist, elbow=elbow)
        lower = fk(pose)[f"{side}LowerArm"].to_3x3()
        along = palm and Vector(palm).normalized() or -(lower @ Vector((0, 1, 0)))
        if direction is not None:
            back = -direction
            up = -(along - back * along.dot(back)).normalized()
        else:
            up = -along
            back = lower @ Vector((0, 0, 1))
            back = (back - up * back.dot(up)).normalized()
        hand = Matrix((up.cross(back), up, back)).transposed()
        wrist = at - hand @ PALM
    pose[f"{side}Hand"] = angles_of(_pivot(fk(pose), f"{side}Hand").to_3x3().inverted() @ hand)


def solve(s):
    x, y, z, height = s["hips"]
    pose = {"LowerTorso": (x, y, z, 0, height, 0), "UpperTorso": s["chest"], "Head": s["head"]}
    # whoever bends forward sends the hips back, or falls over: the chest stays over the feet
    chest = fk(pose)["UpperTorso"].to_translation().z
    pose["LowerTorso"] = (x, y, z, 0, height, min(0.85, max(0, CHEST - chest)))
    for side in ("Right", "Left"):
        fx, lift, fz, pitch, yaw = s[side.lower() + "_foot"]
        toe = rot(0, yaw, 0) @ Vector((0, 0, -0.5))
        tilted = pitch < 0
        plant(pose, side, x=fx + toe.x * tilted, z=fz + toe.z * tilted, yaw=yaw, pitch=pitch, lift=lift, anchor="toe" if tilted else "flat")
    direction = None
    if "tool" in s:
        direction = rot(0, s["tool"][1], 0) @ rot(s["tool"][0], 0, 0) @ Vector((0, 0, -1))
    right = Vector(s["right_hand"]) + Vector(s["out"])
    grip(pose, "Right", right, s.get("right_elbow", (0.8, -1, 0.5)), direction, s.get("right_palm"))
    elbow = s.get("left_elbow", (-0.8, -1, 0.5))
    if "left_on" in s:
        grip(pose, "Left", right + direction * s["left_on"][0], elbow, direction)
    else:
        left = s.get("left_tool")
        left = left and rot(0, left[1], 0) @ rot(left[0], 0, 0) @ Vector((0, 0, -1))
        grip(pose, "Left", Vector(s["left_hand"]) + Vector(s["out"]), elbow, left, s.get("left_palm"))
    return pose


def ease(u, kind):
    return {"in": u * u, "out": 1 - (1 - u) ** 2, "both": u * u * (3 - 2 * u), "line": u, "hit": u ** 3}[kind]


def loop(name, base, keys, markers=(), extra=None):
    """keys: (frame, changes to the pose before it, ease that leads there); the last frame returns to the first pose."""
    full, last = [], {**STAND, **base}
    for frame, change, kind in keys:
        last = {**last, **change}
        full.append((frame, last, kind))
    length = full[-1][0]
    a = ak.Anim(name, rig="R15", length=length, loop=True, priority="Action")
    for t in range(length + 1):
        i = min(max(n for n in range(len(full)) if full[n][0] <= t), len(full) - 2)
        (f0, s0, _), (f1, s1, kind) = full[i], full[i + 1]
        u = ease((t - f0) / (f1 - f0), kind)
        s = {k: tuple(p + (q - p) * u for p, q in zip(s0[k], s1[k])) for k in s0}
        a.full(t, solve(extra(t / length, s) if extra else s), ease="linear")
    for frame, marker in markers:
        a.marker(frame, marker)
    return a
