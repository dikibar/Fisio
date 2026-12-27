"""Where the method fails, drawn from the public recordings. Run: python ml/failures.py

Writes docs/failures/*.svg and prints the numbers used in the README.
"""
from pathlib import Path

import numpy as np

from counter import V1, RepCounter
from data import EXERCISES, HZ, features, phytmo, spar, windows
from reference import score

OUT = Path(__file__).resolve().parents[1] / "docs/failures"
INK, SOFT, GRID, LINE, MARK = "#24131C", "#5C4A53", "#E9DDE3", "#5C4A53", "#D62A6F"


def trace(x):
    """The arm angle that the counter follows, and the samples at which it counted."""
    c, angle, counted = RepCounter(), [], []
    for i, row in enumerate(x[:, 3:].tolist()):
        if c.add(*row):
            counted.append(i)
        angle.append(c.angle)
    return np.array(angle), counted


def draw(name, title, unit, panels):
    """Panels below each other with one shared scale: (heading, values, marked samples)."""
    W, H, L, R, TOP = 880, 150, 56, 16, 64
    seconds = max(len(v) for _, v, _ in panels) / HZ
    low, high = min(v.min() for _, v, _ in panels), max(v.max() for _, v, _ in panels)
    X = lambda s: L + s / seconds * (W - L - R)
    height = TOP + len(panels) * (H + 48) + 24
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {height}" font-family="system-ui, sans-serif" font-size="13" fill="{SOFT}">',
         f'<rect width="{W}" height="{height}" rx="12" fill="#fff"/><text x="16" y="32" font-size="17" font-weight="600" fill="{INK}">{title}</text>']
    for k, (heading, v, marks) in enumerate(panels):
        top = TOP + k * (H + 48) + 24
        Y = lambda a: top + (high - a) / (high - low) * H
        s.append(f'<text x="16" y="{top - 12}" fill="{INK}">{heading}</text>')
        for tick in range(int(np.ceil(low)), int(high) + 1, max(1, round((high - low) / 4))):
            s.append(f'<path d="M{L} {Y(tick):.1f}H{W - R}" stroke="{GRID}"/><text x="{L - 8}" y="{Y(tick) + 4:.1f}" text-anchor="end">{tick}</text>')
        points = " ".join(f"{X(i / HZ):.1f},{Y(v[i]):.1f}" for i in range(0, len(v), 5))
        s.append(f'<polyline points="{points}" fill="none" stroke="{LINE}" stroke-width="2" stroke-linejoin="round"/>')
        s += [f'<circle cx="{X(i / HZ):.1f}" cy="{Y(v[i]):.1f}" r="5" fill="{MARK}" stroke="#fff" stroke-width="2"/>' for i in marks]
    s += [f'<text x="{X(t):.1f}" y="{height - 24}" text-anchor="middle">{t}</text>' for t in range(0, int(seconds) + 1, 10)]
    s.append(f'<text x="{W - R}" y="{height - 8}" text-anchor="end">seconds</text><text x="16" y="50" font-size="12">{unit}</text></svg>')
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"{name}.svg").write_text("\n".join(s) + "\n")


if __name__ == "__main__":
    sets = {(p, EXERCISES[e], side): x for p, e, side, x in spar() if EXERCISES[e] in V1}
    counts = {k: len(trace(x)[1]) for k, x in sets.items()}
    print("sets more than 1 off:", {" ".join(k): n for k, n in counts.items() if abs(n - 20) > 1}, "of", len(sets))

    x = sets["S10", "trapezius_row", "L"]
    (a, m), (b, n) = trace(x), trace(x[HZ:])
    print(f"setup movement: {len(m)} counted, {len(n)} without the first second")
    draw("setup-movement", "A setup movement hides the first reps", "Arm angle in rad. Dots are counted reps. The file is labelled 20 reps.",
         [(f"From the first sample: {len(m)} counted", a, m), (f"Without the first second: {len(n)} counted", b, n)])

    a, m = trace(sets["S15", "forward_elevation", "L"])
    b, n = trace(sets["S20", "trapezius_row", "L"])
    print(f"labels: S15 {len(m)} counted, S20 {len(n)} counted")
    draw("label-mismatch", "Two recordings that do not look like 20 reps", "Arm angle in rad. Dots are counted reps. Both files are labelled 20 reps.",
         [(f"Forward elevation: {len(m)} counted", a, m), (f"Trapezius row: {len(n)} counted", b, n)])

    turn = lambda x: np.linalg.norm(x[:, 3:], axis=1)
    recs = {(p, e, w, s, side): x for p, e, w, s, side, x in phytmo()}
    for e in ("EFE", "EAH", "SQZ"):
        print(e, "median turning speed", round(float(np.median([np.mean(turn(x)) for k, x in recs.items() if k[1] == e and k[2] == 0])), 2), "rad/s")
    missed = []
    for (p, e, w, s, side), x in recs.items():
        ref = recs.get((p, e, 0, 1, side))
        if e == "SQZ" and w == 1 and ref is not None:
            missed.append((score(features(windows(x)), [features(windows(ref))]), p, s, side))
    print(f"SQZ wrong sets below the limit: {sum(m[0] <= 1.73 for m in missed)}/{len(missed)}")
    v, p, s, side = min(missed)
    draw("small-movement", "A wrong movement that is not noticed", "Turning speed of the forearm in rad/s. Both recordings are from the same person.",
         [("Reference: arms squeezed as instructed", turn(recs[p, "SQZ", 0, 1, side]), []),
          (f"Done wrong on purpose, score {v:.2f} (limit 1.73)", turn(recs[p, "SQZ", 1, s, side]), [])])
