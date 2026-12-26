"""Test on people the model never saw. Run: python ml/evaluate.py count|exercise|exercise-cnn [seed]|quality"""
import sys

import numpy as np
import pandas as pd
from scipy.signal import butter, find_peaks, sosfiltfilt
from sklearn.ensemble import RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import confusion_matrix, f1_score, roc_auc_score
from sklearn.model_selection import GroupKFold
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

from data import EXERCISES, HZ, features, phytmo, spar, windows


def exercise_windows():
    rows, X = [], []
    for n, (p, e, side, x) in enumerate(spar()):
        w = windows(x)
        rows += [(p, e, n)] * len(w)
        X.append(w)
    p, y, s = map(np.array, zip(*rows))
    return p, y, s, np.concatenate(X)


def grouped(groups, fit):
    """5 folds; every person is entirely in training or entirely in testing."""
    out = None
    for tr, te in GroupKFold(5).split(groups, groups=groups):
        assert not set(groups[tr]) & set(groups[te])
        q = fit(tr, te)
        out = np.zeros((len(groups), q.shape[1])) if out is None else out
        out[te] = q
    return out


def forest():
    return RandomForestClassifier(300, class_weight="balanced", min_samples_leaf=2, n_jobs=3, random_state=0)


def logistic():
    return make_pipeline(StandardScaler(), LogisticRegression(class_weight="balanced", max_iter=3000, C=0.1))


def report_exercise(name, p, y, s, prob, matrix=False):
    hit = prob.argmax(1)
    person = pd.Series(hit == y).groupby(p).mean()
    sets = pd.DataFrame(prob).groupby(s).mean().to_numpy().argmax(1)
    true = pd.Series(y).groupby(s).first().to_numpy()
    print(f"{name:14s} window accuracy {(hit == y).mean():.3f}, macro F1 {f1_score(y, hit, average='macro'):.3f}, "
          f"worst person {person.min():.2f} ({person.idxmin()}) | whole set right {(sets == true).sum()}/{len(true)}")
    if matrix:
        print(pd.DataFrame(confusion_matrix(true, sets), EXERCISES, [e[:9] for e in EXERCISES]).to_string())


def count_reps(x):
    """Peaks of the main movement direction; spacing comes from the signal's own rhythm."""
    z = sosfiltfilt(butter(2, 1.0, fs=HZ, output="sos"), x - x.mean(0), axis=0)
    z = z @ np.linalg.svd(z, full_matrices=False)[2][0]
    ac = np.correlate(z, z, "full")[len(z) - 1:]
    lo, hi = int(1.0 * HZ), min(int(10 * HZ), len(z) // 3)
    pk, _ = find_peaks(ac[lo:hi])
    if not len(pk):
        return 0
    period = lo + pk[np.argmax(ac[lo:hi][pk])]
    return len(find_peaks(z, distance=int(0.6 * period), prominence=0.7 * z.std())[0])


def count():
    for name, c in (("accelerometer", slice(0, 3)), ("gyroscope", slice(3, 6))):
        r = pd.DataFrame([(EXERCISES[e], count_reps(x[:, c]) - 20) for _, e, _, x in spar()], columns=["exercise", "err"])
        print(f"{name}: mean error {r.err.abs().mean():.1f} reps, within 1 {(r.err.abs() <= 1).mean():.0%}, within 2 {(r.err.abs() <= 2).mean():.0%}")
        print("  ", r.groupby("exercise").err.agg(lambda v: v.abs().mean()).round(1).to_dict())


def quality():
    """Right vs wrong form. Series 1 of the right form is each person's reference and is never tested."""
    recs = [(p, e, w, s, side, features(windows(x))) for p, e, w, s, side, x in phytmo()]
    ref = {(p, e, side): (f.mean(0), f.std(0)) for p, e, w, s, side, f in recs if w == 0 and s == 1 and len(f)}
    for ex in ("EFE", "EAH", "SQZ"):
        rows, A, B = [], [], []
        for n, (p, e, w, s, side, f) in enumerate(recs):
            if e != ex or (p, e, side) not in ref or (w == 0 and s == 1) or not len(f):
                continue
            rows += [(p, w, n)] * len(f)
            A.append(f), B.append(f - ref[p, e, side][0])
        p, y, n = map(np.array, zip(*rows))
        A, B = np.concatenate(A), np.concatenate(B)
        true = pd.Series(y).groupby(n).first().to_numpy()
        who = pd.Series(p).groupby(n).first().to_numpy()
        print(f"{ex}: {len(true)} recordings ({true.sum()} wrong), {len(set(p))} people")

        def show(name, score):
            v = pd.Series(score).groupby(n).mean().to_numpy()
            hit = v > 0.5
            both = [roc_auc_score(true[who == q], v[who == q]) for q in set(who) if len(set(true[who == q])) == 2]
            print(f"   {name:32s} AUC {roc_auc_score(true, v):.2f} | wrong caught {hit[true == 1].mean():.0%}, "
                  f"right flagged {hit[true == 0].mean():.0%} | within-person AUC {np.mean(both):.2f}")
        for tag, X in (("no reference", A), ("personal reference", B)):
            for name, mk in (("Logistic", logistic), ("Forest", forest)):
                show(f"{name}, {tag}", grouped(p, lambda tr, te: mk().fit(X[tr], y[tr]).predict_proba(X[te]))[:, 1])
        amp = np.abs(B[:, 6:12] / (A[:, 6:12] - B[:, 6:12]).clip(1e-3)).mean(1)   # relative change in movement size

        def rule(tr, te):
            cut = max(np.quantile(amp[tr], np.linspace(.05, .95, 19)), key=lambda t: f1_score(y[tr], amp[tr] > t, average="macro"))
            return np.column_stack([amp[te] <= cut, amp[te] > cut]).astype(float)
        show("Rule: movement size vs reference", grouped(p, rule)[:, 1])


if __name__ == "__main__":
    t = np.arange(0, 60, 1 / HZ)
    assert abs(count_reps(np.column_stack([np.sin(2 * np.pi * t / 3), 0.1 * t % 1, 0 * t])) - 20) <= 1
    kind = sys.argv[1]
    if kind == "count":
        count()
    elif kind == "quality":
        quality()
    else:
        p, y, s, X = exercise_windows()
        if kind == "exercise":
            F = features(X)
            for name, mk in (("Logistic", logistic), ("Random forest", forest)):
                report_exercise(name, p, y, s, grouped(p, lambda tr, te: mk().fit(F[tr], y[tr]).predict_proba(F[te])), name[0] == "R")
        else:
            import torch

            from cnn import predict, train
            torch.set_num_threads(2)
            seed = int(sys.argv[2]) if len(sys.argv) > 2 else 0
            report_exercise(f"1D-CNN seed {seed}", p, y, s,
                            grouped(p, lambda tr, te: predict(train(X[tr], y[tr], 7, seed), X[te])), seed == 0)
