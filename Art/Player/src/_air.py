"""Shared by the player's jump, fall and landings: a few key poses, eased between, with the limbs solved on every frame.

A pose is a dict: hips (x, y, z degrees, height), chest and head (degrees), and per limb where it is:
feet (x, height of the sole, z, pitch, yaw) from the floor under a standing player, hands (x, y, z) from the chest.
"""
from mathutils import Vector

import animkit as ak
from _r15 import guard, plant, reach, rot

REST = { # the first frame of Player_Idle, near enough to blend into
    "hips": (-9, -8, 0, -0.36), "chest": (-15, 0, 0), "head": (19, 8, 0),
    "right_foot": (0.68, 0, 0.5, 0, -30), "left_foot": (-0.6, 0, -0.5, 0, 6),
    "right_hand": (0.88, -0.5, -0.74), "left_hand": (-0.78, -0.2, -0.98),
}


def mix(a, b, u, ease):
    u = {"in": u * u, "out": 1 - (1 - u) ** 2, "both": u * u * (3 - 2 * u)}[ease]
    return {k: tuple(x + (y - x) * u for x, y in zip(a[k], b[k])) for k in a}


def solve(s, floor_hand=0.0, elbow_out=1.3):
    x, y, z, height = s["hips"]
    pose = {"LowerTorso": (x, y, z, 0, height, 0), "UpperTorso": s["chest"], "Head": s["head"]}
    for side in ("Right", "Left"):
        fx, lift, fz, pitch, yaw = s[side.lower() + "_foot"]
        toe = rot(0, yaw, 0) @ Vector((0, 0, -0.5)) # a tilted foot stands on its front edge, in the same place
        tilted = pitch < 0
        plant(pose, side, x=fx + toe.x * tilted, z=fz + toe.z * tilted, yaw=yaw, pitch=pitch, lift=lift, anchor="toe" if tilted else "flat")
        sign = 1 if side == "Right" else -1
        guard(pose, side, s[side.lower() + "_hand"], (elbow_out * sign, -1, 0.7), hand=(10, 0, 6 * sign))
    if floor_hand > 0: # the right palm goes to the ground
        arm = {}
        arm.update(pose)
        reach(arm, "Right", (1.2, -2.62, -1.2), elbow=(1, 0.2, 0.6), hand=(55, 0, 0))
        for part in ("RightUpperArm", "RightLowerArm", "RightHand"):
            pose[part] = tuple(a + (b - a) * floor_hand for a, b in zip(pose[part], arm[part]))
    return pose


def clip(name, keys, loop=False, extra=None):
    """keys: (frame, changes to the pose before it, ease that leads there[, weight of the palm on the ground])"""
    full, last = [], REST
    for frame, change, ease, *palm in keys:
        last = {**last, **change}
        full.append((frame, last, ease, palm[0] if palm else 0.0))
    a = ak.Anim(name, rig="R15", length=full[-1][0], loop=loop, priority="Action" if "Land" in name else "Movement")
    for t in range(full[-1][0] + 1):
        i = max(n for n in range(len(full)) if full[n][0] <= t)
        if i == len(full) - 1:
            s, palm = full[i][1], full[i][3]
        else:
            (f0, s0, _, p0), (f1, s1, ease, p1) = full[i], full[i + 1]
            u = (t - f0) / (f1 - f0)
            s, palm = mix(s0, s1, u, ease), p0 + (p1 - p0) * u * u * (3 - 2 * u)
        if extra:
            s = extra(t, s)
        a.full(t, solve(s, palm), ease="linear")
    return a
