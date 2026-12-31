"""Last stage, standing: propped on a knee, and once in a while the legs give and catch again."""
from _infected_idle import idle

G = {
    "length": 480, "breath": 60, "lean_hips": 12, "lean_chest": 21, "look": 8, "heave": 5, "drop": 0.52,
    "sway": 0.22, "reel": 6, "shake": 8, "brace": True,
    "events": [(0, 0, 0, 0), (90, 6, 0, 0), (170, -4, 0.1, 0), (188, -6, 1, 0.5), (214, -8, 0.55, 0.1), (262, -6, 0.1, 0),
               (350, 8, 0, 0), (420, 4, 0.25, 0), (480, 0, 0, 0)],
}


def build():
    return idle("Critical_Idle", G)
