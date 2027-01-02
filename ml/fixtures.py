"""Made-up gyroscope signals with known answers, shared with the Swift tests. Run: python ml/fixtures.py

Writes ml/fixtures/reps.json: for each case the samples (rad/s, 50 Hz) and the 0-based sample at
which each count must happen. Writes ml/fixtures/reference.json: one made-up reference set, other sets,
and the score each must get. Writes ml/fixtures/angles.json: made-up arms and the angle at every
sample. No recorded data is used.
"""
import json
from pathlib import Path

import numpy as np

from angle import measure
from counter import RepCounter
from data import HZ, features, windows
from reference import ratio, score
from which import MARGIN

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



def arm_set(n, angle, seconds, rng, order=(0, 1, 2, 3, 4, 5)):
    """Six channels for `n` reps of raising the arm: gravity turns with the arm, plus a little noise.

    Another order of the channels is another exercise."""
    w = np.concatenate([swing(angle, seconds), swing(-angle, seconds)] * n)
    a = np.cumsum(w) / HZ
    x = np.column_stack([-np.cos(a), np.sin(a), 0 * a, 0.1 * w, 0 * w, w])[:, order]
    return (x + rng.normal(0, 0.02, x.shape)).round(4)


def arm(exercise, side, angles, rng, crown=1, twist=0.0, hangs=False):
    """A stiff arm that goes out to each of `angles` (degrees) and back: what the Watch feels, and the real angle.

    World: x to the right, y ahead, z up. The palm is held between "to the body" and "to the back".
    Another crown side turns the Watch half a turn; `twist` turns the forearm on the way out.
    With `hangs` the arm is straight down first and then goes to where the exercise begins."""
    begin = -35 if exercise == "trapezius_row" else 0
    way = np.concatenate([np.zeros(HZ)] + [np.r_[h, h[::-1], np.zeros(10)] * (a - begin) for a in angles
                                           for h in [(1 - np.cos(np.pi * (np.arange(65) + 0.5) / 65)) / 2]] + [np.zeros(HZ)])
    if hangs:
        way = np.r_[np.full(HZ, -begin), -begin * (1 + np.cos(np.pi * np.arange(HZ) / HZ)) / 2, way]
    real, out = begin + way, 1 if side == "R" else -1

    def about(axis, degrees):
        k, r = np.cross(np.eye(3), axis), np.radians(degrees)[:, None, None]
        return np.eye(3) + np.sin(r) * k + (1 - np.cos(r)) * (k @ k)

    x = np.array([0, 0, out], float)                      # the Watch's x is up the right arm and down the left
    z = np.array([out, 1, 0]) / 2 ** 0.5
    still = np.column_stack([crown * x, crown * np.cross(z, x), z])
    hand = np.array([0, 0, -1.0])
    turned = about(hand, twist * way / max(way.max(), 1)) @ still
    if exercise == "external_rotation":
        ahead = about(np.array([1.0, 0, 0]), np.full(len(way), 90.0))
        pose = about(np.array([0, 0, 1.0]), -out * real) @ ahead
        length = 0.25
    else:
        pose = about(np.array([1.0, 0, 0]), real if exercise == "forward_elevation" else -real)
        length = 0.55
    place, r = length * pose @ hand, pose @ turned
    speed_up = np.gradient(np.gradient(place, 1 / HZ, axis=0), 1 / HZ, axis=0) / 9.81
    a = np.einsum("nji,nj->ni", r, speed_up + [0, 0, -1])
    step = np.einsum("nji,njk->nik", r[:-1], r[1:])
    w = np.column_stack([step[:, 2, 1] - step[:, 1, 2], step[:, 0, 2] - step[:, 2, 0], step[:, 1, 0] - step[:, 0, 1]]) / 2 * HZ
    return np.column_stack([a, np.r_[w, w[-1:]]]) + rng.normal(0, 0.01, (len(a), 6)), real


# name: (reps, angle in rad, seconds per half rep)
SETS = {"same": (12, 1.5, 1.2), "shorter": (12, 0.9, 1.2), "faster": (12, 1.5, 0.6), "too_short": (1, 1.5, 1.2)}
OTHER = (2, 0, 1, 5, 3, 4)


def write_reference():
    rng = np.random.default_rng(1)
    ref = arm_set(10, 1.5, 1.2, rng)
    other = arm_set(10, 1.5, 1.2, np.random.default_rng(2), OTHER)
    saved = []
    for name, args in SETS.items():
        x = arm_set(*args, rng)
        f = features(windows(x))
        saved.append(dict(name=name, samples=x.tolist(), score=float(score(f, [features(windows(ref))])) if len(f) else None))
    x = arm_set(12, 1.4, 1.2, rng, OTHER)
    saved.append(dict(name="another_exercise", samples=x.tolist(), score=float(score(features(windows(x)), [features(windows(ref))]))))
    for c in saved:
        f = features(windows(np.array(c["samples"])))
        c["ratio"] = float(ratio(f, features(windows(other)), features(windows(ref)))) if len(f) else None
    s = {c["name"]: c["score"] for c in saved}
    assert s["same"] < 1.73 < min(s["shorter"], s["faster"]) and s["too_short"] is None, s
    r = {c["name"]: c["ratio"] for c in saved}
    assert r["another_exercise"] < MARGIN and min(r["same"], r["shorter"], r["faster"]) > MARGIN, r
    path = Path(__file__).parent / "fixtures/reference.json"
    path.write_text(json.dumps(dict(hz=HZ, reference=ref.tolist(), other=other.tolist(), cases=saved), separators=(",", ":")) + "\n")
    print({k: v and round(v, 2) for k, v in s.items()}, f"{path.stat().st_size // 1024} KB")


def write_angles():
    saved = []
    for i, (exercise, side, angles, crown, twist, hangs) in enumerate((("forward_elevation", "R", (90, 62, 110), 1, 60, False), ("external_rotation", "L", (45, 28, 50), -1, 0, False),
                                                                 ("external_rotation", "R", (45, 30, 45), 1, 0, False), ("trapezius_row", "L", (25, 12, 30), 1, 0, False),
                                                                 ("trapezius_row", "R", (25, 25, 25), -1, 0, True))):
        x = arm(exercise, side, angles, np.random.default_rng(10 + i), crown, twist, hangs)[0].round(4)
        now, peaks = measure(x, exercise, side)
        assert np.abs(peaks - angles)[hangs:].max() < 5, (exercise, side, peaks)
        saved.append(dict(exercise=exercise, side=side, samples=x.tolist(), now=now.round(6).tolist(), peaks=peaks.round(6).tolist()))
    path = Path(__file__).parent / "fixtures/angles.json"
    path.write_text(json.dumps(dict(hz=HZ, cases=saved), separators=(",", ":")) + "\n")
    print(f"{len(saved)} arms, {path.stat().st_size // 1024} KB")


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
    write_reference()
    write_angles()
