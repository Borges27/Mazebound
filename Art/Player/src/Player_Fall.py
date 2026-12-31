"""The player falling out of control: arms wheeling, legs pedalling for a ground that is not there yet, eyes on it."""
import math

from _air import clip

TAU, LENGTH = 2 * math.pi, 48
FALL = {
    "hips": (-14, 2, 0, 0), "chest": (-12, 0, 0), "head": (-10, 0, 0),
    "right_foot": (0.62, 0.62, -0.3, -14, -8), "left_foot": (-0.58, 0.62, -0.05, -20, 8),
    "right_hand": (2.15, 0.85, -0.25), "left_hand": (-2.05, 1.0, -0.3),
}


def flail(t, s):
    a = TAU * t / LENGTH
    move = {
        "hips": (5 * math.sin(2 * a), 7 * math.sin(a + 1), 6 * math.sin(a + 0.6), 0),
        "chest": (5 * math.sin(2 * a + 0.8), -10 * math.sin(a + 1.4), -8 * math.sin(a + 1.1)),
        "head": (3 * math.sin(2 * a), 5 * math.sin(a), 5 * math.sin(a)),
        # the legs pedal, half a turn apart
        "right_foot": (0, 0.4 * math.sin(a), 0.72 * math.cos(a), -16 * math.cos(a), 0),
        "left_foot": (0, -0.4 * math.sin(a), -0.72 * math.cos(a), 16 * math.cos(a), 0),
        # the arms go round, not quite together
        "right_hand": (-0.1 * math.cos(a), 0.62 * math.sin(a), 0.6 * math.cos(a)),
        "left_hand": (0.1 * math.cos(a + 2.4), 0.62 * math.sin(a + 2.4), 0.6 * math.cos(a + 2.4)),
    }
    return {k: tuple(x + y for x, y in zip(v, move[k])) for k, v in s.items()}


def build():
    return clip("Player_Fall", [(0, FALL, "both"), (LENGTH, {}, "both")], loop=True, extra=flail)
