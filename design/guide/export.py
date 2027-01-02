"""Puts the rendered frames into the app: asset catalog and the path of the hand.

    python3 design/guide/export.py <out of render.py>
"""
import json, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

rendered = Path(sys.argv[1])
design = Path(__file__).resolve().parents[2] / "app/Shared/Design"
catalog = design / "Guide.xcassets"
info = {"author": "xcode", "version": 1}


def add(png):
    name = f"{png.parent.name}{png.stem}"
    folder = catalog / f"{name}.imageset"
    folder.mkdir(parents=True)
    images = []
    # Xcode leaves HEIC out of a Watch catalog without a warning.
    for idiom, width, kind in ("universal", 900, "heic"), ("watch", 400, "png"):
        file = f"{name}-{idiom}.{kind}"
        subprocess.run(["sips", "-s", "format", kind, *(["-s", "formatOptions", "70"] if kind == "heic" else []), "--resampleWidth", str(width), str(png),
                        "--out", str(folder / file)], check=True, capture_output=True)
        images.append({"filename": file, "idiom": idiom})
    (folder / "Contents.json").write_text(json.dumps({"images": images, "info": info}, indent=2))


paths = {file.stem: json.loads(file.read_text()) for file in sorted(rendered.glob("*.json"))}
frames = [png for name in paths for png in sorted((rendered / name).glob("*.png"))]
assert len(paths) == 3 and len(frames) == sum(map(len, paths.values())), "render all frames of the three exercises first"
if catalog.exists():
    shutil.rmtree(catalog)
catalog.mkdir()
(catalog / "Contents.json").write_text(json.dumps({"info": info}, indent=2))
with ThreadPoolExecutor(6) as pool:
    list(pool.map(add, frames))

lines = ["import CoreGraphics", "", "/// Where the shoulder, the elbow and the hand are in each frame, from 0 to 1. Written by design/guide/export.py.",
         "nonisolated enum GuidePoints {"]
for name, places in paths.items():
    lines.append(f"    static let {name}: [(shoulder: CGPoint, elbow: CGPoint, hand: CGPoint)] = [")
    for joints in places:
        lines.append("        (" + ", ".join(f"CGPoint(x: {x}, y: {y})" for x, y in joints) + "),")
    lines.append("    ]")
lines.append("}")
(design / "GuidePoints.swift").write_text("\n".join(lines) + "\n")
