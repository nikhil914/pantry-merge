#!/usr/bin/env python3
"""Cuts a 2x2 sheet with a flat key colour into four transparent 256x256 sprites.

Usage: tools/cut_sheet.py art/sheets/sheet_1.png wheat,flour,dough,bun art/items [preview.png]
Put ~ after a name for glass and other foods with a pale, cool outline: jam_jar~,berry_tart,...
Works with a magenta or a blue key colour. Needs Pillow and numpy.
Prints a line per sprite: size, empty margin in the sheet, and pixels that still show the key colour.
"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIDE = 256
FILL = 240
PREVIEW = [("#2f7d3e", "order"), ("#fffaf2", "book"), ("#e9d4b2", "cell"), ("#2b231d", "dark")]


def key_strength(a: np.ndarray, blue: bool) -> np.ndarray:
    if blue:
        return a[..., 2] - np.maximum(a[..., 0], a[..., 1])
    return np.minimum(a[..., 0], a[..., 2]) - a[..., 1]


def grow(col: np.ndarray, known: np.ndarray, steps: int) -> np.ndarray:
    """Spreads the colour of known pixels into their unknown neighbours."""
    col = np.where(known[..., None], col, 0.0)
    known = known.copy()
    for _ in range(steps):
        total = np.zeros_like(col)
        count = np.zeros(known.shape, np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                total += np.roll(col, (dy, dx), (0, 1))
                count += np.roll(known, (dy, dx), (0, 1))
        new = ~known & (count > 0)
        col[new] = total[new] / count[new][:, None]
        known |= new
    return col


def cut(quarter: Image.Image, key: np.ndarray, blue: bool, glassy: bool) -> tuple[Image.Image, tuple]:
    a = np.asarray(quarter).astype(np.float32)
    m = key_strength(a, blue)
    full = float(key_strength(key[None, None, :], blue)[0, 0])
    alpha = 1.0 - np.clip((m - 6.0) / (full - 24.0), 0.0, 1.0)
    # Only pixels close to real background may turn see-through, so pink and blue details stay solid.
    ground = Image.fromarray(((alpha < 0.65) * 255).astype(np.uint8))
    near = np.asarray(ground.filter(ImageFilter.MaxFilter(11))) > 0
    alpha = np.where(near, alpha, 1.0)
    # Edge pixels carry the key colour, so they take their colour from the clean outline beside them.
    clean = ~near | ((alpha > 0.985) & (m < -22.0))
    rgb = grow(a, clean, 24)
    if glassy:
        # Glass and milk have pale, cool outlines: take the key colour out of each edge pixel instead.
        part = np.clip(alpha, 0.25, 1.0)[..., None]
        rgb = np.clip((a - (1.0 - part) * key) / part, 0, 255)
        spill = np.maximum(key_strength(rgb, blue) - (12.0 if blue else -4.0), 0.0) * near
        rgb[..., 2] -= spill
        if not blue:
            rgb[..., 0] -= spill
        rgb = grow(rgb, ~near | (alpha > 0.5), 24)
    elif not blue:
        # Strands thinner than the blur of their edges have no clean pixels: pull their pink back to straw.
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        pink = near & (r > 1.2 * g) & (b > 0.6 * g)
        rgb[..., 1] = np.where(pink, np.maximum(g, 0.7 * r), g)
        rgb[..., 2] = np.where(pink, np.minimum(b, 0.6 * rgb[..., 1]), b)
    alpha = np.clip((alpha - 0.12) / 0.88, 0.0, 1.0)
    box = Image.fromarray(((alpha > 0.06) * 255).astype(np.uint8)).getbbox()
    k = FILL / max(box[2] - box[0], box[3] - box[1])
    size = (round((box[2] - box[0]) * k), round((box[3] - box[1]) * k))
    # Resized with alpha multiplied in, which keeps halos out of the edges.
    layers = [rgb[..., c] * alpha for c in range(3)] + [alpha * 255.0]
    p = np.dstack([np.asarray(Image.fromarray(l.astype(np.float32)).crop(box).resize(size, Image.LANCZOS)) for l in layers])
    al = np.clip(p[..., 3:], 0, 255)
    p = np.dstack([np.clip(p[..., :3] * 255.0 / np.maximum(al, 1.0), 0, 255), al]).round().astype(np.uint8)
    out = Image.new("RGBA", (SIDE, SIDE), (0, 0, 0, 0))
    out.paste(Image.fromarray(p), ((SIDE - size[0]) // 2, (SIDE - size[1]) // 2))
    return out, box


def main() -> None:
    sheet = Image.open(sys.argv[1]).convert("RGB")
    names = sys.argv[2].split(",")
    half = sheet.width // 2
    key = np.median(np.asarray(sheet)[:16].reshape(-1, 3), axis=0).astype(np.float32)
    blue = bool(key[0] < 128)
    sprites = []
    for i, name in enumerate(names):
        x, y = i % 2 * half, i // 2 * half
        glassy = name.endswith("~")
        name = name.rstrip("~")
        sprite, box = cut(sheet.crop((x, y, x + half, y + half)), key, blue, glassy)
        sprite.save(f"{sys.argv[3]}/{name}.png")
        q = np.asarray(sprite).astype(np.float32)
        left = int(((q[..., 3] > 40) & (key_strength(q, blue) > 40)).sum())
        margin = min(box[0], box[1], half - box[2], half - box[3])
        print(f"{name}: {box[2] - box[0]}x{box[3] - box[1]}, margin {margin}, key colour left {left} px")
        sprites.append(sprite)
    if len(sys.argv) > 4:
        sizes = [150, 100, 64, 40]
        page = Image.new("RGB", (sum(sizes) * 4 + 100, 170 * len(PREVIEW)))
        draw = ImageDraw.Draw(page)
        for row, (ground, _) in enumerate(PREVIEW):
            draw.rectangle((0, row * 170, page.width, row * 170 + 170), fill=ground)
            x = 10
            for s in sizes:
                for sprite in sprites:
                    small = sprite.resize((s, s), Image.LANCZOS)
                    page.paste(small, (x, row * 170 + 85 - s // 2), small)
                    x += s + 5
        page.save(sys.argv[4])


if __name__ == "__main__":
    main()
