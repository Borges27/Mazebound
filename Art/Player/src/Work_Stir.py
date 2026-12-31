"""Stirring a heavy pot: the whole arm goes round with the ladle and the body follows late."""
import math

from _work import loop

BASE = {"hips": (-14, -12, 0, -0.4), "chest": (-20, -4, 0), "head": (10, 12, 0), "right_hand": (0.35, 0.42, -1.5), "tool": (-74, 0),
        "left_hand": (-0.72, -0.72, -0.72), "left_palm": (0.3, -1, -0.35), "left_elbow": (-1, 0, 0.6), "right_elbow": (1, -0.7, 0.5)}


def stir(u, s):
    a, late = u * math.tau, u * math.tau - 0.7
    x, z = math.cos(a), math.sin(a)
    s["right_hand"] = (0.35 + 0.3 * x, 0.42 + 0.05 * math.sin(2 * a), -1.5 + 0.26 * z)
    s["tool"] = (-74 - 9 * z, 14 * x)
    s["chest"] = (-20 + 4 * math.sin(late), -4 - 7 * math.cos(late), 2.5 * math.cos(late))
    s["hips"] = (-14 + 1.5 * math.sin(late), -12 - 3 * math.cos(late), 0, -0.4 + 0.03 * math.sin(late))
    s["head"] = (10 - 2 * math.sin(late), 12 + 6 * math.cos(late), 0)
    return s


def build():
    return loop("Work_Stir", BASE, [(0, {}, "line"), (78, {}, "line")], [(4, "Stir"), (43, "Stir")], stir)
