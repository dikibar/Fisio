# Latihan Bahu

**A shoulder exercise companion for Apple Watch and iPhone. It counts repetitions and compares each set with a set you recorded yourself, together with your physiotherapist.** No camera, no server, no account. "Latihan bahu" is Indonesian for shoulder exercises.

![iPhone and Apple Watch screens with sample data](docs/screens.png)

*Simulator screens with sample data.*

> **Status, December 2026.** The method was tested on two public datasets. The apps were tested in the simulator only. Nothing has been measured on a real Apple Watch or on people recorded for this project yet. This is a portfolio project, not a medical device, and it gives no medical advice.

## The question

People who exercise alone at home have nobody to tell them whether a movement still looks like the one they practised. A model trained on other people's "right" and "wrong" movements judges everybody by an average body.

This project asks something smaller: **does this set differ from *your own* example by more than your example differs from itself?** That needs one reference set from the person and no examples of wrong movements.

## How it works

| Step | Method | Code |
|---|---|---|
| Count reps while they happen | Turning speed around the main axis of the wrist, one sample at a time | [counter.py](ml/counter.py), [RepCounter.swift](app/LatihanBahu%20Watch%20App/Domain/RepCounter.swift) |
| Compare with the reference | Distance to the reference, divided by the variation inside the reference | [reference.py](ml/reference.py), [Comparator.swift](app/LatihanBahu%20Watch%20App/Domain/Comparator.swift) |
| Notice another exercise | The same distance, measured to the person's other references | [which.py](ml/which.py) |

There is no trained model in the app. A random forest and a small neural network were built for comparison; the final test decides whether either earns its place. Python is where the method is tested, and Swift has to give the same result on [made-up signals](ml/fixtures).

## Results on public data

Counting and comparing were tested on people who were not used to choose the settings. Two cautions: the counting method was improved after looking at failures in the same dataset, and the margin for noticing another exercise was chosen from the results in this table. The clean test is the one on our own recordings, which is still to come.

| Question | Result | Data | Command |
|---|---|---|---|
| Is the count at most 1 off? | **95.0%** of 120 sets, three app exercises | SPAR | `ml/counter.py` |
| Same, all seven exercises | 88.9% of 280 sets, below the 90% target | SPAR | `ml/counter.py` |
| Are changed movements noticed? | **72–87%** per exercise | PHYTMO | `ml/reference.py` |
| Are right movements flagged by mistake? | **3–9%** per exercise | PHYTMO | `ml/reference.py` |
| Is another exercise noticed? | 35%, without a needless question in 312 right sets | PHYTMO | `ml/which.py` |
| Can single short reps be judged? | **Not proven**: up to 22% of right sets flagged. The app hides this result. | PHYTMO | `ml/shortreps.py` |

### What went wrong, and why

| | |
|---|---|
| ![Signal with a setup movement](docs/failures/setup-movement.svg) | **Getting ready can hide reps.** One large movement at the start raised the bar, and 13 reps were counted instead of 19. The app therefore waits three seconds before it counts. |
| ![Signal whose label does not match](docs/failures/label-mismatch.svg) | **Labels can be wrong.** Every SPAR set is labelled as 20 reps. Two of the misses visibly hold about 15 and 25. |
| ![Small and large movements](docs/failures/small-movement.svg) | **Small movements are hard.** Squeezing turns the wrist far less than the other exercises, and 33 of 118 changed sets stayed below the limit. |

Drawn by `ml/failures.py`.

## Limits

- The people in both datasets followed a protocol. Results may differ for patients, and nothing here shows that the app improves recovery.
- In PHYTMO, the reference and the tested set come from the same collection. Change between days is not measured yet.
- False alarms are uneven: at the limit in the app, 10 of 30 people had at least one.
- The limit in the app (1.73) is provisional. [final.py](ml/final.py) replaces it after recording people on two different days. It refuses to show test results until the limits are committed.
- Sensor rate, vibration, battery, speed on the Watch, and delivery of sets between the devices still need a real Apple Watch.

## Run it

**Apps.** Xcode 27, watchOS 10 or later, iOS 17 or later. Open `app/LatihanBahu.xcodeproj` and choose the scheme `LatihanBahu` or `LatihanBahu Watch App`. The launch argument `-sampel today` opens one screen with sample data; other names are in the two `SampleScreens.swift` files.

**Python 3.11.**

```bash
uv venv --python 3.11 .venv && uv pip install --python .venv/bin/python -r ml/requirements.txt
```

The tests need no download. The result commands need the two datasets in `data/raw/`; see [data/README.md](data/README.md).

**Tests.** The first command runs Python, Watch and iPhone tests at the same time. The second adds the interface tests.

```bash
tools/test.sh
```

```bash
tools/test.sh ui
```

## Privacy

Motion data stays on the Watch, the iPhone, and the Mac used for the study. The apps contain no network code, which [check.sh](tools/check.sh) checks on every push. Recordings of participants are never committed.

## Sources and licences

- **SPAR**, Burns et al. (2018), GPL-3.0. Not included here. The counter settings were chosen on it, and two figures show signals from it.
- **PHYTMO**, García-de-Villa et al. (2022), CC BY 4.0. Not included here; one figure is based on it.
- **Anatomy pictures** made from BodyParts3D, © The Database Center for Life Science, CC BY 4.0.
- **Urbanist** typeface, SIL Open Font License 1.1.

No licence has been chosen for this repository yet, so all rights are reserved for now.

More detail, in Indonesian: [system design](arsitektur.md), [requirements](PRD.md), [tickets](tiket.md), [recording protocol](protokol_rekaman.md).
