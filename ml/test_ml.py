"""Checks of the method and of the reader for own recordings. Run: python -m unittest discover ml

Everything here is made up; no recording is needed. The numbers it prints say nothing about people.
"""
import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path

import numpy as np
import pandas as pd

import final
import own
from angle import measure
from counter import RepCounter
from data import HZ, features, windows
from fixtures import OTHER, arm, arm_set, rest, swing
from reference import ratio, score, variation
from shortreps import heights
from which import MARGIN

HERE = Path(__file__).parent


def save(folder, name, x, t=None):
    """A file as the Watch writes it: 3 seconds to get ready, the set, and a second of rest."""
    still = np.tile([0, 0, -1, 0, 0, 0], (HZ, 1))
    x = np.concatenate([still, still, still, x, still]) if t is None else x
    t = np.arange(len(x)) / HZ if t is None else t
    path = Path(folder) / name
    lines = [",".join(["%.4f" % a] + ["%.5f" % v for v in row]) for a, row in zip(t, x)]
    path.write_text("t,ax,ay,az,wx,wy,wz\n" + "\n".join(lines) + "\n")
    return path


class Method(unittest.TestCase):
    def test_counter_ignores_speed_and_pauses(self):
        for seconds, pause in ((0.6, 0), (1.5, 0), (1.0, 2.0)):
            w = np.concatenate([swing(1.5, seconds), rest(pause), swing(-1.5, seconds)] * 8)
            c = RepCounter()
            self.assertEqual(sum(c.add(0, 0, v) for v in w), 8, (seconds, pause))

    def test_counter_ignores_small_shaking(self):
        c = RepCounter()
        w = 0.3 * np.sin(np.arange(20 * HZ) / HZ * 2 * np.pi * 3)
        self.assertEqual(sum(c.add(0, 0, v) for v in w), 0)

    def test_score_grows_with_the_difference(self):
        rng = np.random.default_rng(0)
        f = lambda *a: features(windows(arm_set(*a, rng)))
        ref = [f(10, 1.5, 1.2)]
        same, less, half = (score(f(12, angle, 1.2), ref) for angle in (1.5, 1.2, 0.75))
        self.assertTrue(same < less < half, (same, less, half))

    def test_a_short_reference_is_refused(self):
        with self.assertRaises(ValueError):
            variation([np.ones((3, 30))])

    def test_another_exercise_is_closer_to_its_own_reference(self):
        rng = np.random.default_rng(0)
        raise_, other = (features(windows(arm_set(10, 1.5, 1.2, rng, *o))) for o in ((), (OTHER,)))
        self.assertLess(ratio(features(windows(arm_set(12, 1.4, 1.2, rng, OTHER))), other, raise_), MARGIN)
        self.assertGreater(ratio(features(windows(arm_set(12, 0.8, 1.2, rng))), other, raise_), 1)

    def test_rep_heights_follow_the_reference(self):
        rng = np.random.default_rng(0)
        h = heights(arm_set(8, 0.75, 1.2, rng), [arm_set(10, 1.5, 1.2, rng)])
        self.assertAlmostEqual(float(np.median(h)), 0.5, delta=0.05)

    def test_fixtures_hold_the_current_answers(self):
        """Fails when the method changed but ml/fixtures.py was not run again."""
        for case in json.loads((HERE / "fixtures/reps.json").read_text())["cases"]:
            c = RepCounter()
            self.assertEqual([i for i, row in enumerate(case["samples"]) if c.add(*row)], case["counted_at"], case["name"])
        d = json.loads((HERE / "fixtures/reference.json").read_text())
        ref, other = (features(windows(np.array(d[k]))) for k in ("reference", "other"))
        for case in d["cases"]:
            f = features(windows(np.array(case["samples"])))
            if case["score"] is not None:
                self.assertAlmostEqual(score(f, [ref]), case["score"], places=9)
                self.assertAlmostEqual(ratio(f, other, ref), case["ratio"], places=9)


class OwnRecordings(unittest.TestCase):
    NAME = "P01_d1_external_rotation_good.csv"

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name
        self.x = arm_set(10, 1.5, 1.2, np.random.default_rng(0))

    def problem(self, name=NAME, x=None, t=None):
        with self.assertRaises(ValueError) as caught:
            own.read(save(self.folder, name, self.x if x is None else x, t))
        return str(caught.exception)

    def test_reads_a_good_file(self):
        r = own.read(save(self.folder, self.NAME, self.x))
        self.assertEqual((r.person, r.day, r.exercise, r.kind), ("P01", 1, "external_rotation", "good"))
        self.assertEqual(r.x.shape, (len(self.x) + HZ, 6))
        self.assertAlmostEqual(r.rate, 50, delta=0.1)

    def test_another_rate_becomes_50_hz(self):
        t = np.arange(len(self.x)) / 52
        r = own.read(save(self.folder, self.NAME, self.x, t))
        self.assertAlmostEqual(len(r.x) / HZ, t[-1] - own.GET_READY, delta=0.05)

    def test_getting_ready_is_left_out_like_in_the_app(self):
        """Pressing the button and lowering the arm must not become part of the set."""
        x = np.concatenate([arm_set(1, 2.5, 1.0, np.random.default_rng(1)), np.tile([-1, 0, 0, 0, 0, 0], (HZ, 1)), self.x])
        r = own.read(save(self.folder, self.NAME, x, np.arange(len(x)) / HZ))
        self.assertEqual(r.x.shape, self.x.shape)
        self.assertEqual(own.count(r.x), 10)

    def test_a_reference_must_be_long_enough_to_compare_with(self):
        self.assertIn("10 s", self.problem("P01_d1_external_rotation_ref1.csv", x=self.x[:11 * HZ], t=np.arange(11 * HZ) / HZ))
        still = np.tile([0, 0, -1, 0, 0, 0], (20 * HZ, 1)) + np.random.default_rng(0).normal(0, 0.01, (20 * HZ, 6))
        self.assertIn("no reps", self.problem("P01_d1_external_rotation_ref1.csv", x=still, t=np.arange(20 * HZ) / HZ))

    def test_wrong_names_are_refused(self):
        for name in ("P1_d1_external_rotation_good.csv", "P01_d1_biceps_good.csv", "P01_d1_external_rotation_best.csv"):
            self.assertIn("name", self.problem(name))

    def test_wrong_columns_are_refused(self):
        p = Path(self.folder) / self.NAME
        p.write_text("time,x,y,z\n0,0,0,0\n")
        with self.assertRaisesRegex(ValueError, "columns"):
            own.read(p)

    def test_text_and_empty_files_are_refused(self):
        p = Path(self.folder) / self.NAME
        for body in ("", "0,0,0,0,0,0,x\n" * 300):
            p.write_text("t,ax,ay,az,wx,wy,wz\n" + body)
            with self.assertRaises(ValueError):
                own.read(p)

    def test_every_measurement_problem_is_named(self):
        n = len(self.x)
        t = np.arange(n) / HZ
        gap = np.where(np.arange(n) > 500, t + 0.5, t)
        back = t.copy()
        back[300] = back[298]
        self.assertIn("gap", self.problem(t=gap))
        self.assertIn("backwards", self.problem(t=back))
        self.assertIn("Hz", self.problem(t=t / 2))
        self.assertIn("short", self.problem(x=self.x[:100], t=t[:100]))
        in_ms2 = self.x * 9.81
        in_ms2[:, 3:] = self.x[:, 3:]
        self.assertIn("1 g", self.problem(x=in_ms2, t=t))

    def test_all_problems_are_reported_together(self):
        t = np.arange(len(self.x)) / HZ / 2
        t[500:] += 0.5
        said = self.problem(t=t)
        self.assertTrue("Hz" in said and "gap" in said, said)


def study(folder, people=5):
    """Made-up people who each move in their own way, in every set of the protocol."""
    for n in range(1, people + 1):
        rng = np.random.default_rng(n)
        for k, e in enumerate(own.V1):
            order = [(0, 1, 2, 3, 4, 5), OTHER, (1, 2, 0, 4, 5, 3)][k]
            angle, seconds = rng.uniform(1.2, 1.8), rng.uniform(1.0, 1.4)
            sets = {"ref1": (1, 1), "ref2": (1, 1), "ref3": (1, 1), "good": (1, 1), "short": (0.5, 1), "fast": (1, 0.5)}
            for day in (1, 2):
                for kind, (size, speed) in (sets | ({"form": (0.8, 0.8)} if day == 1 else {})).items():
                    a, s = angle * size * rng.normal(1, 0.03), seconds * speed * rng.normal(1, 0.03)
                    save(folder, f"P{n:02d}_d{day}_{e}_{kind}.csv", arm_set(10, a, s, rng, order))


class Study(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.temporary.cleanup)
        study(cls.temporary.name)
        cls.recordings, cls.refused = own.load(cls.temporary.name)

    def test_everything_is_read(self):
        self.assertEqual((len(self.recordings), self.refused), (5 * 3 * 13, []))

    def test_refused_files_do_not_stop_the_others(self):
        with tempfile.TemporaryDirectory() as folder:
            save(folder, "P01_d1_external_rotation_good.csv", arm_set(10, 1.5, 1.2, np.random.default_rng(0)))
            save(folder, "wrong.csv", arm_set(1, 1.5, 1.2, np.random.default_rng(0)))
            good, refused = own.load(folder)
            self.assertEqual((len(good), [p.name for p, _ in refused]), (1, ["wrong.csv"]))

    def test_references_come_from_day_1_and_tests_from_day_2(self):
        d = final.compare(self.recordings, sets=2)
        self.assertEqual(set(d.kind), {"good", "short", "fast", "form"})
        self.assertEqual(len(d), 5 * 3 * 4)

    def test_limits_are_set_without_the_test_people(self):
        limits = final.tune(self.recordings)
        changed = [r._replace(x=r.x * 3) if r.person not in final.TUNING else r for r in self.recordings]
        self.assertEqual(limits, final.tune(changed))

    def test_the_whole_report_runs_and_separates_clear_changes(self):
        limits = final.tune(self.recordings)
        d = final.judge(self.recordings, limits)
        self.assertFalse(set(d.p) & set(final.TUNING))
        chosen = d[(d.sets == limits["sets"]) & (d.kind != "form")]
        self.assertGreaterEqual(chosen[chosen.wrong == 1].distance.mean(), 0.8)    # the targets in the PRD
        self.assertLessEqual(chosen[chosen.wrong == 0].distance.mean(), 0.1)
        reps = final.short_reps(self.recordings, limits)
        self.assertGreater(reps[reps.kind == "short"].share.mean(), 0.9)
        with contextlib.redirect_stdout(io.StringIO()) as out:
            final.report(self.recordings, limits, net=False)
        self.assertRegex(out.getvalue(), r"M6: \d+ sets, caught \d+%.*\nM8: short reps marked \d+%")

    def without(self, drop):
        return [r for r in self.recordings if not drop(r)]

    def test_incomplete_data_is_explained_instead_of_crashing(self):
        cases = {"only day 1": lambda r: r.day == 2, "no right sets": lambda r: r.kind == "good",
                 "no short sets": lambda r: r.kind == "short", "nothing": lambda r: True}
        for name, drop in cases.items():
            with self.subTest(name), self.assertRaisesRegex(SystemExit, "P01 and P02"):
                final.tune(self.without(drop))

    def test_the_report_says_who_is_behind_the_result(self):
        limits = final.tune(self.recordings) | {"sets": 3}
        some = self.without(lambda r: (r.person == "P04" and r.day == 2) or (r.person == "P05" and r.kind == "ref3"))
        with contextlib.redirect_stdout(io.StringIO()) as out:
            final.report(some, limits, net=False)
        self.assertIn("1 person", out.getvalue())
        self.assertIn("left out: P04, P05", out.getvalue())
        with self.assertRaisesRegex(SystemExit, "day 2"):
            final.report(self.without(lambda r: r.day == 2 and r.person not in final.TUNING), limits, net=False)

    def test_missing_sets_are_listed(self):
        self.assertEqual(own.missing(self.recordings), [])
        some = self.without(lambda r: (r.person, r.day, r.exercise, r.kind) == ("P03", 2, "trapezius_row", "fast"))
        self.assertEqual(own.missing(some), ["P03_d2_trapezius_row_fast"])

    def test_results_need_a_committed_limit(self):
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaisesRegex(SystemExit, "commit"):
                final.locked(Path(folder) / "limits.json")


class Angle(unittest.TestCase):
    """Made-up arms whose real angle is known, with the forces of the movement and sensor noise."""

    def check(self, exercise, side, angles, crown=1, twist=0.0, hangs=False):
        x, real = arm(exercise, side, angles, np.random.default_rng(3), crown, twist, hangs)
        now, peaks = measure(x, exercise, side)
        self.assertEqual(len(peaks), len(angles))
        return now, real, peaks

    def test_every_exercise_side_and_crown(self):
        for exercise, angles in (("forward_elevation", (90, 60, 120)), ("external_rotation", (45, 30, 60)), ("trapezius_row", (25, 10, 30))):
            for side in "LR":
                for crown in (1, -1):
                    with self.subTest(exercise=exercise, side=side, crown=crown):
                        _, _, peaks = self.check(exercise, side, angles, crown)
                        np.testing.assert_allclose(peaks, angles, atol=5)

    def test_now_follows_the_arm(self):
        for exercise in ("forward_elevation", "trapezius_row"):
            now, real, _ = self.check(exercise, "R", (80, 80))
            self.assertLess(np.abs(now - real)[HZ:].max(), 10, exercise)      # largest before a row's first swing shows its axis

    def test_a_row_may_begin_with_a_hanging_arm(self):
        """Going to the front is then the first swing, so a rep is counted on the way to its end instead of back."""
        for side in "LR":
            for crown in (1, -1):
                _, _, peaks = self.check("trapezius_row", side, (25,) * 8, crown, hangs=True)
                np.testing.assert_allclose(peaks[1:], 25, atol=5)

    def test_a_short_rep_does_not_keep_the_angle_of_the_one_before(self):
        for exercise, angles in (("forward_elevation", (90, 30, 90)), ("trapezius_row", (25, -12, 25))):
            _, _, peaks = self.check(exercise, "R", angles)
            np.testing.assert_allclose(peaks, angles, atol=5)

    def test_an_arm_at_rest_shows_no_other_angle(self):
        for seed in range(40):
            x, real = arm("trapezius_row", "LR"[seed % 2], (25,), np.random.default_rng(seed), crown=(-1) ** (seed // 2))
            self.assertLess(measure(x, "trapezius_row", "LR"[seed % 2])[0][:HZ].max(), 10)

    def test_turning_the_forearm_does_not_raise_the_arm(self):
        _, _, peaks = self.check("forward_elevation", "R", (90, 90), twist=60)
        np.testing.assert_allclose(peaks, 90, atol=5)


if __name__ == "__main__":
    unittest.main()
