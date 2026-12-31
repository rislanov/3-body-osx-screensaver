"""Export eight choreographies and the New Year scene for Pages."""
import csv
import hashlib
import json
import math
from pathlib import Path
import shutil
import struct

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "Sources/Core/Resources"
SITE = ROOT / "build/site"
SAMPLES = 12_288  # Orbit.count in Sources/Core/Orbit.swift
FEATURED = ("dragonfly", "chrysanthemum", "infinity", "star-knot",
            "heart", "blue-morpho", "north-star", "silk-road")


def build():
    entries = json.loads((DATA / "Orbits.json").read_text())
    index = {entry["id"]: i for i, entry in enumerate(entries)}
    size = SAMPLES * 8
    binary = DATA / "Orbits.bin"
    if len(index) != len(entries) or binary.stat().st_size != len(entries) * size:
        raise ValueError("Orbit catalogue and binary do not match")

    paths = bytearray()
    selected = []
    with binary.open("rb") as source:
        for slug in FEATURED:
            i = index[slug]
            entry = entries[i]
            source.seek(i * size)
            record = source.read(size)
            if hashlib.sha256(record).hexdigest() != entry["digest"]:
                raise ValueError(f"Invalid record for {slug}")
            if not all(math.isfinite(v) for pair in struct.iter_unpack("<ff", record) for v in pair):
                raise ValueError(f"Non-finite coordinate in {slug}")
            paths.extend(record)
            selected.append({k: entry[k] for k in ("id", "title", "period", "source")})

    # Publish only the player, the selected records and their license information.
    SITE.mkdir(parents=True, exist_ok=True)
    for name in ("index.html", "download.html", "style.css", "app.js", "orbits.js",
                 "cinematic.js", "new-year.js", "mark.svg", "social.png"):
        shutil.copyfile(ROOT / "web" / name, SITE / name)
    shutil.copyfile(ROOT / "Resources/Orbits.txt", SITE / "credits.txt")
    shutil.copyfile(ROOT / "LICENSE", SITE / "LICENSE.txt")
    name = "paths-" + hashlib.sha256(paths).hexdigest()[:12] + ".bin"
    (SITE / name).write_bytes(paths)
    (SITE / "orbits.json").write_text(json.dumps(
        {"file": name, "samples": SAMPLES, "orbits": selected}, indent=2, allow_nan=False) + "\n")
    # New Year is opt-in. Keep its three interleaved tracks out of the initial download.
    with (ROOT / "script/new_year.csv").open() as source:
        entry = next(csv.DictReader(source))
    tree = {"period": float(entry["period"]), "samples": 24_000}
    for key, source in (("tracks", DATA / "NewYear.bin"), ("mask", ROOT / "Resources/NewYear.png")):
        data = source.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        if key == "tracks" and (len(data) != tree["samples"] * 24 or
                                digest != "ab2bac086877e70e270ae9825668f16d52cf9a2e2f68ce1804d3ab9953cbf938"):
            raise ValueError("Invalid New Year tracks")
        tree[key] = f"new-year-{digest[:12]}{source.suffix}"
        (SITE / tree[key]).write_bytes(data)
    (SITE / "new-year.json").write_text(json.dumps(tree, indent=2, allow_nan=False) + "\n")
    print(f"{len(selected)} orbits · {len(paths) // 1024} KiB + on-demand New Year · {SITE}")


if __name__ == "__main__":
    build()
