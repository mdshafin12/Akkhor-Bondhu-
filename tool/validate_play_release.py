#!/usr/bin/env python3
"""Validate the checked-in Play package and locally built AAB."""

from pathlib import Path
import re
import struct
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PLAY = ROOT / "play_store"
AAB = PLAY / "android-release" / "akkhor-bondhu-1.0.0+1.aab"
MANIFEST = (
    ROOT
    / "build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise RuntimeError(message)


def png_size(path: Path) -> tuple[int, int]:
    with path.open("rb") as handle:
        require(handle.read(8) == b"\x89PNG\r\n\x1a\n", f"Not PNG: {path}")
        length = struct.unpack(">I", handle.read(4))[0]
        require(handle.read(4) == b"IHDR" and length >= 8, f"Bad PNG: {path}")
        return struct.unpack(">II", handle.read(8))


def validate_listing(locale: str) -> None:
    directory = PLAY / "listing" / locale
    title = (directory / "title.txt").read_text().strip()
    short = (directory / "short-description.txt").read_text().strip()
    full = (directory / "full-description.txt").read_text().strip()
    require(len(title) <= 30, f"{locale} title exceeds 30 characters")
    require(len(short) <= 80, f"{locale} short description exceeds 80 characters")
    require(len(full) <= 4000, f"{locale} full description exceeds 4000 characters")


def main() -> None:
    validate_listing("bn-BD")
    validate_listing("en-US")
    require(png_size(PLAY / "graphics/app-icon-512.png") == (512, 512), "Bad icon size")
    require(
        png_size(PLAY / "graphics/feature-graphic-1024x500.png") == (1024, 500),
        "Bad feature graphic size",
    )
    screenshots = sorted((PLAY / "graphics/screenshots").glob("*.png"))
    require(2 <= len(screenshots) <= 8, "Play requires 2–8 phone screenshots")
    for screenshot in screenshots:
        require(png_size(screenshot) == (1080, 1920), f"Bad screenshot size: {screenshot}")

    policy = (ROOT / "docs/index.html").read_text()
    require("com.akkhorbondhu.app" in policy, "Privacy policy package missing")
    require("shafin@fionetix.com" in policy, "Privacy contact missing")

    require(AAB.exists(), f"AAB not found: {AAB}")
    require(AAB.stat().st_size < 200 * 1024 * 1024, "AAB is 200MB or larger")
    with zipfile.ZipFile(AAB) as archive:
        bad = archive.testzip()
        require(bad is None, f"Corrupt AAB entry: {bad}")
        require("base/manifest/AndroidManifest.xml" in archive.namelist(), "AAB manifest missing")

    require(MANIFEST.exists(), "Merged release manifest missing; build release first")
    manifest = MANIFEST.read_text()
    require('package="com.akkhorbondhu.app"' in manifest, "Wrong package ID")
    require('android:versionCode="1"' in manifest, "Wrong version code")
    require('android:versionName="1.0.0"' in manifest, "Wrong version name")
    require('android:minSdkVersion="24"' in manifest, "Wrong minimum SDK")
    require('android:targetSdkVersion="36"' in manifest, "Wrong target SDK")
    forbidden = [
        "android.permission.INTERNET",
        "com.google.android.gms.permission.AD_ID",
        "android.permission.READ_EXTERNAL_STORAGE",
        "android.permission.WRITE_EXTERNAL_STORAGE",
        "android.permission.ACCESS_FINE_LOCATION",
        "android.permission.CAMERA",
        "android.permission.RECORD_AUDIO",
    ]
    for permission in forbidden:
        require(permission not in manifest, f"Forbidden release permission: {permission}")
    require(re.search(r"android:allowBackup=\"false\"", manifest) is not None, "Backup must be disabled")
    print("Google Play release validation passed.")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"Validation failed: {error}", file=sys.stderr)
        raise SystemExit(1)
