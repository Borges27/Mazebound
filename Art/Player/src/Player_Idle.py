"""The player standing where a Griever could come from any side: low, one foot back, hands ready, out of breath,
and the head going to every noise. 10 s, feet planted."""
import math

import animkit as ak
from _player import curve
from _r15 import guard, plant

LENGTH, BREATH, STEP = 600, 100, 4
TAU = 2 * math.pi
# frame, head turn, head up, alarm (0 to 1: the body sinks and the hands come up). Heads turn fast and then hold.
WATCH = [
    (0, 0, 0, 0), (56, -4, 0, 0), (82, 38, 1, 0.1), (164, 34, -2, 0.1), (190, 6, -5, 0),
    (262, 2, -6, 0), (276, -50, 5, 1), (356, -46, 4, 0.9), (392, -28, 0, 0.5),
    (440, 4, -3, 0.1), (520, 8, -6, 0), (600, 0, 0, 0),
]


def pose_at(t):
    breath = math.sin(TAU * t / BREATH)
    breath += 0.25 * math.sin(2 * TAU * t / BREATH) # in fast, out slowly
    late = math.sin(TAU * (t - 10) / BREATH)
    weight = math.tanh(1.6 * math.sin(TAU * (t - 30) / (LENGTH / 2)))
    turn, up, alarm = curve(WATCH, t)
    follow, _, late_alarm = curve(WATCH, t - 9) # the chest and hands go after the eyes
    pose = {
        "LowerTorso": (-9, -8 + 0.12 * follow, 1.6 * weight, 0.11 * weight, -0.36 + 0.02 * breath - 0.1 * late_alarm, 0.04 * late_alarm),
        "UpperTorso": (-15 + 3.2 * breath - 3 * late_alarm, 0.3 * follow, -1.8 * weight),
        "Head": (19 - 2.2 * late + up + 2 * late_alarm, 8 + 0.58 * turn, 0.05 * turn - 0.3 * weight),
    }
    plant(pose, "Right", x=0.68, z=0.5, yaw=-30)
    plant(pose, "Left", x=-0.6, z=-0.5, yaw=6)
    lift = 0.05 * late
    guard(pose, "Right", (0.88, -0.5 + lift + 0.3 * late_alarm, -0.74 - 0.12 * late_alarm), (0.8, -1, 0.7), hand=(12, 0, 6))
    guard(pose, "Left", (-0.78, -0.2 + lift + 0.42 * late_alarm, -0.98 - 0.14 * late_alarm), (-0.8, -1, 0.6), hand=(14, 0, -6))
    return pose


def build():
    a = ak.Anim("Player_Idle", rig="R15", length=LENGTH, loop=True, priority="Idle")
    for t in range(0, LENGTH, STEP):
        a.full(t, pose_at(t), ease="linear")
    return a
