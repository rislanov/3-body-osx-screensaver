#!/usr/bin/env python3
"""Regenerate all 150 closed curves offline with Python 3. See Resources/Orbits.txt.

Taylor solver adapted from data/check_orbit.py in
https://github.com/suvakov/three-body-catalogue/tree/f1b85b8883e3b884a1753710277eda0fcc652ab0
Copyright (c) 2026 Milovan Šuvakov. MIT License.

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
"""

import csv
import hashlib
import json
import math
from concurrent.futures import ProcessPoolExecutor
import struct
from decimal import Decimal as D, getcontext
from operator import mul
from pathlib import Path

COUNT = 12288


def integrate(o, sample):
    digits = int(o["digits"]) + 12
    getcontext().prec = digits
    order = math.ceil(digits * math.log(10) / 2) + 2
    T = D(o["period"])
    x1, x2, vx1, vy1, vx2, vy2 = (
        D(o[k]) for k in ("x1", "x2", "vx1", "vy1", "vx2", "vy2")
    )
    x3, vx3, vy3 = -x1 - x2, -vx1 - vx2, -vy1 - vy2
    # the sides of the triangle a = 1 - 2, b = 2 - 3, c = 3 - 1 and their velocities; the centre of mass stays at rest
    start = [x1 - x2, D(0), x2 - x3, D(0), vx1 - vx2, vy1 - vy2, vx2 - vx3, vy2 - vy3]
    s, t = start, D(0)
    F = D(-3) / 2
    inv = [D(0)] + [1 / D(k) for k in range(1, order + 3)]
    while t < T:
        X = [
            [s[0], s[4]],
            [s[1], s[5]],
            [s[2], s[6]],
            [s[3], s[7]],
            [-s[0] - s[2], -s[4] - s[6]],
            [-s[1] - s[3], -s[5] - s[7]],
        ]  # coefficients of ax ay bx by cx cy
        R, Q = [[], [], []], [[], [], []]  # r^2 and r^-3 of the three sides
        for n in range(order):
            f = []
            for i in range(3):
                x, y, r, q = X[2 * i], X[2 * i + 1], R[i], Q[i]
                r.append(
                    sum(map(mul, x[: n + 1], x[n::-1]))
                    + sum(map(mul, y[: n + 1], y[n::-1]))
                )
                q.append(
                    1 / (r[0] * r[0].sqrt())
                    if n == 0
                    else sum(
                        (F * k - (n - k)) * r[k] * q[n - k] for k in range(1, n + 1)
                    )
                    * inv[n]
                    / r[0]
                )
                f += [
                    sum(map(mul, x[: n + 1], q[::-1])),
                    sum(map(mul, y[: n + 1], q[::-1])),
                ]
            w = inv[n + 1] * inv[n + 2]
            W = (f[0] + f[2] + f[4], f[1] + f[3] + f[5])
            for k in range(4):
                X[k].append((W[k % 2] - 3 * f[k]) * w)
            X[4].append(-X[0][-1] - X[2][-1])
            X[5].append(-X[1][-1] - X[3][-1])
        big = lambda n: max(abs(x[n]) for x in X)
        size = max(big(0), D(1))
        h = min(
            (size / big(n)) ** (D(1) / n) for n in (order, order + 1) if big(n)
        ) / D("7.4")
        h = min(h, T - t)
        t += h
        sample(t, h, X, T)
        s = [None] * 8
        for k in range(4):
            p = v = D(0)
            for n in range(order + 1, 0, -1):
                p = p * h + X[k][n]
                v = v * h + n * X[k][n]
            s[k], s[4 + k] = p * h + X[k][0], v
    return float(max(abs(a - b) for a, b in zip(s, start)))


def generate(row):
    angle = math.radians(float(row["display_angle"]) + int(row["turn"]))
    rotation = complex(math.cos(angle), math.sin(angle))
    samples = []
    resolution = 2 * COUNT

    def sample(end, h, coefficients, period):
        # Evaluate body 1 about the barycentre, (2 * side12 + side23) / 3.
        # Convert only the local polynomial to double. Keep the solver in Decimal.
        sides = [[float(c) for c in v] for v in coefficients[:4]]
        while len(samples) < resolution and period * len(samples) / resolution < end:
            dt = float(period * len(samples) / resolution - end + h)
            values = []
            for series in sides:
                value = 0.0
                for c in reversed(series):
                    value = value * dt + c
                values.append(value)
            ax, ay, bx, by = values
            samples.append(rotation * (2 * complex(ax, ay) + complex(bx, by)) / 3)

    error = integrate(row, sample)
    track = samples[::2]
    if row["choreography"] != "full" or error > 1e-10 or len(track) != COUNT:
        raise ValueError(f"{row['id']}: closure error {error}, {len(track)} samples")
    # Check the shared path against all three catalogue starting positions.
    x1, x2 = float(row["x1"]), float(row["x2"])
    start = [x1, x2, -x1 - x2]
    if (
        min(
            max(
                abs(track[j * COUNT // 3] - start[sign * j] * rotation)
                for j in range(3)
            )
            for sign in (1, -1)
        )
        > 1e-9
    ):
        raise ValueError(f"{row['id']}: wrong phase offsets")
    data = b"".join(struct.pack("<ff", z.real, z.imag) for z in track)
    entry = dict(
        id=row["title"].lower().replace(" ", "-"),
        title=row["title"],
        source=row["id"],
        period=float(row["period"]),
        digest=hashlib.sha256(data).hexdigest(),
    )
    # Compare the actual Float32 playback curve to independently sampled midpoints.
    points = [complex(x, y) for x, y in struct.iter_unpack("<ff", data)]
    mid_error = max(
        abs(
            (
                9 * (points[i] + points[(i + 1) % COUNT])
                - points[i - 1]
                - points[(i + 2) % COUNT]
            )
            / 16
            - samples[2 * i + 1]
        )
        for i in range(COUNT)
    )
    if mid_error > 0.001:
        raise ValueError(f"{row['id']}: interpolation error {mid_error}")
    print(row["title"], error, mid_error, flush=True)
    return entry, data


if __name__ == "__main__":
    folder = Path(__file__).resolve().parent
    with (folder / "orbits.csv").open(encoding="utf8") as f:
        rows = list(csv.DictReader(f))
    if len(rows) != 150 or any(len({r[k] for r in rows}) != 150 for k in ("id", "title")):
        raise ValueError("Expected 150 distinct choreographies")
    with ProcessPoolExecutor(max_workers=6) as pool:
        entries, data = zip(*pool.map(generate, rows))
    output = folder.parent / "Sources/Core/Resources"
    output.mkdir(exist_ok=True)
    (output / "Orbits.bin").write_bytes(b"".join(data))
    (output / "Orbits.json").write_text(json.dumps(entries, indent=2) + "\n")
