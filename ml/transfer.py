"""Does the form check work on an exercise it was never trained on? Run: python ml/transfer.py

Every test recording comes from an unseen person AND an unseen exercise. Only that person's own
reference set (series 1 of the right form) is available, as it would be in the app.
"""
import numpy as np
import pandas as pd
from sklearn.metrics import roc_auc_score
from sklearn.model_selection import GroupKFold

from data import features, phytmo, windows
from evaluate import forest, logistic


def load():
    recs = [(p, e, w, s, side, features(windows(x))) for p, e, w, s, side, x in phytmo()]
    ref = {(p, e, side): f for p, e, w, s, side, f in recs if w == 0 and s == 1 and len(f)}
    rows, scaled = [], []
    for n, (p, e, w, s, side, f) in enumerate(recs):
        if (p, e, side) not in ref or (w == 0 and s == 1) or not len(f):
            continue
        r = ref[p, e, side]
        size = np.tile(r[:, 6:12].mean(0), 5)          # the person's usual movement size per channel
        rows += [(p, e, w, n)] * len(f)
        scaled.append((f - r.mean(0)) / size.clip(1e-2))
    return pd.DataFrame(rows, columns=["p", "e", "y", "n"]), np.concatenate(scaled)


def score(name, m, v, limit=0.5):
    r = m.assign(v=v).groupby("n").agg(y=("y", "first"), v=("v", "mean"))
    hit = r.v > limit
    print(f"   {name:26s} AUC {roc_auc_score(r.y, r.v):.2f} | wrong caught {hit[r.y == 1].mean():.0%}, "
          f"right flagged {hit[r.y == 0].mean():.0%}")


if __name__ == "__main__":
    m, X = load()
    y = m.y.to_numpy()
    distance = np.abs(X).mean(1)                       # no training: how far from the person's reference
    for ex in ("EFE", "EAH", "SQZ"):
        print(f"{ex}: {m[m.e == ex].n.nunique()} test recordings")
        test_ex = (m.e == ex).to_numpy()
        right = m[~test_ex & (y == 0)].assign(v=distance[~test_ex & (y == 0)])
        limit = right.groupby("n").v.mean().quantile(0.95)   # set on the other two exercises only
        score("Distance, no training", m[test_ex], distance[test_ex], limit)
        for name, mk in (("Logistic", logistic), ("Forest", forest)):
            for tag, pool in (("same exercise", test_ex), ("new exercise", ~test_ex)):
                v = np.full(len(m), np.nan)
                for tr, te in GroupKFold(5).split(X, groups=m.p):
                    a, b = tr[pool[tr]], te[test_ex[te]]
                    assert not set(m.p.iloc[a]) & set(m.p.iloc[b])
                    v[b] = mk().fit(X[a], y[a]).predict_proba(X[b])[:, 1]
                score(f"{name}, {tag}", m[test_ex], v[test_ex])
