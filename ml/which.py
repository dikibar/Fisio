"""Did the person do another exercise than the one they chose? Run: python ml/which.py

No trained model: the set is compared with the person's own references of the other exercises too.
Another exercise is suspected only when the set is far from the chosen reference AND clearly closer
to one of the others, so a wrong movement of the right exercise should not raise the question.
"""
import numpy as np
import pandas as pd
from sklearn.model_selection import GroupKFold

from counter import V1
from data import EXERCISES, features, phytmo, spar, windows
from reference import distance, ratio, score

LIMIT = 1.73                                              # ml/reference.py
MARGINS = np.arange(0.3, 1.01, 0.05)
MARGIN = 0.3                                              # used by the app: the most careful one


def compare(who, chosen, done, wrong, f, refs):
    """One set against the chosen reference and the closest other one."""
    others = {e: distance(f, r) for e, r in refs.items() if e != chosen}
    best = min(others, key=others.get)
    return dict(p=who, chosen=chosen, done=done, wrong=wrong, score=score(f, [refs[chosen]]),
                ratio=ratio(f, refs[best], refs[chosen]), best=best)


def load_phytmo():
    """Reference and test are separate recordings, but the three exercises are not those of the app."""
    recs = [(p, e, w, s, side, features(windows(x))) for p, e, w, s, side, x in phytmo()]
    right = {(p, side, s, e): f for p, e, w, s, side, f in recs if w == 0}
    for p, e, w, s, side, f in recs:
        for ref in (1, 2):
            refs = {k: right.get((p, side, ref, k)) for k in ("EFE", "EAH", "SQZ")}
            if any(r is None or len(r) < 4 for r in refs.values()) or (w == 0 and s == ref) or len(f) < 1:
                continue
            for chosen in refs:
                yield compare(p, chosen, e, w, f, refs)


def load_spar():
    """The app's own exercises, but reference and test are two halves of one set."""
    sets = {}
    for p, e, side, x in spar():
        if EXERCISES[e] in V1:
            f = features(windows(x))
            half = len(f) // 2
            sets.setdefault((p, side), {})[EXERCISES[e]] = (f[:half], f[half + 1:])
    for (p, side), halves in sets.items():
        refs = {e: a for e, (a, _) in halves.items()}
        if len(refs) < 3 or min(map(len, refs.values())) < 4:
            continue
        for done, (_, f) in halves.items():
            for chosen in refs:
                yield compare(p, chosen, done, 0, f, refs) | {"side": side}


def report(name, d):
    other = d.chosen != d.done
    print(f"\n{name}: {d.p.nunique()} people, {other.sum()} sets of another exercise, {(~other).sum()} of the chosen one")
    asked = pd.Series(False, d.index)
    for tr, te in GroupKFold(5).split(d, groups=d.p):
        a, b = d.iloc[tr], d.iloc[te]
        assert not set(a.p) & set(b.p)
        # largest margin with at most 2% needless questions for other people
        ok = [m for m in MARGINS if ((a.score > LIMIT) & (a.ratio < m))[a.chosen == a.done].mean() <= 0.02]
        margin = max(ok, default=0)
        asked[b.index] = (b.score > LIMIT) & (b.ratio < margin)
        print(f"  margin {margin:.2f}", end="")
    print(f"\n  another exercise noticed {asked[other].mean():.1%}, and named correctly {(d.best == d.done)[other & asked].mean():.1%}")
    for w in sorted(d.wrong.unique()):
        m = ~other & (d.wrong == w)
        print(f"  needless question, {'wrong' if w else 'right'} movement: {asked[m].mean():.1%} ({asked[m].sum()}/{m.sum()})")
    print("  noticed per exercise done", asked[other].groupby(d.done[other]).mean().round(2).to_dict())
    print("  worst people", asked[other].groupby(d.p[other]).mean().sort_values().head(3).round(2).to_dict())


def table(name, d):
    """What each margin costs and finds, without choosing one."""
    other = d.chosen != d.done
    rows = {}
    for m in (0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 1.0):
        asked = (d.score > LIMIT) & (d.ratio < m)
        rows[m] = {"noticed": asked[other].mean(), "needless, right": asked[~other & (d.wrong == 0)].mean(),
                   "needless, wrong": asked[~other & (d.wrong == 1)].mean(), "worst person": asked[other].groupby(d.p[other]).mean().min()}
    print(name, "\n", pd.DataFrame(rows).T.round(3))


if __name__ == "__main__":
    for name, load in (("PHYTMO, separate recordings", load_phytmo), ("SPAR Apple Watch, halves of one set", load_spar)):
        d = pd.DataFrame(load())
        report(name, d)
        table(name, d)
