#!/usr/bin/env python3
"""Generate Lumen's 1024x1024 app icon without any image library.

Design: diagonal indigo -> violet gradient with a soft radial highlight and a
centered four point "sparkle" (astroid) mark plus two small satellites.
Everything is computed per pixel (2x2 supersampled) and written as a plain
RGB PNG using only the standard library.
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

SIZE = 1024
SS = 2  # supersampling factor per axis

TOP_LEFT = (0x3B, 0x4F, 0xE0)     # indigo
BOTTOM_RIGHT = (0x8A, 0x5B, 0xFF)  # violet
HIGHLIGHT = (0x8F, 0xA2, 0xFF)     # soft glow tint


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def mix(c1, c2, t: float):
    return tuple(lerp(c1[i], c2[i], t) for i in range(3))


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def star_coverage(dx: float, dy: float, radius: float, power: float) -> float:
    """Astroid-ish four point star: 1 inside, 0 outside, soft edge."""
    if radius <= 0:
        return 0.0
    u = abs(dx) / radius
    v = abs(dy) / radius
    if u >= 1.0 or v >= 1.0:
        return 0.0
    # implicit surface: u^p + v^p = 1
    value = u**power + v**power
    return 1.0 - smoothstep(0.86, 1.0, value) if value < 1.0 else 0.0


def bg_color(x: float, y: float):
    # 135 degree diagonal gradient
    t = (x + y) / (2.0 * SIZE)
    color = mix(TOP_LEFT, BOTTOM_RIGHT, smoothstep(0.05, 0.95, t))
    # soft highlight behind the mark
    cx, cy = SIZE * 0.46, SIZE * 0.40
    d = math.hypot(x - cx, y - cy) / (SIZE * 0.75)
    glow = math.exp(-(d * d) * 2.4) * 0.55
    return mix(color, HIGHLIGHT, glow * 0.35)


def render(x: float, y: float):
    r, g, b = bg_color(x, y)

    cx, cy = SIZE * 0.5, SIZE * 0.48
    main_r = SIZE * 0.30
    small_r = SIZE * 0.13
    tiny_r = SIZE * 0.075

    marks = [
        (cx, cy, main_r, 0.62, 1.0),
        (cx + SIZE * 0.235, cy + SIZE * 0.225, small_r, 0.62, 0.95),
        (cx + SIZE * 0.19, cy - SIZE * 0.26, tiny_r, 0.62, 0.8),
    ]

    for mx, my, radius, power, alpha_scale in marks:
        dx, dy = x - mx, y - my
        # soft halo
        dist = math.hypot(dx, dy) / (radius * 1.9)
        halo = math.exp(-(dist * dist) * 1.6) * 0.22 * alpha_scale
        if halo > 0:
            r = lerp(r, 255, halo)
            g = lerp(g, 255, halo)
            b = lerp(b, 255, halo)

        cov = star_coverage(dx, dy, radius, power) * alpha_scale
        if cov > 0:
            r = lerp(r, 255, cov)
            g = lerp(g, 253, cov)
            b = lerp(b, 252, cov)

    return (r, g, b)


def main() -> None:
    raw = bytearray()
    inv = 1.0 / (SS * SS)
    for py in range(SIZE):
        raw.append(0)  # filter type: none
        for px in range(SIZE):
            acc_r = acc_g = acc_b = 0.0
            for sy in range(SS):
                for sx in range(SS):
                    x = px + (sx + 0.5) / SS
                    y = py + (sy + 0.5) / SS
                    r, g, b = render(x, y)
                    acc_r += r
                    acc_g += g
                    acc_b += b
            raw.extend((
                max(0, min(255, int(acc_r * inv + 0.5))),
                max(0, min(255, int(acc_g * inv + 0.5))),
                max(0, min(255, int(acc_b * inv + 0.5))),
            ))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    png = bytearray(b"\x89PNG\r\n\x1a\n")
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")

    out = Path("Lumen/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(png)
    print(f"wrote {out} ({len(png) / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
