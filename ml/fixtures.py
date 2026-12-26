"""Made-up gyroscope signals with known answers, shared with the Swift tests. Run: python ml/fixtures.py

Writes ml/fixtures/reps.json: for each case the samples (rad/s, 50 Hz) and the 0-based sample at
which each count must happen. No recorded data is used.
"""
import json
from pathlib import Path

import numpy as np

from counter import RepCounter
from data import HZ

TILTED = np.array([0.6, -0.48, 0.64])


def swing(angle, seconds):
    """Turn speed for one smooth movement through `angle` rad."""
    n = int(seconds * HZ)
    return angle * np.pi / 2 / seconds * np.sin(np.pi * (np.arange(n) + 0.5) / n)


def rest(seconds):
    return np.zeros(int(seconds * HZ))


def reps(n, angle, out, hold, back):
    return [np.concatenate([swing(angle, out), rest(hold), swing(-angle, back)])] * n


# name: (movements, axis, add noise and offset, expected count)
CASES = {
    "steady": (reps(8, 1.5, 1.2, 0, 1.2), (1, 0, 0), False, 8),
    "slow_with_hold": (reps(5, 1.5, 3, 2, 3), TILTED, False, 5),
    "small_row": (reps(8, 0.6, 1, 0.2, 1), (0, 0, 1), False, 8),
    "noise_and_offset": (reps(8, 1.2, 1.5, 0.3, 1.5), TILTED, True, 8),
    "short_movements_ignored": (reps(4, 1.5, 1.2, 0, 1.2) + reps(3, 0.3, 0.6, 0, 0.6) + reps(2, 1.5, 1.2, 0, 1.2), (1, 0, 0), False, 6),
    "setup_counts_once": (reps(1, 2.5, 1, 0, 1) + [rest(1)] + reps(6, 0.6, 1, 0.2, 1), (0, 1, 0), False, 7),
    "still": ([rest(10)], (1, 0, 0), True, 0),
}

if __name__ == "__main__":
    rng, saved = np.random.default_rng(0), []
    for name, (pieces, axis, noisy, expected) in CASES.items():
        x = np.concatenate([*pieces, rest(1)])[:, None] * np.array(axis, float)
        if noisy:
            x = x + rng.normal(0, 0.03, x.shape) + np.array([0.01, -0.01, 0.005])
        x = x.round(4)
        c = RepCounter()
        counted = [i for i, row in enumerate(x.tolist()) if c.add(*row)]
        assert len(counted) == expected, (name, counted)
        if name in ("steady", "slow_with_hold", "small_row", "noise_and_offset"):
            ends = np.arange(1, expected + 1) * len(pieces[0])
            late = (np.array(counted) - ends) / HZ
            assert (np.array(counted) > ends - len(pieces[0])).all() and late.max() <= 2
            print(f"{name}: counted {-late.max():.1f} to {-late.min():.1f} s before the arm is back")
        saved.append(dict(name=name, samples=x.tolist(), counted_at=counted))
    path = Path(__file__).parent / "fixtures/reps.json"
    path.parent.mkdir(exist_ok=True)
    path.write_text(json.dumps(dict(hz=HZ, cases=saved), separators=(",", ":")) + "\n")
    print(f"{len(saved)} cases, {path.stat().st_size // 1024} KB")
