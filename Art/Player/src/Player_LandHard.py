"""Landing from high up: the legs give all the way and the right palm slaps the ground. The head hangs, shakes it off,
and the player pushes up, staggers and finds the balance again."""
from _air import REST, clip

KEYS = [
    (0, {"hips": (-10, -2, 0, -0.18), "chest": (-10, 0, 0), "head": (-4, 0, 0),
         "right_foot": (0.68, 0, 0.5, -18, -30), "left_foot": (-0.6, 0, -0.5, -10, 6),
         "right_hand": (2.0, 0.9, -0.4), "left_hand": (-1.95, 1.2, -0.35)}, "both"),
    (4, {"right_foot": (0.68, 0, 0.5, -4, -30), "left_foot": REST["left_foot"], "hips": (-26, -8, 0, -0.95)}, "both", 0.4),
    (9, {"hips": (-42, -16, 7, -1.5), "chest": (-44, -6, 5), "head": (44, 10, 0),
         "right_foot": (0.68, 0, 0.5, -34, -30), "right_hand": (1.45, -0.6, -0.95), "left_hand": (-1.85, 0.35, -0.2)}, "out", 1),
    (18, {"hips": (-39, -16, 6, -1.4), "chest": (-50, -6, 5), "head": (4, 4, 0), "left_hand": (-1.35, -0.6, -0.8)}, "both", 1),
    (30, {"hips": (-40, -16, 6, -1.44), "chest": (-46, -5, 4), "head": (2, -4, 0)}, "both", 1),
    (36, {"head": (10, 24, 6)}, "both", 1), # shakes it off
    (42, {"head": (14, -22, -6)}, "both", 1),
    (48, {"hips": (-37, -14, 4, -1.32), "chest": (-40, -4, 3), "head": (38, 12, 0)}, "both", 1),
    (66, {"hips": (-20, -6, -7, -0.6), "chest": (-26, 6, -8), "head": (26, 4, 6), "right_foot": REST["right_foot"],
          "right_hand": (1.5, -0.55, -0.55), "left_hand": (-1.35, -0.1, -0.75)}, "both", 0),
    (80, {"hips": (-6, -12, 4, -0.24), "chest": (-11, -3, 4), "head": (16, 12, -3),
          "right_hand": (1.2, -0.4, -0.75), "left_hand": (-1.05, -0.3, -0.95)}, "both"),
    (96, REST, "both"),
]


def build():
    return clip("Player_LandHard", KEYS)
