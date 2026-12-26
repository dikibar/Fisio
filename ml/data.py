"""Load wrist recordings into one format: 50 Hz, columns ax ay az (g, with gravity), wx wy wz (rad/s)."""
import re
from pathlib import Path

import numpy as np
import pandas as pd

RAW = Path(__file__).resolve().parents[1] / "data/raw"
HZ, WIN, HOP = 50, 200, 100                   # 4 s windows, 50% overlap
EXERCISES = ["pendulum", "abduction", "forward_elevation", "internal_rotation",
             "external_rotation", "trapezius_row", "bent_row"]


def spar():
    """Apple Watch, 20 people, 7 shoulder exercises: (person, exercise, side, signal)."""
    for p in sorted((RAW / "spar_watch").glob("S*.csv")):
        s, e, side = re.fullmatch(r"S(\d+)_E(\d)_([LR])", p.stem).groups()
        yield f"S{int(s):02d}", int(e), side, pd.read_csv(p).to_numpy(float)


def phytmo():
    """Forearm sensor, 30 people: (person, exercise, wrong 0/1, series, side, signal)."""
    for p in sorted((RAW / "phytmo_forearm").glob("*.csv")):
        who, ex, wrong, series, side = re.fullmatch(r"([A-E]\d\d)([A-Z]{3})(\d)_(\d)_([LR])", p.stem).groups()
        d = pd.read_csv(p).to_numpy(float)[:, :7]
        d = d[np.isfinite(d).all(1)]
        t, i = np.unique(d[:, 0], return_index=True)
        x = np.column_stack([d[i, 4:7], np.radians(d[i, 1:4])])
        grid = np.arange(t[0], t[-1], 1 / HZ)
        yield who, ex, int(wrong), int(series), side, np.column_stack([np.interp(grid, t, c) for c in x.T])


def windows(x):
    return np.stack([x[i:i + WIN] for i in range(0, len(x) - WIN + 1, HOP)]) if len(x) >= WIN else np.empty((0, WIN, 6))


def features(w):
    d = np.diff(w, axis=1)
    return np.concatenate([w.mean(1), w.std(1), w.min(1), w.max(1), np.abs(d).mean(1)], 1)


if __name__ == "__main__":
    a = [(p, EXERCISES[e], len(x) / HZ, np.median(np.linalg.norm(x[:, :3], axis=1))) for p, e, _, x in spar()]
    a = pd.DataFrame(a, columns="person exercise sec g".split())
    print("SPAR:", len(a), "sets,", a.person.nunique(), "people,", round(a.sec.sum() / 60), "min, gravity", a.g.median().round(2))
    print(a.groupby("exercise").sec.describe()[["count", "min", "50%", "max"]].round(0))
    b = [(p, e, w, s, len(x) / HZ, np.median(np.linalg.norm(x[:, :3], axis=1))) for p, e, w, s, _, x in phytmo()]
    b = pd.DataFrame(b, columns="person exercise wrong series sec g".split())
    print("PHYTMO:", len(b), "recordings,", b.person.nunique(), "people,", round(b.sec.sum() / 60), "min, gravity", b.g.median().round(2))
    print(b.groupby(["exercise", "wrong"]).agg(n=("sec", "size"), people=("person", "nunique"), sec=("sec", "median")).round(0))
    assert abs(a.g.median() - 1) < 0.1 and abs(b.g.median() - 1) < 0.1
