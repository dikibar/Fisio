"""How often would a normal rep be called shorter than the reference? Run: python ml/shortreps.py

A first look at ticket M8 on public data. All sets here were done as intended, so every flag is a false one.
Neither dataset has sets that were shortened on purpose, so what the method finds is still unknown.
The first rep is left out: half of the SPAR recordings here are cut in the middle of a movement.
"""
from statistics import median

import numpy as np
import pandas as pd

from counter import V1, RepCounter
from data import EXERCISES, HZ, phytmo, spar

LIMITS = (0.5, 0.6, 0.7, 0.8)
ALLOWED = 0.10                                            # M8: at most 10% of right sets with a flagged rep


def swings(x):
    """Size of every rep in rad, as the Watch measures it."""
    c, found = RepCounter(), []
    for row in x[:, 3:].tolist():
        if c.add(*row):
            found.append(c.swings[-1])
    return found


def heights(x, refs):
    """Size of every rep as a share of the usual rep in the person's own reference sets."""
    usual = median([s for r in refs for s in swings(r)])
    return [s / usual for s in swings(x)]


def pairs():
    for p, e, side, x in spar():                          # the app's exercises; two halves of one set
        if EXERCISES[e] in V1:
            half = len(x) // 2
            yield "SPAR " + EXERCISES[e], p, x[half:], x[:half]
    right = {(p, e, side, s): x for p, e, w, s, side, x in phytmo() if w == 0}
    for (p, e, side, s), x in right.items():              # other exercises, but separate recordings
        if s == 2 and (p, e, side, 1) in right:
            yield "PHYTMO " + e, p, x, right[p, e, side, 1]


if __name__ == "__main__":
    rows = []
    for name, p, x, ref in pairs():
        if len(swings(ref)) < 3 or len(swings(x)) < 2:
            continue
        h = np.array(heights(x, [ref]))[1:]
        rows.append(dict(name=name, p=p, reps=len(h), **{f"set<{m}": (h < m).any() for m in LIMITS}, **{f"two<{m}": (h < m).sum() >= 2 for m in LIMITS}))
    d = pd.DataFrame(rows)
    print(d.groupby("name").agg(sets=("p", "size"), people=("p", "nunique"), **{c: (c, "mean") for c in d.columns[3:]}).round(2).to_string())
    for source, g in d.groupby(d.name.str.split().str[0]):
        for m in LIMITS:
            share = g[f"set<{m}"].mean()
            print(f"{source}: rep below {m}: {share:.0%} of right sets flagged, {'within' if share <= ALLOWED else 'above'} the {ALLOWED:.0%} of M8"
                  f" | only sets with 2 or more such reps: {g[f'two<{m}'].mean():.0%}")
