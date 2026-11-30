#!/usr/bin/env python3
"""Generate isolated Arabic beginner tracing SVGs from SF Arabic glyphs."""

from pathlib import Path
import xml.sax.saxutils as xml

import numpy as np

from generate_bengali_tracing import (
    decompose,
    orient_and_sort,
    render_mask,
    skeleton_graph,
    svg_path,
)


LETTERS = list("ابتثجحخدذرزسشصضطظعغفقكلمنهوي")


def path_length(points: np.ndarray) -> float:
    return float(np.linalg.norm(np.diff(points, axis=0), axis=1).sum())


def main() -> None:
    output = Path("assets/tracing/arabic")
    output.mkdir(parents=True, exist_ok=True)
    font = "/System/Library/Fonts/SFArabic.ttf"
    for index, letter in enumerate(LETTERS, 1):
        paths = orient_and_sort(decompose(skeleton_graph(render_mask(letter, font))))
        if not paths:
            raise ValueError(f"No centre-line paths produced for {letter}")
        # The longest component is normally the body. Arabic horizontal body
        # strokes are taught right-to-left; dots remain later ordered strokes.
        paths.sort(key=path_length, reverse=True)
        for position, points in enumerate(paths):
            dx = abs(points[-1, 0] - points[0, 0])
            dy = abs(points[-1, 1] - points[0, 1])
            if dx > dy and points[0, 0] < points[-1, 0]:
                paths[position] = points[::-1]
        elements = []
        for order, points in enumerate(paths, 1):
            guides = "0,0.5" if len(points) > 3 else "0"
            elements.append(
                f'  <path id="stroke-{order}" data-order="{order}" '
                f'data-guides="{guides}" data-required="0.55" '
                f'd="{xml.escape(svg_path(points))}"/>'
            )
        source = (
            '<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" '
            f'data-letter="{xml.escape(letter)}" data-guide-width="52" data-trace-width="22">\n'
            + "\n".join(elements)
            + "\n</svg>\n"
        )
        (output / f"ar_{index:02d}.svg").write_text(source, encoding="utf-8")
    print(f"Generated {len(LETTERS)} Arabic tracing lessons in {output}")


if __name__ == "__main__":
    main()
