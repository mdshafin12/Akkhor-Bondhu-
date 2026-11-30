#!/usr/bin/env python3
"""Generate deterministic single-line Bengali tracing SVGs from a real glyph.

The glyph is rasterized at high resolution, reduced to its medial axis, and
converted to ordered, smooth SVG centerlines.  The app paints the grey guide
and orange demonstration from these exact same paths.
"""

from __future__ import annotations

import argparse
from pathlib import Path
import xml.sax.saxutils as xml

import networkx as nx
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from skimage.morphology import skeletonize
from skimage.measure import approximate_polygon


LETTERS = list("অআইঈউঊঋএঐওঔকখগঘঙচছজঝঞটঠডঢণতথদধনপফবভমযরলশষসহড়ঢ়য়ৎংঃঁ")


def render_mask(letter: str, font_path: str) -> np.ndarray:
    font = ImageFont.truetype(font_path, 760)
    scratch = Image.new("L", (1300, 1300), 0)
    draw = ImageDraw.Draw(scratch)
    box = draw.textbbox((0, 0), letter, font=font, stroke_width=0)
    width, height = box[2] - box[0], box[3] - box[1]
    draw.text(((1300 - width) / 2 - box[0], (1300 - height) / 2 - box[1]),
              letter, font=font, fill=255)
    bounds = scratch.getbbox()
    if not bounds:
        raise ValueError(f"Font has no glyph for {letter}")
    crop = scratch.crop(bounds)
    scale = min(780 / crop.width, 780 / crop.height)
    crop = crop.resize((max(1, round(crop.width * scale)),
                        max(1, round(crop.height * scale))), Image.Resampling.LANCZOS)
    canvas = Image.new("L", (1000, 1000), 0)
    canvas.paste(crop, ((1000 - crop.width) // 2, (1000 - crop.height) // 2))
    return np.asarray(canvas) > 96


def skeleton_graph(mask: np.ndarray) -> nx.Graph:
    pixels = np.argwhere(skeletonize(mask))
    points = {tuple(p) for p in pixels}
    graph = nx.Graph()
    graph.add_nodes_from(points)
    for y, x in points:
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if not (dx or dy):
                    continue
                other = (y + dy, x + dx)
                if other in points:
                    graph.add_edge((y, x), other,
                                   weight=1.414 if dx and dy else 1.0)
    return graph


def decompose(graph: nx.Graph) -> list[list[tuple[int, int]]]:
    paths: list[list[tuple[int, int]]] = []
    for nodes in nx.connected_components(graph):
        sub = graph.subgraph(nodes)
        keys = {n for n in sub if sub.degree(n) != 2}
        if not keys:
            keys = {min(nodes)}
        visited: set[frozenset[tuple[int, int]]] = set()
        for start in sorted(keys):
            for first in sub.neighbors(start):
                edge = frozenset((start, first))
                if edge in visited:
                    continue
                visited.add(edge)
                path = [start, first]
                previous, current = start, first
                while current not in keys:
                    candidates = [n for n in sub.neighbors(current) if n != previous]
                    if not candidates:
                        break
                    nxt = candidates[0]
                    next_edge = frozenset((current, nxt))
                    if next_edge in visited:
                        break
                    visited.add(next_edge)
                    path.append(nxt)
                    previous, current = current, nxt
                if len(path) >= 16:
                    paths.append(path)
    return paths


def orient_and_sort(paths: list[list[tuple[int, int]]]) -> list[np.ndarray]:
    simplified: list[np.ndarray] = []
    for raw in paths:
        points = approximate_polygon(np.asarray(raw, dtype=float), tolerance=3.2)
        if len(points) < 2:
            continue
        # SVG points are x,y; default handwriting direction is top-to-bottom,
        # while the Bengali headline is written left-to-right.
        points = points[:, [1, 0]]
        dx, dy = abs(points[-1, 0] - points[0, 0]), abs(points[-1, 1] - points[0, 1])
        if (dx > dy * 1.8 and points[0, 0] > points[-1, 0]) or (
                dx <= dy * 1.8 and points[0, 1] > points[-1, 1]):
            points = points[::-1]
        simplified.append(points)
    # Join graph fragments that are the same visual stroke on opposite sides
    # of a skeleton junction. This keeps junction topology without presenting
    # children with artificial micro-strokes.
    changed = True
    while changed:
        changed = False
        for i in range(len(simplified)):
            if changed:
                break
            for j in range(len(simplified)):
                if i == j:
                    continue
                a, b = simplified[i], simplified[j]
                if np.linalg.norm(a[-1] - b[0]) > 12:
                    continue
                va = a[-1] - a[max(0, len(a) - 2)]
                vb = b[min(1, len(b) - 1)] - b[0]
                denominator = np.linalg.norm(va) * np.linalg.norm(vb)
                if denominator and float(np.dot(va, vb) / denominator) > .72:
                    simplified[i] = np.vstack((a, b[1:]))
                    simplified.pop(j)
                    changed = True
                    break
    simplified.sort(key=lambda p: (
        0 if abs(p[-1, 0] - p[0, 0]) > abs(p[-1, 1] - p[0, 1]) * 2
             and np.mean(p[:, 1]) < 420 else 1,
        float(np.min(p[:, 1])), float(np.min(p[:, 0]))))
    return simplified


def svg_path(points: np.ndarray) -> str:
    if len(points) == 2:
        return f"M {points[0,0]:.1f} {points[0,1]:.1f} L {points[1,0]:.1f} {points[1,1]:.1f}"
    result = [f"M {points[0,0]:.1f} {points[0,1]:.1f}"]
    for index in range(len(points) - 1):
        p0 = points[max(0, index - 1)]
        p1 = points[index]
        p2 = points[index + 1]
        p3 = points[min(len(points) - 1, index + 2)]
        c1 = p1 + (p2 - p0) / 6
        c2 = p2 - (p3 - p1) / 6
        result.append(
            f"C {c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} {p2[0]:.1f} {p2[1]:.1f}")
    return " ".join(result)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--font", required=True)
    parser.add_argument("--output", default="assets/tracing/bangla")
    args = parser.parse_args()
    output = Path(args.output)
    output.mkdir(parents=True, exist_ok=True)
    for index, letter in enumerate(LETTERS, 1):
        paths = orient_and_sort(decompose(skeleton_graph(render_mask(letter, args.font))))
        if not paths:
            raise ValueError(f"No centerline paths produced for {letter}")
        elements = []
        for order, points in enumerate(paths, 1):
            guide_fractions = "0,0.5" if len(points) > 3 else "0"
            elements.append(
                f'  <path id="stroke-{order}" data-order="{order}" '
                f'data-guides="{guide_fractions}" data-required="0.72" '
                f'd="{xml.escape(svg_path(points))}"/>')
        svg = (
            '<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" '
            f'data-letter="{xml.escape(letter)}" data-guide-width="52" data-trace-width="22">\n'
            ' <g id="strokes" fill="none" stroke="#b0bec5" stroke-width="52" '
            'stroke-linecap="round" stroke-linejoin="round">\n'
            + "\n".join(elements)
            + "\n </g>\n</svg>\n")
        (output / f"bn_{index:02d}.svg").write_text(svg, encoding="utf-8")
    print(f"Generated {len(LETTERS)} SVG tracing lessons in {output}")


if __name__ == "__main__":
    main()
