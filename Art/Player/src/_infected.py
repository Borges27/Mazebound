"""Shared by the infected player's animations: a body that loses its balance and shivers.

Balance: people who cannot keep it take wide, uneven steps, and the trunk arrives late over the feet. So one slow lurch
drives everything: the feet land under it, the hips follow and the chest comes last.
Shivering: small and fast (6 to 9 a second), in bursts, stronger at the hands than at the trunk.
"""
import math

from mathutils import Vector

import animkit as ak
import _player as p
from _r15 import FLOOR, _two_bone, guard, joint_pos, orient

TAU = 2 * math.pi


def setup(cycle, strides):
    """this body steps at its own pace, so the solver of the healthy gait works at that cycle here"""
    p.CYCLE, p.STEP, p.LENGTH = cycle, cycle // 2, cycle * strides
    return p.LENGTH


def lurch(t, length):
    """-1 to 1, a slow drift to one side and back that never looks regular; loops with the clip"""
    u = TAU * t / length
    return 0.6 * math.sin(u) + 0.42 * math.sin(2 * u + 1.1) + 0.22 * math.sin(3 * u + 2.6)


def shiver(t, length, seed):
    """-1 to 1, fast, and it comes in bursts; loops with the clip"""
    seconds, u = length / 60, TAU * t / length
    burst = 0.45 + 0.3 * math.sin(2 * u + 0.4) + 0.25 * math.sin(3 * u + 2)
    fast, faster = round(6.3 * seconds), round(8.7 * seconds)
    return burst * (0.65 * math.sin(fast * u + 1.7 * seed) + 0.35 * math.sin(faster * u + 2.9 * seed))


def shake(pose, t, length, size):
    """adds the shivering to the trunk, the head and the arms; `size` is the swing of a hand in degrees"""
    parts = {"UpperTorso": 0.16, "Head": 0.3, "RightUpperArm": 0.35, "RightLowerArm": 0.6, "RightHand": 1,
             "LeftUpperArm": 0.18, "LeftLowerArm": 0.3, "LeftHand": 0.7}
    for i, (part, share) in enumerate(parts.items()):
        if part in pose:
            v = list(pose[part])
            v[0] += size * share * shiver(t, length, i)
            v[2] += 0.6 * size * share * shiver(t, length, i + 11)
            pose[part] = tuple(v)
    return pose


def hold_chest(pose, breath=0.0):
    """the left hand presses the ribs right under the wound, and leaves the wound in sight"""
    guard(pose, "Left", (-0.46, -0.26 + 0.03 * breath, -1.0 - 0.02 * breath), (-1, -0.5, -0.5), hand=(4, 0, 6))


def loose_arm(pose, t, g):
    """the right arm only hangs, and is thrown about by the steps and the lurch"""
    fore, late = p.wave(t, p.STEP + 5), p.wave(t, p.STEP + 10)
    side = lurch(t - 14, p.LENGTH)
    lean = g["lean_hips"] + g["lean_chest"]
    pose["RightUpperArm"] = (lean + g["arm"][0] + g["arm"][1] * fore, 0, 12 + 9 * side)
    pose["RightLowerArm"] = (g["elbow"][0] + g["elbow"][1] * late, 0, 0)
    pose["RightHand"] = (-8 + 8 * p.wave(t, p.STEP + 14), 0, 4)


def body(t, g):
    n = p.LENGTH
    near, far = lurch(t - 5, n), lurch(t - 16, n)
    watch, sink = p.curve(g["watch"], t)
    _, late = p.curve(g["watch"], t - 9)
    turn, roll = g["hip_turn"] * p.wave(t, p.CYCLE - 2), g["hip_roll"] * p.wave(t, 6)
    drop = -g["drop"] - g["sink"] * sink + g["bob"] * p.wave(t, g["high"], p.STEP)
    nod = g["nod"] * p.wave(t, g["high"] + 4, p.STEP)
    return {
        "LowerTorso": (-g["lean_hips"] - 4 * sink, turn - 5 * near, roll - 3 * near, g["lurch"] * near, drop, 0),
        "UpperTorso": (-g["lean_chest"] - 9 * late + nod, -1.6 * turn - 4 * far, -0.8 * roll - g["reel"] * far),
        "Head": (g["look"] + 5 * sink - 9 * late - 1.3 * nod, 0.6 * turn + watch, 0.8 * g["reel"] * lurch(t - 26, n)),
    }


def leg(pose, side, t, g):
    s, k = (1, t) if side == "Right" else (-1, t + p.STEP)
    own = {**g, **g.get(side, {})}
    n, phase = divmod(k, p.CYCLE)
    z, y, pitch = p.ankle(phase, own)

    def place(step): # where this step lands off the line: under the lurch, a little too far, and never the same length
        at = step * p.CYCLE - (0 if side == "Right" else p.STEP)
        return 1.15 * g["lurch"] * lurch(at + own["off"] / 2, p.LENGTH), g["uneven"] * math.sin(TAU * at / p.LENGTH * 3 + s)

    here, there = place(n), place(n + 1)
    u = p.smooth((phase - own["off"]) / (p.CYCLE - own["off"]))
    x, dz = (a + (b - a) * u for a, b in zip(here, there))
    target = Vector((g["track"] * s + x, FLOOR + y, z + dz))
    _two_bone(pose, f"{side}UpperLeg", f"{side}LowerLeg", f"{side}Foot", target, (0.2 * s, 0, -1), -1, min_bend=3.0)
    orient(pose, f"{side}Foot", pitch, -8 * s)
    miss = (joint_pos(pose, f"{side}Foot") - target).length
    if miss > 0.03:
        print(f"SHORT LEG {side} frame {t}: {miss:.2f} studs away")


def gait(name, g):
    n = setup(g["cycle"], g["strides"])
    a = ak.Anim(name, rig="R15", length=n, loop=True, priority="Action")
    for t in range(n):
        pose = body(t, g)
        for side in ("Right", "Left"):
            leg(pose, side, t, g)
        loose_arm(pose, t, g)
        hold_chest(pose)
        a.full(t, shake(pose, t, n, g["shake"]), ease="linear")
    return a
