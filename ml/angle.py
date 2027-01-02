"""Where the arm is, in degrees, read from the wrist. Run: python ml/angle.py

  forward_elevation  the forearm against straight down, from gravity. Turning the wrist does not change it.
  trapezius_row      the same, below zero in front of the body and above zero behind it.
  external_rotation  the turn about the vertical since the start of this rep. Gravity cannot see it and a sum
                     drifts, so every rep starts again at zero. Where "straight ahead" is stays unknown.

Plain arithmetic only, because the Watch app needs the same code in Swift. No public recording has the real
angle next to it, so this is checked on made-up arms, and on people only for being plausible and steady.
"""
import math

import numpy as np

from counter import V1, RepCounter
from data import EXERCISES, HZ, spar

RISE = 5.0                                                # degrees up from the lowest point before a rep has a top
PULL = 0.5                                                # share per second by which gravity follows the accelerometer


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


class ArmAngle:
    """Give every sample to the counter first. `side` is the arm that wears the Watch: L or R."""

    def __init__(self, exercise, side):
        self.exercise, self.out = exercise, 1 if side == "L" else -1
        self.down = None                                  # gravity as the Watch feels it
        self.hand = 0                                     # the way to the hand along the Watch's x, which depends on the crown
        self.turned = self.start = self.now = 0.0
        self.low = self.peak = None                       # since the last counted rep
        self.peaks = []                                   # one for each counted rep

    def add(self, sample, counter, counted, dt=1 / HZ):
        a, w = sample[:3], sample[3:]
        if self.down is None:
            self.down, self.hand = tuple(a), 1 if a[0] >= 0 else -1      # the set starts with the arm down
        else:
            g, turn = self.down, cross(w, self.down)
            self.down = tuple(g[i] - turn[i] * dt + PULL * dt * (a[i] - g[i] + turn[i] * dt) for i in range(3))
        size = math.sqrt(dot(self.down, self.down)) or 1.0
        down = tuple(v / size for v in self.down)
        if self.exercise == "external_rotation":
            self.turned -= self.out * dot(w, down) * dt
            self.start = self.turned if counted else min(self.start, self.turned)
            # A rep is counted half way back; until then it is measured from its own start.
            self.now = math.degrees(self.turned - self.start)
        elif self.exercise == "trapezius_row":
            n = counter.axis if counter.direction else (0.0, 0.0, 1.0)      # before the first swing the axis is noise
            # The axis for moving back points out of the screen or along the strap, however the palm is held.
            if self.hand * n[1] + self.out * n[2] < 0:
                n = tuple(-v for v in n)
            self.now = math.degrees(math.atan2(-dot(n, cross((self.hand, 0, 0), down)), self.hand * (down[0] - n[0] * dot(n, down))))
        else:
            self.now = math.degrees(math.acos(max(-1.0, min(1.0, self.hand * down[0]))))
        # The way down from the rep before does not count. The counter's "outward" cannot tell: it may have begun the other way round.
        self.low = self.now if self.low is None else min(self.low, self.now)
        if self.now > self.low + RISE:
            self.peak = self.now if self.peak is None else max(self.peak, self.now)
        if counted:
            self.peaks.append(self.now if self.peak is None else self.peak)
            self.low = self.peak = None
        return self.now


def measure(x, exercise, side):
    """The angle at every sample, and the furthest of every rep."""
    counter, arm = RepCounter(), ArmAngle(exercise, side)
    now = [arm.add(row, counter, counter.add(*row[3:])) for row in np.asarray(x, float).tolist()]
    return np.array(now), np.array(arm.peaks)


if __name__ == "__main__":
    found = {e: [] for e in V1}
    for person, e, side, x in spar():
        if EXERCISES[e] in V1:
            found[EXERCISES[e]].append(measure(x, EXERCISES[e], side)[1])
    for e, sets in found.items():
        m, change = np.array([np.median(p) for p in sets]), np.array([np.abs(p[1:] - np.median(p)).mean() for p in sets])
        print(f"{e}: {len(sets)} sets, usual end {np.median(m):.0f} (from {m.min():.0f} to {m.max():.0f}), "
              f"a rep differs {np.median(change):.1f} from its set, at most {change.max():.1f}")
