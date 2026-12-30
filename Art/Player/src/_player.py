"""Shared by the player's Walk and Run: one gait solver, so both keep the same length and the same foot at frame 0.
Roblox's Animate script blends them by speed (walk alone up to 6.4 studs/s, run alone from 12.8), and that only looks
right while the two cycles are in step.

Positions are studs in the character's space: x right, y up from the floor here, z back. Frames are 60 per second.
Frame 0 is the right heel landing; the left side does the same half a cycle later.
"""
import math

from mathutils import Vector

import animkit as ak
from _r15 import FLOOR, _two_bone, foot_offset, guard, joint_pos, orient

CYCLE = 40 # two steps
LENGTH = CYCLE * 6 # six strides, so the look around and the uneven steps do not repeat every second
STEP = CYCLE // 2
TAU = 2 * math.pi


def wave(t, peak, period=CYCLE):
    """1 at frame `peak`, -1 half a period later"""
    return math.cos(TAU * (t - peak) / period)


def smooth(u):
    u = max(0.0, min(1.0, u))
    return u * u * (3 - 2 * u)


def curve(keys, t):
    """eased values between keys (frame, value, ...); the last key repeats the first one, LENGTH or more later"""
    t %= keys[-1][0]
    for a, b in zip(keys, keys[1:]):
        if t <= b[0]:
            u = smooth((t - a[0]) / (b[0] - a[0]))
            return [x + (y - x) * u for x, y in zip(a[1:], b[1:])]


def stance(k, g):
    """ankle (z, y) and foot pitch k frames after the heel lands: heel, flat, then peeling off the toe.
    The point on the ground slides back at one speed, so the foot never skates."""
    z = g["land"] + g["speed"] / 60 * k
    if k <= g["flat"]:
        pitch, anchor, edge = g["strike"] * (1 - smooth(k / g["flat"])), "heel", 0.5
    elif k <= g["peel"]:
        pitch, anchor, edge = 0.0, "flat", 0.0
    else:
        u = (k - g["peel"]) / (g["off"] - g["peel"])
        pitch, anchor, edge = -g["push"] * u ** 1.7, "toe", -0.5
    o = foot_offset(pitch, 0, anchor)
    return z + edge + o.z, o.y, pitch


def ankle(k, g):
    """the same for any frame of the cycle: after toe-off the foot flies through the points of g["swing"]"""
    k %= CYCLE
    if k <= g["off"]:
        return stance(k, g)
    end = [CYCLE + 0.0, *stance(0, g)]
    pts = [[g["off"], *stance(g["off"], g)], *[list(p) for p in g["swing"]], end]
    first = [a - b for a, b in zip(pts[0][1:], stance(g["off"] - 0.5, g))]
    last = [a - b for a, b in zip(stance(0.5, g), end[1:])]
    slope = [[2 * v for v in first]]
    for i in range(1, len(pts) - 1):
        slope.append([(b - a) / (pts[i + 1][0] - pts[i - 1][0]) for a, b in zip(pts[i - 1][1:], pts[i + 1][1:])])
    slope.append([2 * v for v in last])
    slope[0][2] *= 0.3 # the heel stops peeling as soon as the toe is free
    i = max(n for n in range(len(pts) - 1) if pts[n][0] <= k)
    a, b = pts[i], pts[i + 1]
    h = b[0] - a[0]
    u = (k - a[0]) / h
    h0, h1, h2, h3 = 2 * u ** 3 - 3 * u ** 2 + 1, u ** 3 - 2 * u ** 2 + u, -2 * u ** 3 + 3 * u ** 2, u ** 3 - u ** 2
    return tuple(h0 * a[j + 1] + h1 * h * slope[i][j] + h2 * b[j + 1] + h3 * h * slope[i + 1][j] for j in range(3))


def body(t, g):
    """hips, chest and head. The hips turn with the leg that goes forward, the chest against them; the head stays level
    and watches the sides, with the chest following it a little later"""
    watch, _ = curve(g["watch"], t)
    follow, tired = curve(g["watch"], t - 8)
    turn, roll = g["hip_turn"] * wave(t, 38), g["hip_roll"] * wave(t, 6)
    drop = -g["drop"] - 0.02 * tired + g["bob"] * wave(t, g["high"], STEP)
    nod = g["nod"] * wave(t, g["high"] + 2, STEP)
    chest_turn = -(1 + g["chest_turn"]) * g["hip_turn"] * wave(t, 39)
    return {
        "LowerTorso": (-g["lean_hips"], turn, roll, g["sway"] * wave(t, 8), drop, 0),
        "UpperTorso": (-g["lean_chest"] - 3 * tired + nod, chest_turn + 0.25 * follow, -0.9 * roll),
        "Head": (g["look"] + 3 * tired - 0.7 * nod, g["chest_turn"] * g["hip_turn"] * wave(t, 40) + 0.75 * watch, -0.2 * roll),
    }


def leg(pose, side, t, g):
    s, k = (1, t) if side == "Right" else (-1, t + STEP)
    z, y, pitch = ankle(k, g)
    target = Vector((g["track"] * s, FLOOR + y, z))
    _two_bone(pose, f"{side}UpperLeg", f"{side}LowerLeg", f"{side}Foot", target, (0.12 * s, 0, -1), -1, min_bend=3.0)
    orient(pose, f"{side}Foot", pitch, -4 * s)
    miss = (joint_pos(pose, f"{side}Foot") - target).length
    if miss > 0.02:
        print(f"SHORT LEG {side} frame {t}: {miss:.2f} studs away")


def arm(pose, side, t, g):
    """swings against the leg of its side, from the shoulder; the elbow opens behind and closes in front"""
    s = 1 if side == "Right" else -1
    t = t if side == "Right" else t + STEP
    size = 1.0 if side == "Right" else 0.92 # nobody swings both arms the same
    mean, swing = g["arm"]
    fore = wave(t, STEP + 2)
    lean = g["lean_hips"] + g["lean_chest"]
    pose[f"{side}UpperArm"] = (mean + swing * size * fore + lean, (g["cross"] * (fore + 1) / 2) * s, g["arm_out"] * s)
    late = wave(t, STEP + 4)
    pose[f"{side}LowerArm"] = (g["elbow"][0] + g["elbow"][1] * late, 0, 0)
    pose[f"{side}Hand"] = (-6 + 7 * wave(t, STEP + 8), 0, 3 * s)


def ready_arm(pose, side, t, g):
    """hands up in front of the belly, ready to push something away; they ride the steps instead of swinging"""
    s = 1 if side == "Right" else -1
    fore = wave(t if side == "Right" else t + STEP, STEP + 3)
    x, y, z = g["hands"][side]
    bounce = 0.05 * wave(t, g["high"] + 5, STEP)
    guard(pose, side, (x * s, y + bounce + 0.08 * fore, z - g["reach"] * fore), (0.75 * s, -1, 0.7), hand=(12, 0, 6 * s))


def gait(name, g):
    a = ak.Anim(name, rig="R15", length=LENGTH, loop=True, priority="Movement")
    for t in range(LENGTH):
        pose = body(t, g)
        for side in ("Right", "Left"):
            leg(pose, side, t, g)
            (ready_arm if "hands" in g else arm)(pose, side, t, g)
        a.full(t, pose, ease="linear")
    return a
