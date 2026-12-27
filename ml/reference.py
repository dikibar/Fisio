"""How far is a set from the person's own reference, compared with how much that reference varies?

Run: python ml/reference.py

The score is (distance of the new set) / (distance between parts of the reference). It needs no wrong
examples, and 1 means "as different as the reference is from itself".
"""
import numpy as np
import pandas as pd
from sklearn.metrics import roc_auc_score
from sklearn.model_selection import GroupKFold

from data import features, phytmo, windows


def distance(f, ref):
    """Mean gap to the reference per window, in units of the usual movement size per channel."""
    size = np.tile(ref[:, 6:12].mean(0), 5).clip(1e-2)
    return np.abs((f - ref.mean(0)) / size).mean()


def variation(refs):
    """Leave one part out. Parts are whole sets, or the two halves when there is only one set."""
    if min(map(len, refs)) < 4:
        raise ValueError("a reference set needs at least 10 seconds of movement")
    if len(refs) == 1:
        half = len(refs[0]) // 2
        # shortcut: halves of one set miss day-to-day change, use 2 or more reference sets once own data exists
        refs = [refs[0][:half], refs[0][half + 1:]]       # skip one window, neighbours share samples
    return np.mean([distance(r, np.concatenate(refs[:i] + refs[i + 1:])) for i, r in enumerate(refs)])


def score(f, refs):
    return distance(f, np.concatenate(refs)) / variation(refs)


def ratio(f, other, chosen):
    """How far a set is from another reference, as a share of the distance to the chosen one."""
    return distance(f, other) / distance(f, chosen)


def load():
    recs = [(p, e, w, s, side, features(windows(x))) for p, e, w, s, side, x in phytmo()]
    right = {(p, e, side, s): f for p, e, w, s, side, f in recs if w == 0}
    rows = []
    for p, e, w, s, side, f in recs:
        for ref in (1, 2):                                # either right set can be the reference
            r = right.get((p, e, side, ref))
            if r is None or (w == 0 and s == ref):
                continue
            rows.append((p, e, w, ref, distance(f, r), score(f, [r])))
    return pd.DataFrame(rows, columns=["p", "e", "wrong", "ref", "one limit", "own limit"])


def check():
    """Made-up features: works with 1 to 3 references, and only a real change scores high."""
    rng = np.random.default_rng(0)
    make = lambda shift=0.0: 1 + shift + rng.normal(0, 0.1, (12, 30))
    for n in (1, 2, 3):
        refs = [make() for _ in range(n)]
        same, changed = score(make(), refs), score(make(0.5), refs)
        assert same < 1.5 < 3 < changed, (n, same, changed)


if __name__ == "__main__":
    check()
    d = load()
    print(f"{d.p.nunique()} people, {len(d)} comparisons")
    for e in sorted(d.e.unique()):
        for name in ("one limit", "own limit"):
            hit = pd.Series(False, d.index)
            for tr, te in GroupKFold(5).split(d, groups=d.p):
                a, b = d.iloc[tr], d.iloc[te]
                assert not set(a.p) & set(b.p)
                limit = a[(a.e != e) & (a.wrong == 0)][name].quantile(0.95)     # other people, other exercises
                hit[b.index] = b[name] > limit
            m = d.e == e
            print(f"{e} {name}: AUC {roc_auc_score(d.wrong[m], d[name][m]):.2f} | wrong caught {hit[m & (d.wrong == 1)].mean():.0%}, "
                  f"right flagged {hit[m & (d.wrong == 0)].mean():.0%}, median right {d[name][m & (d.wrong == 0)].median():.2f}, wrong {d[name][m & (d.wrong == 1)].median():.2f}")
    right = d[d.wrong == 0]
    print("own limit from all right sets:", round(right["own limit"].quantile(0.95), 2))
    flagged = (right["own limit"] > right["own limit"].quantile(0.95)).groupby(right.p).mean()
    print(f"right sets flagged: {(flagged > 0).sum()} of {len(flagged)} people, most for one person {flagged.max():.0%}")
