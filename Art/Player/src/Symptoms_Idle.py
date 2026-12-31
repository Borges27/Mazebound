"""Second stage, standing: swaying on the feet, then a fit of three coughs."""
from _infected_idle import idle

G = {
    "length": 480, "breath": 80, "lean_hips": 9, "lean_chest": 17, "look": 14, "heave": 3.6, "drop": 0.34,
    "sway": 0.2, "reel": 6, "shake": 4, "brace": False,
    # frame, head turn, how much the legs give, cough
    "events": [(0, 0, 0, 0), (70, 16, 0, 0), (150, -14, 0.1, 0), (206, -4, 0.1, -0.3), (214, 0, 0.2, 1), (228, 0, 0.2, 0.1),
               (235, 2, 0.3, 1.2), (250, 2, 0.3, 0.2), (257, 4, 0.4, 0.9), (290, 4, 0.2, 0), (360, -10, 0, 0), (480, 0, 0, 0)],
}


def build():
    return idle("Symptoms_Idle", G)
