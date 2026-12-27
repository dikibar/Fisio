"""Which of the app's exercises was this set? Run: python ml/recognise.py          test on unseen people
                                                 python ml/recognise.py export   write the Core ML model into the Watch app

A small network reads 4 s windows and the app averages them over the set. Unlike ml/which.py it needs no reference
from the person. Trained on SPAR (GPL-3.0), so the model file stays out of git; see README.md.
"""
import json
import sys
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import pandas as pd
import torch
from sklearn.model_selection import GroupKFold

from cnn import predict, train
from counter import V1
from data import EXERCISES, HZ, WIN, spar
from evaluate import exercise_windows
from which import LIMIT, MARGIN, load_spar

SURE = 0.5                                                # more likely than all others together; Method.sureExercise in the app
FLIP = np.array([-1, -1, 1, -1, -1, 1])                   # the Watch turned half around, crown on the other side
OUT = Path(__file__).resolve().parents[1] / "app/LatihanBahu Watch App/Data/ShoulderExercise.mlpackage"


def fit(X, y, seed=0, flip=True):
    """Half the epochs when every window is there twice, so the amount of training stays the same."""
    if flip:
        return train(np.concatenate([X, X * FLIP]), np.concatenate([y, y]), len(EXERCISES), seed, 13)
    return train(X, y, len(EXERCISES), seed)


def read(prob, sure=SURE):
    """The app's rule for the average of one set: an exercise of the app, or None when the network is not sure."""
    best = EXERCISES[int(prob.argmax())]
    return best if prob.max() > sure and best in V1 else None


def fold(job):
    tr, te, flip = job
    torch.set_num_threads(2)
    p, y, s, X = exercise_windows()
    assert not set(p[tr]) & set(p[te])
    net = fit(X[tr], y[tr], flip=flip)
    return te, predict(net, X[te]), predict(net, X[te] * FLIP)


def report(name, sets, sure=SURE):
    """sets: person, done, prob. Every set is judged as if each exercise of the app had been chosen."""
    d = pd.DataFrame([dict(p=p, done=done, chosen=c, read=read(prob, sure)) for p, done, prob in sets for c in V1])
    ours, asked, other = d.done.isin(V1), d.read.notna() & (d.read != d.chosen), d.done != d.chosen
    noticed = asked[ours & other]
    print(f"{name:42s} noticed {noticed.mean():6.1%} ({noticed.sum()}/{len(noticed)}), named right {(d.read == d.done)[ours & other & asked].mean():.1%} | "
          f"needless {asked[~other].sum()}/{(~other).sum()} | unknown exercise taken for one of ours {asked[~ours].mean():.1%} | "
          f"worst person {noticed.groupby(d.p[ours & other]).mean().min():.0%}")


def against_references(prob, s):
    """The same second halves of SPAR sets for ml/which.py, for the network, and for the app, which uses both."""
    second = {}
    for n, (p, e, side, _) in enumerate(spar()):
        q = prob[s == n]
        second[p, side, EXERCISES[e]] = q[len(q) // 2 + 1:].mean(0)
    d = pd.DataFrame(load_spar())
    net = pd.Series([read(second[k]) for k in zip(d.p, d.side, d.done)], d.index, dtype=object)
    far, other = d.score > LIMIT, d.done != d.chosen
    own = d.best.where(far & (d.ratio < MARGIN))
    print("\nSame second halves, own reference from the first half")
    for name, r in (("own references", own), ("network", net), ("app: far from own, network, else references", net.where(net.notna(), own).where(far))):
        asked = r.notna() & (r != d.chosen)
        print(f"  {name:44s} noticed {asked[other].mean():.1%} ({asked[other].sum()}/{other.sum()}), named right "
              f"{(r == d.done)[other & asked].mean():.1%}, needless {asked[~other].sum()}/{(~other).sum()}, "
              f"worst person {asked[other].groupby(d.p[other]).mean().min():.0%}")


def test():
    p, y, s, X = exercise_windows()
    folds = list(GroupKFold(5).split(X, groups=p))
    with ProcessPoolExecutor(5) as pool:
        results = list(pool.map(fold, [(tr, te, flip) for flip in (True, False) for tr, te in folds]))
    for flip, part in ((False, results[5:]), (True, results[:5])):
        straight, turned = np.zeros((len(X), len(EXERCISES))), np.zeros((len(X), len(EXERCISES)))
        for te, a, b in part:
            straight[te], turned[te] = a, b
        print("\nTrained", "with the Watch both ways around" if flip else "on the recordings as they are")
        by_set = lambda q, n=None: [(p[s == k][0], EXERCISES[y[s == k][0]], q[s == k][:n].mean(0)) for k in np.unique(s)]
        report("  whole set", by_set(straight))
        report("  whole set, Watch turned around", by_set(turned))
        report("  first 8 s only", by_set(straight, 3))
        if flip:
            for sure in (0.6, 0.8):
                report(f"  whole set, limit {sure}", by_set(straight), sure)
            against_references(straight, s)


def example():
    """A made-up window that the Swift test can make too."""
    t = np.arange(WIN) / HZ
    return np.stack([np.sin((c + 1) * t) for c in range(6)], 1)[None].astype(np.float32)


def export():
    import coremltools as ct
    p, y, s, X = exercise_windows()
    net = fit(X, y)
    model = ct.convert(torch.jit.trace(net, torch.tensor(X[:1], dtype=torch.float32)), inputs=[ct.TensorType("motion", (1, WIN, 6))],
                       outputs=[ct.TensorType("probabilities")], minimum_deployment_target=ct.target.watchOS10)
    model.short_description = "Shoulder exercise from 4 s of wrist motion at 50 Hz: ax ay az (g, with gravity), wx wy wz (rad/s)."
    model.license = "Trained on SPAR (GPL-3.0), https://github.com/dmbee/SPAR-dataset"
    model.user_defined_metadata["classes"] = ",".join(EXERCISES)
    model.user_defined_metadata["example"] = json.dumps(predict(net, example())[0].tolist())     # checked by the Swift test
    model.save(str(OUT))
    idx = np.random.default_rng(0).choice(len(X), 200, replace=False)
    t = time.perf_counter()
    got = np.concatenate([model.predict({"motion": X[i:i + 1].astype(np.float32)})["probabilities"] for i in idx])
    ms, off = (time.perf_counter() - t) / len(idx) * 1000, np.abs(predict(net, X[idx]) - got).max()
    print(f"{OUT.name}: {sum(f.stat().st_size for f in OUT.rglob('*') if f.is_file()) / 1024:.0f} KB, {ms:.2f} ms per window on this Mac, max difference {off:.4f}")
    assert off < 0.02


if __name__ == "__main__":
    export() if "export" in sys.argv else test()
