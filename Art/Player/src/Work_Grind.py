"""Grinding herbs in a mortar: three turns leaning on the pestle, then two knocks to loosen what stuck."""
import math

from _work import loop

BASE = {"out": (0, 0, -0.55), "hips": (-14, -8, 0, -0.38), "chest": (-18, -2, 0), "head": (18, 6, 0), "right_hand": (0.16, 0.5, -1.35), "tool": (-84, 0),
        "left_hand": (-0.38, 0.02, -1.42), "left_tool": (0, -20), "left_elbow": (-1, -0.3, 0.4), "right_elbow": (1, -0.4, 0.4)}
GRIND = 0.68 # of the loop


def grind(u, s):
    if u < GRIND:
        k = min(1, u / 0.06, (GRIND - u) / 0.06)
        a = u / GRIND * 3 * math.tau
        s["right_hand"] = (0.16 + 0.13 * k * math.cos(a), 0.5 - 0.06 * k, -1.35 + 0.13 * k * math.sin(a))
        s["tool"] = (-84 - 10 * k * math.sin(a), 0)
        s["chest"] = (-18 - 4 * k + 1.5 * k * math.sin(a), -2 - 3 * k * math.cos(a), 0)
    else:
        v = (u - GRIND) / (1 - GRIND) * 2 % 1
        up = math.sin(min(1, v / 0.62) * math.pi / 2) if v < 0.62 else 1 - ((v - 0.62) / 0.24) ** 3 if v < 0.86 else 0
        s["right_hand"] = (0.16, 0.5 + 0.34 * up, -1.35)
        s["chest"] = (-18 + 4 * up, -2 - 3 * up, 0)
        s["head"] = (18 - 3 * up, 6, 0)
    return s


def build():
    n = 132
    knocks = [round(n * (GRIND + (1 - GRIND) * (k + 0.86) / 2)) for k in (0, 1)]
    return loop("Work_Grind", BASE, [(0, {}, "line"), (n, {}, "line")],
                [(3, "Grind"), (33, "Grind"), (63, "Grind"), *((k, "Knock") for k in knocks)], grind)
