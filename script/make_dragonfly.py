#!/usr/bin/env python3
"""Regenerate the closed curve offline with Python 3. See Resources/Dragonfly.txt.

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
import math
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


def generate():
    folder = Path(__file__).resolve().parent
    with (folder / "dragonfly.csv").open(encoding="utf8") as f:
        row = next(csv.DictReader(f))
    angle = math.radians(float(row["display_angle"]))
    rotation = complex(math.cos(angle), math.sin(angle))
    track = []

    def sample(end, h, coefficients, period):
        # Evaluate body 1 about the barycentre, (2 * side12 + side23) / 3.
        # Convert only the local polynomial to double. Keep the solver in Decimal.
        sides = [[float(c) for c in v] for v in coefficients[:4]]
        while len(track) < COUNT and period * len(track) / COUNT < end:
            dt = float(period * len(track) / COUNT - end + h)
            values = []
            for series in sides:
                value = 0.0
                for c in reversed(series):
                    value = value * dt + c
                values.append(value)
            ax, ay, bx, by = values
            track.append(rotation * (2 * complex(ax, ay) + complex(bx, by)) / 3)

    error = integrate(row, sample)
    if error > 1e-20 or len(track) != COUNT:
        raise ValueError(f"Orbit did not close: {error}, {len(track)} samples")
    data = b"".join(struct.pack("<ff", z.real, z.imag) for z in track)
    path = folder.parent / "Sources/Core/Resources/Dragonfly.bin"
    path.write_bytes(data)
    print(f"{path}: {len(data)} bytes, closure error {error:.3g}")


if __name__ == "__main__":
    generate()
