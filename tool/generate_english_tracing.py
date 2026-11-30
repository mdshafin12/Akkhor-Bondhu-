#!/usr/bin/env python3
"""Generate deterministic beginner uppercase handwriting centre-lines."""

from pathlib import Path
import xml.sax.saxutils as xml


LETTERS = {
    "A": ["M 180 850 L 500 140", "M 500 140 L 820 850", "M 300 590 L 700 590"],
    "B": ["M 230 140 L 230 850", "M 230 140 C 700 110 770 450 230 490", "M 230 490 C 790 450 790 860 230 850"],
    "C": ["M 790 250 C 650 90 250 120 190 480 C 130 830 570 950 800 730"],
    "D": ["M 220 140 L 220 850", "M 220 140 C 850 100 850 890 220 850"],
    "E": ["M 760 140 L 220 140 L 220 850 L 760 850", "M 220 490 L 650 490"],
    "F": ["M 760 140 L 220 140 L 220 850", "M 220 490 L 650 490"],
    "G": ["M 790 260 C 640 80 220 140 180 500 C 150 840 570 940 810 700 L 810 520 L 570 520"],
    "H": ["M 220 140 L 220 850", "M 780 140 L 780 850", "M 220 490 L 780 490"],
    "I": ["M 300 140 L 700 140", "M 500 140 L 500 850", "M 300 850 L 700 850"],
    "J": ["M 280 140 L 780 140", "M 650 140 L 650 700 C 650 930 250 930 210 690"],
    "K": ["M 220 140 L 220 850", "M 780 140 L 220 530", "M 430 380 L 800 850"],
    "L": ["M 240 140 L 240 850 L 780 850"],
    "M": ["M 150 850 L 150 140 L 500 560 L 850 140 L 850 850"],
    "N": ["M 180 850 L 180 140 L 820 850 L 820 140"],
    "O": ["M 500 120 C 100 120 100 880 500 880 C 900 880 900 120 500 120"],
    "P": ["M 220 850 L 220 140", "M 220 140 C 780 80 800 540 220 520"],
    "Q": ["M 500 120 C 100 120 100 850 500 850 C 900 850 900 120 500 120", "M 580 670 L 840 900"],
    "R": ["M 220 850 L 220 140", "M 220 140 C 780 80 800 520 220 500", "M 470 500 L 820 850"],
    "S": ["M 790 250 C 650 80 220 120 210 390 C 200 620 780 430 790 680 C 800 930 330 950 180 760"],
    "T": ["M 160 140 L 840 140", "M 500 140 L 500 850"],
    "U": ["M 190 140 L 190 650 C 190 930 810 930 810 650 L 810 140"],
    "V": ["M 160 140 L 500 850 L 840 140"],
    "W": ["M 110 140 L 280 850 L 500 450 L 720 850 L 890 140"],
    "X": ["M 180 140 L 820 850", "M 820 140 L 180 850"],
    "Y": ["M 170 140 L 500 500 L 830 140", "M 500 500 L 500 850"],
    "Z": ["M 180 140 L 820 140 L 180 850 L 820 850"],
}


def main() -> None:
    output = Path("assets/tracing/english")
    output.mkdir(parents=True, exist_ok=True)
    for index, (letter, paths) in enumerate(LETTERS.items(), 1):
        elements = []
        for order, path in enumerate(paths, 1):
            elements.append(
                f'  <path id="stroke-{order}" data-order="{order}" '
                f'data-guides="0" data-required="0.55" d="{xml.escape(path)}"/>'
            )
        source = (
            '<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 1000" '
            f'data-letter="{letter}" data-guide-width="64" data-trace-width="28">\n'
            + "\n".join(elements)
            + "\n</svg>\n"
        )
        (output / f"en_{index:02d}.svg").write_text(source, encoding="utf-8")
    print(f"Generated {len(LETTERS)} English tracing lessons in {output}")


if __name__ == "__main__":
    main()
