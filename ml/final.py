"""Final test on own recordings, tickets M6 and M8. Run: python ml/final.py tune, commit, then: python ml/final.py test [net]

`tune` looks only at the first two people and writes ml/limits.json. `test` refuses to run until that file
is committed, so the limits cannot be changed after seeing the answers. References come from day 1 and
tested sets from day 2, because that is what the app has to deal with.
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np
import pandas as pd
from sklearn.metrics import roc_auc_score

import own
from data import features, windows
from evaluate import forest
from reference import score
from shortreps import heights

TUNING = ("P01", "P02")
LIMITS = Path(__file__).parent / "limits.json"


def references(recordings, sets):
    """The first `sets` reference recordings of day 1 for every person and exercise."""
    found = {}
    for r in recordings:
        if r.day == 1 and r.kind.startswith("ref") and int(r.kind[3]) <= sets:
            found.setdefault((r.person, r.exercise), []).append(r.x)
    return {k: v for k, v in found.items() if len(v) == sets}


def tested(recordings):
    """Sets of day 2. Changed form is only done on day 1, so it is easier than the others."""
    return [r for r in recordings if not r.kind.startswith("ref") and (r.day == 2 or r.kind == "form")]


def compare(recordings, sets):
    refs, rows = references(recordings, sets), []
    for r in tested(recordings):
        ref = refs.get((r.person, r.exercise))
        if ref is not None:
            f, parts = features(windows(r.x)), [features(windows(x)) for x in ref]
            rows.append(dict(p=r.person, exercise=r.exercise, kind=r.kind, wrong=int(r.kind != "good"), score=score(f, parts),
                             x=r.x, ref=np.concatenate([windows(x) for x in ref])))
    return pd.DataFrame(rows)


def best_limit(right, wrong):
    """Between right and wrong values: the limit that separates them best, in the middle of equally good ones."""
    v = np.unique(np.concatenate([right, wrong]))
    middle = (v[1:] + v[:-1]) / 2
    gain = np.array([(wrong > m).mean() - (right > m).mean() for m in middle])
    best = middle[np.isclose(gain, gain.max())]
    return float(best[(len(best) - 1) // 2]), float(gain.max())


def tune(recordings):
    recordings = [r for r in recordings if r.person in TUNING]
    found = {}
    for sets in (1, 2, 3):
        d = compare(recordings, sets)
        if len(d):
            d = d[d.kind != "form"]
            found[sets] = best_limit(d.score[d.wrong == 0].to_numpy(), d.score[d.wrong == 1].to_numpy())
    if not found:
        raise SystemExit(f"No complete sets of {' and '.join(TUNING)} yet")
    top = max(gain for _, gain in found.values())
    sets = min(n for n, (_, gain) in found.items() if gain >= top - 0.02)      # fewest reference sets that are as good
    reps = rep_heights(recordings, sets)
    low = lambda kind: -np.concatenate(reps.heights[reps.kind == kind].to_list())
    return dict(sets=sets, limits={str(n): round(limit, 3) for n, (limit, _) in found.items()},
                short_rep=round(-best_limit(low("good"), low("short"))[0], 3))


def scaled(d):
    """Windows in units of the person's own reference, so that a trained model can be used for new people."""
    X, y, n = [], [], []
    for i, row in enumerate(d.itertuples()):
        w = windows(row.x)
        X.append((w - row.ref.mean((0, 1))) / row.ref.std(1).mean(0).clip(1e-2))
        y += [row.wrong] * len(w)
        n += [i] * len(w)
    return np.concatenate(X), np.array(y), np.array(n)


def trained(d, fit):
    """Every person is judged by a model that was trained on all others."""
    X, y, n = scaled(d)
    person, out = d.p.to_numpy()[n], np.zeros(len(n))
    for p in set(person) - set(TUNING):
        out[person == p] = fit(X[person != p], y[person != p], X[person == p])
    return pd.Series(out).groupby(n).mean().to_numpy() > 0.5


def judge(recordings, limits, net=False):
    parts = []
    for sets, limit in limits["limits"].items():
        d = compare(recordings, int(sets)).assign(sets=int(sets))
        d["distance"] = d.score > limit
        d["forest"] = trained(d, lambda X, y, T: forest().fit(features(X), y).predict_proba(features(T))[:, 1])
        if net:
            from cnn import predict, train
            d["net"] = trained(d, lambda X, y, T: predict(train(X, y, 2), T)[:, 1])
        parts.append(d[~d.p.isin(TUNING)])
    return pd.concat(parts).drop(columns=["x", "ref"])


def rep_heights(recordings, sets):
    refs = references(recordings, sets)
    return pd.DataFrame([dict(p=r.person, exercise=r.exercise, kind=r.kind, heights=np.array(heights(r.x, refs[r.person, r.exercise])))
                         for r in tested(recordings) if (r.person, r.exercise) in refs])


def short_reps(recordings, limits):
    d = rep_heights([r for r in recordings if r.person not in TUNING], limits["sets"])
    return d.assign(share=[(h < limits["short_rep"]).mean() if len(h) else 0.0 for h in d.heights])


def locked(path=LIMITS):
    git = lambda *a: subprocess.run(["git", "-C", str(path.parent), *a, str(path)], capture_output=True, text=True)
    if not path.exists() or git("ls-files", "--error-unmatch").returncode or git("status", "--porcelain").stdout:
        raise SystemExit(f"Run `tune` and commit {path.name} before opening the test people")
    return json.loads(path.read_text())


def report(recordings, limits, net):
    d = judge(recordings, limits, net)
    methods = ["distance", "forest"] + ["net"] * net
    print(f"{d.p.nunique()} people who were not used for tuning, reference sets chosen: {limits['sets']}\n")
    print("Share of sets called different, by method and number of reference sets (good should be low, the others high)")
    print(d.groupby(["sets", "kind"])[methods].mean().round(2).to_string())
    main = d[(d.sets == limits["sets"]) & (d.kind != "form")]
    print("\nArea under the curve of the distance:", round(roc_auc_score(main.wrong, main.score), 2))
    print("\nPer person: changed sets caught, right sets flagged")
    print(pd.DataFrame({"caught": main[main.wrong == 1].groupby("p").distance.mean(), "flagged": main[main.wrong == 0].groupby("p").distance.mean()}).round(2).to_string())
    caught, flagged = main.distance[main.wrong == 1].mean(), main.distance[main.wrong == 0].mean()
    print(f"\nM6: caught {caught:.0%} (at least 80%), flagged {flagged:.0%} (at most 10%): {'PASS' if caught >= .8 and flagged <= .1 else 'FAIL'}")
    s = short_reps(recordings, limits)
    reps, sets = s.share[s.kind == "short"].mean(), (s.share[s.kind == "good"] > 0).mean()
    print(f"M8: short reps marked {reps:.0%} (at least 80%), right sets with a mark {sets:.0%} (at most 10%): {'PASS' if reps >= .8 and sets <= .1 else 'FAIL'}")


if __name__ == "__main__":
    recordings, refused = own.load()
    for path, reason in refused:
        print(f"REFUSED {path.name}: {reason}")
    if not recordings:
        sys.exit(f"No recordings in {own.FOLDER}")
    if sys.argv[1:2] == ["tune"]:
        limits = tune(recordings)
        LIMITS.write_text(json.dumps(limits, indent=1) + "\n")
        print(limits, "written to", LIMITS.name)
    elif sys.argv[1:2] == ["test"]:
        report(recordings, locked(), "net" in sys.argv)
    else:
        sys.exit(__doc__)
