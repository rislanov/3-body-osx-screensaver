"""Bake the New Year orbit and its three light masks. Requires NumPy, SciPy and Pillow.

Source and license in Resources/Orbits.txt. Only needed to regenerate the assets.
"""

import csv
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

from make_orbits import integrate

ROOT = Path(__file__).resolve().parents[1]
COUNT = 24000


def tracks(row):
    samples = []

    def sample(end, step, coefficients, period):
        start = float((end - step) / period) * COUNT
        stop = min(COUNT, math.ceil(float(end / period) * COUNT))
        dt = (np.arange(len(samples), stop) - start) * float(period) / COUNT
        x, y, u, v = np.polynomial.polynomial.polyval(dt, np.array(coefficients[:4], float).T)
        a, b = x + 1j * y, u + 1j * v  # relative positions 1–2 and 2–3
        samples.extend(np.array([2 * a + b, b - a, -2 * b - a]).T / 3)

    error = integrate(row, sample)
    if error > 1e-10 or len(samples) != COUNT:
        raise ValueError(f"Invalid orbit: closure {error}, samples {len(samples)}")
    z = np.array(samples) * np.exp(1j * np.radians(float(row["display_angle"])))
    # Half a period after the highest flyby the stars mark the tree's three tips.
    z = np.roll(z, -(np.argmax(z.imag) // 3), axis=0)
    z -= 0.5j * (z.imag.min() + z.imag.max())
    return 540 + 580.5j + z.conj() * (1350 * 0.82 / np.ptp(z.imag))


def light_mask(path, body):
    # The upper and outer loops remain visible at lower intensity.
    t = np.arange(COUNT)
    weight = 0.022 + 0.978 / (1 + np.exp((abs(t - 12000) - 7700) / 250))
    if body != 1:
        u = t if body == 0 else COUNT - t
        side = 0.028 + 0.972 / (1 + np.exp((2250 - abs(u - 15500)) / 150))
        weight = (0.46 + 0.54 * weight) * side

    image = Image.new("L", (1080 * 6, 1350 * 6))
    draw = ImageDraw.Draw(image)
    p = np.append(path, path[0]) * 6
    # A faint loop must not erase a brighter branch at a crossing.
    for i in sorted(range(0, COUNT, 12), key=weight.__getitem__):
        part = p[i : i + 13]
        draw.line(list(zip(part.real, part.imag)), fill=int(255 * weight[i]), width=12, joint="curve")
    mask = np.asarray(image.resize((2160, 2700), Image.Resampling.LANCZOS), dtype="f")
    light = mask * 1.3
    for radius, strength in [(3, 1.26), (12, 1.5), (31, 1.6)]:
        light += gaussian_filter(mask, radius * 2) * strength
    # Dither the faint tails of the glow before quantizing the linear masks.
    noise = np.random.default_rng(body).random(mask.shape, dtype=np.float32)
    return np.clip(light / 2 + noise, 0, 255).astype("uint8")


if __name__ == "__main__":
    with (ROOT / "script/new_year.csv").open() as f:
        row = next(csv.DictReader(f))
    paths = tracks(row)
    masks = [light_mask(p, i) for i, p in enumerate(paths.T)]
    Image.fromarray(np.stack(masks, axis=2)).save(ROOT / "Resources/NewYear.png")
    # Interleave three (x, y) pairs per instant, starting on the reference frame.
    data = np.roll(paths, COUNT // 2, axis=0).astype("<c8")
    data.tofile(ROOT / "Sources/Core/Resources/NewYear.bin")
