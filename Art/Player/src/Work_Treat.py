"""Dressing a wound: the roll goes round from hand to hand, is pulled tight, and pressed flat."""
import math

from _work import loop

BASE = {"out": (0, -0.35, -0.4), "hips": (-10, -4, 0, -0.42), "chest": (-14, 0, 0), "head": (4, 2, 0), "right_hand": (0.5, 0.35, -1.55), "left_hand": (-0.45, 0.3, -1.5),
        "tool": (10, 70), "left_palm": (0.6, 0, -1), "left_elbow": (-1, -0.7, 0.3), "right_elbow": (1, -0.7, 0.3)}
WRAP = 0.66


def wrap(u, s):
    if u < WRAP:
        k = min(1, u / 0.08, (WRAP - u) / 0.08)
        a = u / WRAP * 2 * math.tau
        x, y = math.cos(a), math.sin(a)
        s["right_hand"] = (0.5 - 0.22 * k * (1 - x), 0.35 + 0.3 * k * y, -1.55 - 0.12 * k * (1 - x))
        s["left_hand"] = (-0.45 + 0.2 * k * (1 - x), 0.3 - 0.24 * k * y, -1.5 - 0.12 * k * (1 - x))
        s["chest"] = (-14 - 2 * k * y, 5 * k * y, 2 * k * x)
        s["head"] = (4, 2 - 6 * k * y, 0)
    else:
        v = (u - WRAP) / (1 - WRAP)
        pull = math.sin(min(1, v / 0.55) * math.pi) ** 1.4
        press = math.sin(max(0, (v - 0.5) / 0.5) * math.pi)
        s["right_hand"] = (0.5 + 0.34 * pull - 0.24 * press, 0.35 + 0.16 * pull, -1.55 + 0.32 * pull - 0.14 * press)
        s["left_hand"] = (-0.45 - 0.05 * pull + 0.1 * press, 0.3, -1.5 - 0.14 * press)
        s["chest"] = (-14 + 5 * pull - 3 * press, -9 * pull, 0)
        s["head"] = (4 - 2 * pull, 2 + 6 * pull, 0)
    return s


def build():
    n = 120
    return loop("Work_Treat", BASE, [(0, {}, "line"), (n, {}, "line")], [(4, "Wrap"), (44, "Wrap"), (86, "Tight")], wrap)
