"""Landing from a jump: the balls of the feet first, the knees fold in a tenth of a second, the arms crash down after,
and the body comes up a little too far before it settles."""
from _air import REST, clip

KEYS = [
    (0, {"hips": (-8, -2, 0, -0.14), "chest": (-8, 0, 0), "head": (-2, 0, 0),
         "right_foot": (0.68, 0, 0.5, -20, -30), "left_foot": (-0.6, 0, -0.5, -12, 6),
         "right_hand": (1.95, 0.9, -0.4), "left_hand": (-1.9, 1.1, -0.4)}, "both"),
    (3, {"right_foot": REST["right_foot"], "left_foot": REST["left_foot"], "hips": (-18, -4, 0, -0.66)}, "both"),
    (8, {"hips": (-32, -12, 4, -1.16), "chest": (-36, 4, -4), "head": (40, 6, 0),
         "right_hand": (1.6, -0.5, -0.35), "left_hand": (-1.55, -0.4, -0.6)}, "out"),
    (15, {"hips": (-30, -13, 3, -1.08), "chest": (-40, 4, -3), "head": (28, 6, 0),
          "right_hand": (1.3, -0.85, -0.7), "left_hand": (-1.15, -0.7, -0.95)}, "both"),
    (30, {"hips": (-3, -8, -1.5, -0.2), "chest": (-6, 0, 1.5), "head": (12, 8, 0),
          "right_hand": (1.05, -0.35, -0.8), "left_hand": (-0.95, -0.1, -1.0)}, "both"),
    (42, REST, "both"),
]


def build():
    return clip("Player_Land", KEYS)
