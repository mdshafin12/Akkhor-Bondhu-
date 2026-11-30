#!/usr/bin/env python3
"""Create padded RGBA lesson cutouts from the original offline catalog art.

The border-connected background is removed instead of deleting every light
pixel. This preserves white details such as eyes, feathers, glass and stripes.
"""

from __future__ import annotations

import re
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage


ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "lib/content_catalog.dart"
OUTPUT = ROOT / "assets/images/transparent"
CANVAS = 768
SUBJECT_FRACTION = 0.72


def catalog_paths() -> dict[str, Path]:
    text = CATALOG.read_text(encoding="utf-8")
    entries = re.findall(
        r"ObjectEntry\(\s*'([^']+)'\s*,\s*'[^']+'\s*,\s*'([^']+\.png)'",
        text,
        flags=re.DOTALL,
    )
    return {item_id: ROOT / asset for item_id, asset in entries}


def lesson_ids() -> list[str]:
    text = CATALOG.read_text(encoding="utf-8")
    block = re.search(
        r"const lessonTransparentImageIds = <String>\{(.*?)\};",
        text,
        flags=re.DOTALL,
    )
    if block is None:
        raise RuntimeError("lessonTransparentImageIds was not found")
    return re.findall(r"'([^']+)'", block.group(1))


def extract(source: Path, destination: Path) -> None:
    rgb = np.asarray(Image.open(source).convert("RGB"), dtype=np.float32)
    height, width, _ = rgb.shape
    border = np.concatenate(
        [rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]], axis=0
    )
    background = np.median(border, axis=0)
    distance = np.linalg.norm(rgb - background, axis=2)

    # Only background-like pixels connected to an outer edge are removable.
    candidate = distance < 58
    seeds = np.zeros((height, width), dtype=bool)
    seeds[0] = candidate[0]
    seeds[-1] = candidate[-1]
    seeds[:, 0] = candidate[:, 0]
    seeds[:, -1] = candidate[:, -1]
    connected_background = ndimage.binary_propagation(
        seeds, mask=candidate
    )
    foreground = ~connected_background

    # Discard isolated compression speckles and keep meaningful components.
    labels, count = ndimage.label(foreground)
    if count:
        sizes = np.bincount(labels.ravel())
        keep = sizes >= max(24, int(height * width * 0.00004))
        keep[0] = False
        foreground = keep[labels]

    # Two-pixel antialiased edge, while retaining a fully opaque subject core.
    inner_distance = ndimage.distance_transform_edt(foreground)
    alpha = np.clip(inner_distance / 2.0, 0, 1)
    visible = alpha > 0.03
    ys, xs = np.where(visible)
    if not len(xs):
        raise RuntimeError(f"No foreground found in {source}")

    left, right = xs.min(), xs.max() + 1
    top, bottom = ys.min(), ys.max() + 1
    rgba = np.dstack([rgb.astype(np.uint8), (alpha * 255).astype(np.uint8)])
    cutout = Image.fromarray(rgba[top:bottom, left:right], mode="RGBA")

    max_subject = int(CANVAS * SUBJECT_FRACTION)
    scale = min(max_subject / cutout.width, max_subject / cutout.height)
    resized = cutout.resize(
        (max(1, round(cutout.width * scale)), max(1, round(cutout.height * scale))),
        Image.Resampling.LANCZOS,
    )
    canvas = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    x = (CANVAS - resized.width) // 2
    y = (CANVAS - resized.height) // 2
    canvas.alpha_composite(resized, (x, y))
    destination.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(destination, optimize=True)


def main() -> None:
    paths = catalog_paths()
    ids = lesson_ids()
    missing = sorted(set(ids) - paths.keys())
    if missing:
        raise RuntimeError(f"Catalog paths missing for: {', '.join(missing)}")
    for item_id in ids:
        source = paths[item_id]
        destination = OUTPUT / f"{item_id}.png"
        if destination.exists():
            continue
        if not source.exists():
            raise FileNotFoundError(source)
        extract(source, destination)
    print(f"Created {len(ids)} transparent lesson assets in {OUTPUT}")


if __name__ == "__main__":
    main()
