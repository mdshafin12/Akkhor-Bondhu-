#!/usr/bin/env python3
"""Build deterministic Google Play and Android launcher graphics."""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "play_store" / "graphics" / "source"
OUTPUT = ROOT / "play_store" / "graphics"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"


def cover(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    target_ratio = size[0] / size[1]
    source_ratio = image.width / image.height
    if source_ratio > target_ratio:
        width = round(image.height * target_ratio)
        left = (image.width - width) // 2
        image = image.crop((left, 0, left + width, image.height))
    else:
        height = round(image.width / target_ratio)
        top = (image.height - height) // 2
        image = image.crop((0, top, image.width, top + height))
    return image.resize(size, Image.Resampling.LANCZOS)


def save_launcher_icons(icon: Image.Image) -> None:
    sizes = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    master = cover(icon.convert("RGBA"), (1024, 1024))
    master.resize((512, 512), Image.Resampling.LANCZOS).save(
        OUTPUT / "app-icon-512.png", optimize=True
    )
    for density, pixels in sizes.items():
        directory = ANDROID_RES / f"mipmap-{density}"
        directory.mkdir(parents=True, exist_ok=True)
        resized = master.resize((pixels, pixels), Image.Resampling.LANCZOS)
        resized.save(directory / "ic_launcher.png", optimize=True)
        resized.save(directory / "ic_launcher_round.png", optimize=True)
    foreground = master.resize((432, 432), Image.Resampling.LANCZOS)
    foreground.save(ANDROID_RES / "drawable-nodpi" / "ic_launcher_foreground.png", optimize=True)


def validate() -> None:
    expected = {
        OUTPUT / "app-icon-512.png": (512, 512),
        OUTPUT / "feature-graphic-1024x500.png": (1024, 500),
    }
    for path, size in expected.items():
        with Image.open(path) as image:
            if image.size != size:
                raise RuntimeError(f"{path} is {image.size}, expected {size}")
    feature_path = OUTPUT / "feature-graphic-1024x500.png"
    with Image.open(feature_path) as feature:
        if feature.mode != "RGB":
            feature.convert("RGB").save(feature_path, optimize=True)


def normalize_screenshots() -> None:
    screenshot_dir = OUTPUT / "screenshots"
    for path in screenshot_dir.glob("*.png"):
        with Image.open(path) as image:
            if image.size == (1080, 1920):
                continue
            if image.size != (360, 640):
                raise RuntimeError(f"Unexpected screenshot size for {path}: {image.size}")
            image.convert("RGB").resize(
                (1080, 1920), Image.Resampling.LANCZOS
            ).save(path, optimize=True)


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    (ANDROID_RES / "drawable-nodpi").mkdir(parents=True, exist_ok=True)
    save_launcher_icons(Image.open(SOURCE / "app-icon-master.png"))
    normalize_screenshots()
    validate()
    print("Play and Android launcher graphics are ready.")


if __name__ == "__main__":
    main()
