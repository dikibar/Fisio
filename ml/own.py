"""Read and check recordings made with the Watch app. Run: python ml/own.py [folder]

The file format is a contract with the Swift app, see "Format rekaman" in tiket.md. Run this before a
participant goes home: every refused file is named, with every reason, so the set can be done again.
"""
import re
import sys
from collections import namedtuple
from pathlib import Path

import numpy as np
import pandas as pd

from counter import V1, RepCounter
from data import EXERCISES, HZ, RAW, WIN, features, spar, windows

FOLDER = RAW / "own"
COLUMNS = ["t", "ax", "ay", "az", "wx", "wy", "wz"]
NAME = re.compile(rf"(P\d\d)_d([12])_({'|'.join(V1)})_(ref[123]|good|short|fast|form)")
RATE, GAP, REST = (45, 55), 0.2, (0.9, 1.1)               # Hz, seconds, g
GET_READY = 3.0                                           # seconds that the app ignores too, see RepWriter.swift
SHORTEST, SHORTEST_REF = WIN / HZ, 10.0                   # seconds of movement; a shorter reference cannot be compared with
KINDS = {1: ("ref1", "ref2", "ref3", "good", "short", "fast", "form"), 2: ("good", "short", "fast")}

Recording = namedtuple("Recording", "person day exercise kind x rate gap rest")


def read(path):
    """One recording at 50 Hz without the getting ready. Raises ValueError with every reason why it cannot be used."""
    name = NAME.fullmatch(path.stem)
    if not name or path.suffix != ".csv":
        raise ValueError("the name must look like P01_d1_external_rotation_good.csv")
    try:
        d = pd.read_csv(path)
    except (pd.errors.ParserError, pd.errors.EmptyDataError, UnicodeDecodeError) as e:
        raise ValueError(f"not a readable CSV file: {e}") from e
    if list(d.columns) != COLUMNS:
        raise ValueError(f"the columns must be {','.join(COLUMNS)}")
    try:
        d = d.to_numpy(float)
    except ValueError as e:
        raise ValueError(f"not a number: {e}") from e
    if len(d) < 2 or not np.isfinite(d).all():
        raise ValueError("no samples" if len(d) < 2 else "empty or infinite values")
    t, x = d[:, 0], d[:, 1:]
    step = np.diff(t)
    rate, gap = 1 / max(np.median(step), 1e-9), step.max()
    # at rest: the second in which the Watch turned least
    turn = np.convolve(np.linalg.norm(x[:, 3:], axis=1), np.ones(HZ), "valid") if len(x) >= HZ else np.zeros(1)
    rest = np.median(np.linalg.norm(x[turn.argmin():turn.argmin() + HZ, :3], axis=1))
    problems, seconds, needed = [], t[-1] - GET_READY, SHORTEST_REF if name[4].startswith("ref") else SHORTEST
    if t[0] != 0 or (step <= 0).any():
        problems.append("time does not start at 0 or goes backwards")
    if seconds < needed:
        problems.append(f"too short: {max(seconds, 0):.1f} s after getting ready, at least {needed:.0f} s is needed")
    if not RATE[0] <= rate <= RATE[1]:
        problems.append(f"{rate:.0f} Hz instead of about {HZ} Hz")
    if gap > GAP:
        problems.append(f"a gap of {gap:.2f} s at {t[step.argmax()]:.1f} s")
    if not REST[0] <= rest <= REST[1]:
        problems.append(f"acceleration at rest is {rest:.2f} g instead of about 1 g")
    if problems:
        raise ValueError("; ".join(problems))
    grid = np.arange(0, t[-1] + 1e-6, 1 / HZ)
    x = np.column_stack([np.interp(grid, t, c) for c in x.T])[round(GET_READY * HZ):]
    if name[4].startswith("ref") and count(x) == 0:
        raise ValueError("no reps were counted in this reference")
    return Recording(name[1], int(name[2]), name[3], name[4], x, rate, gap, rest)


def load(folder=FOLDER):
    """Returns the usable recordings, and (path, reason) for the others."""
    good, refused = [], []
    for path in sorted(p for p in Path(folder).glob("*.csv") if p.name != "sets.csv"):
        try:
            good.append(read(path))
        except ValueError as reason:
            refused.append((path, str(reason)))
    return good, refused


def count(x):
    c = RepCounter()
    return sum(c.add(*row) for row in x[:, 3:].tolist())


def missing(recordings):
    """Sets of the protocol that are not there, for every day that a person has started."""
    have = {(r.person, r.day, r.exercise, r.kind) for r in recordings}
    return [f"{p}_d{day}_{e}_{kind}" for p, day in sorted({h[:2] for h in have}) for e in V1 for kind in KINDS[day]
            if (p, day, e, kind) not in have]


if __name__ == "__main__":
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else FOLDER
    recordings, refused = load(folder)
    if not recordings and not refused:
        sys.exit(f"No recordings in {folder}")
    rows = [(r.person, r.day, r.exercise, r.kind, round(len(r.x) / HZ), round(r.rate, 1), round(r.gap, 3), round(r.rest, 2),
             count(r.x), len(windows(r.x))) for r in recordings]
    if rows:
        print(pd.DataFrame(rows, columns="person day exercise set sec Hz gap rest_g counted windows".split()).to_string(index=False))
        print("\nMean of each channel in the first 4 s, own recordings and SPAR. Opposite signs mean another axis direction.")
        mean = lambda pairs: pd.DataFrame([(e, *features(windows(x[:WIN]))[0, :3]) for e, x in pairs], columns=["exercise", *COLUMNS[1:4]]).groupby("exercise").mean().round(2)
        print(mean((r.exercise, r.x) for r in recordings).join(mean((EXERCISES[e], x) for _, e, _, x in spar()), rsuffix=" SPAR").to_string())
    for path, reason in refused:
        print(f"REFUSED {path.name}: {reason}")
    absent = missing(recordings)
    for name in absent:
        print(f"MISSING {name}")
    print(f"\n{len(recordings)} usable, {len(refused)} refused, {len(absent)} missing")
    sys.exit(bool(refused or absent))
