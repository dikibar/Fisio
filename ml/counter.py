"""Live rep counter: reads one gyroscope sample at a time. Run: python ml/counter.py

Turning about the main movement axis is summed into an angle. A rep is counted once the arm has
swung out and come most of the way back, so speed and pauses do not matter. Plain arithmetic only,
because the Watch app needs the same code in Swift.
"""
import itertools
import multiprocessing as mp
from statistics import median

import numpy as np
import pandas as pd
from sklearn.model_selection import GroupKFold

from data import EXERCISES, HZ, spar

MIN_SWING, SIZE, BACK, MEMORY = 0.2, 0.3, 0.5, 20.0      # rad, share of usual swing, share of return, seconds


class RepCounter:
    def __init__(self, min_swing=MIN_SWING, size=SIZE, back=BACK, memory=MEMORY):
        self.min_swing, self.size, self.back, self.memory = min_swing, size, back, memory
        self.count = 0
        self.angle = 0.0
        self.axis = (0.0, 0.0, 0.0)
        self.cov = [0.0] * 6                              # xx yy zz xy xz yz
        self.low = self.high = 0.0
        self.direction = 0                                # sign of the outward swing, 0 before the first one
        self.outward = False
        self.base = self.peak = 0.0
        self.swings = []

    def add(self, x, y, z, dt=1 / HZ):
        """One gyroscope sample in rad/s. Returns True when it completes a rep."""
        self._turn(x, y, z, dt)
        # Wait for 3 swings: one large movement while getting ready must not hide the smaller reps after it.
        needed = max(self.min_swing, self.size * median(self.swings)) if len(self.swings) >= 3 else self.min_swing
        if self.direction == 0:
            self.low, self.high = min(self.low, self.angle), max(self.high, self.angle)
            if self.angle - self.low > needed:
                self.direction, self.base = 1, self.low
            elif self.high - self.angle > needed:
                self.direction, self.base = -1, -self.high
            else:
                return False
            self.outward, self.peak = True, self.direction * self.angle
            return False
        u = self.direction * self.angle
        if not self.outward:
            self.base = min(self.base, u)
            if u - self.base > needed:
                self.outward, self.peak = True, u
            return False
        self.peak = max(self.peak, u)
        swing = self.peak - self.base
        if self.peak - u < self.back * swing:
            return False
        self.swings = (self.swings + [swing])[-5:]
        self.outward, self.base = False, u
        self.count += 1
        return True

    def _turn(self, x, y, z, dt):
        """Track the main axis (one power-iteration step per sample) and add the turn about it."""
        k = dt / self.memory
        c = self.cov = [a + k * (b - a) for a, b in zip(self.cov, (x * x, y * y, z * z, x * y, x * z, y * z))]
        a = self.axis if any(self.axis) else (x, y, z)
        b = (c[0] * a[0] + c[3] * a[1] + c[4] * a[2],
             c[3] * a[0] + c[1] * a[1] + c[5] * a[2],
             c[4] * a[0] + c[5] * a[1] + c[2] * a[2])
        n = (b[0] ** 2 + b[1] ** 2 + b[2] ** 2) ** 0.5
        if n > 1e-12:
            self.axis = (b[0] / n, b[1] / n, b[2] / n)
            self.angle += (x * self.axis[0] + y * self.axis[1] + z * self.axis[2]) * dt


V1 = ("forward_elevation", "external_rotation", "trapezius_row")


def with_setup(x):
    """The same set after 1 s of rest, a 2.5 rad arm movement out and back, and 1 s of rest."""
    t = np.arange(2 * HZ) / HZ
    move = np.zeros((4 * HZ, 6))
    move[HZ:3 * HZ, 3:] = (2.5 * np.pi / 2 * np.sin(np.pi * t))[:, None] * np.array([0.6, 0.8, 0.0])
    return np.concatenate([move, x])


def run(args):
    x, params = args
    c = RepCounter(*params)
    return [i for i, row in enumerate(x[:, 3:].tolist()) if c.add(*row)]


GRID = list(itertools.product((0.2, 0.35, 0.5), (0.3, 0.4, 0.5, 0.6), (0.5, 0.7), (5.0, 10.0, 20.0)))

if __name__ == "__main__":
    sets = [(p, EXERCISES[e], x) for p, e, _, x in spar()]
    person = np.array([s[0] for s in sets])
    with mp.Pool(6) as pool:
        err = np.array([len(h) for h in pool.imap(run, ((s[2], g) for g in GRID for s in sets), 64)])
    err = err.reshape(len(GRID), len(sets)) - 20

    def loss(e):                                          # most sets within 1 rep, then smallest mean error
        return (np.abs(e) > 1).mean(1) + np.abs(e).mean(1) / 100

    exercise = np.array([s[1] for s in sets])
    out, moved = np.zeros(len(sets), int), np.zeros(len(sets), int)
    for tr, te in GroupKFold(5).split(person, groups=person):
        assert not set(person[tr]) & set(person[te])
        best = loss(err[:, tr]).argmin()
        out[te] = err[best, te]
        moved[te] = [len(run((with_setup(sets[i][2]), GRID[best]))) - 20 for i in te]
        print("fold settings", GRID[best])
    print("settings from all people", GRID[loss(err).argmin()])
    r = pd.DataFrame(dict(person=person, exercise=exercise, err=out, moved=moved))
    r["ok"] = r.err.abs() <= 1
    for name, d in (("all 7 exercises", r), ("3 app exercises", r[r.exercise.isin(V1)])):
        print(f"unseen people, {name}: within 1 {d.ok.sum()}/{len(d)} = {d.ok.mean():.1%}, "
              f"within 2 {(d.err.abs() <= 2).mean():.0%}, mean error {d.err.abs().mean():.2f}")
        extra = d.moved - d.err                           # the setup movement itself may count once
        print(f"   after a setup movement: 0 or 1 extra in {extra.between(0, 1).mean():.0%}, lost more than 1 in {(extra < -1).sum()} sets")
    print(r.groupby("exercise").agg(within1=("ok", "mean"), bias=("err", "mean"), worst=("err", lambda v: v.iloc[v.abs().argmax()])).round(2))
    print("worst people", r.groupby("person").ok.mean().sort_values().head(4).round(2).to_dict())
