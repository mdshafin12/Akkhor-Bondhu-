"""Generate Akkhor Bondhu's bundled offline audio pack.

Run from the repository root with a Python environment containing edge-tts.
The network is used only while producing assets; the Flutter app is offline.
"""

import asyncio
import argparse
import json
import math
import re
import struct
import subprocess
import wave
from pathlib import Path
from typing import Optional, Set

import edge_tts

from audio_text import spoken_lesson_text


ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / "assets" / "audio"
VOICES = {
    "bangla": "bn-BD-NabanitaNeural",
    "english": "en-US-AnaNeural",
    "arabic": "ar-EG-SalmaNeural",
}
GUIDE = {
    "welcome": "অক্ষর বন্ধুর মজার জগতে স্বাগতম!",
    "home_prompt": "হ্যালো বন্ধু! আজ কী শিখতে চাও? একটি ছবি ছুঁয়ে শুরু করো।",
    "watch_first": "আগে ভালো করে দেখো।",
    "your_turn": "এবার তুমি চেষ্টা করো।",
    "great": "দারুণ!",
    "try_again": "আবার চেষ্টা করো। তুমি পারবে!",
    "next_letter": "চমৎকার! এবার পরের অক্ষরে যাই।",
}


def lessons(language: str):
    source = (ROOT / "lib" / "content_catalog.dart").read_text()
    match = re.search(
        rf"const {language} = <Item>\[(.*?)\n\];", source, re.DOTALL
    )
    if not match:
        raise RuntimeError(f"Could not find {language} lesson catalog")
    return re.findall(
        r"Item\('([^']*)',\s*'([^']*)',\s*'([^']*)',\s*'([^']*)'",
        match.group(1),
    )


def vocabulary(language: str):
    source = (ROOT / "lib" / "content_catalog.dart").read_text()
    entries = re.findall(
        r"'([^']+)'\s*:\s*ObjectEntry\(\s*'[^']+'\s*,\s*'[^']+'\s*,\s*'[^']+'\s*,\s*'([^']+)'\s*,\s*'([^']+)'\s*,\s*'([^']+)'",
        source,
        re.DOTALL,
    )
    name_index = {"bangla": 1, "english": 2, "arabic": 3}[language]
    names = {entry[0]: entry[name_index] for entry in entries}
    manifest = json.loads((ROOT / "assets/data/audio_manifest.json").read_text())
    return [
        (identifier, names[identifier])
        for identifier in manifest["vocabulary"].get(language, [])
    ]


async def generate_voice(
    path: Path, text: str, voice: str, semaphore, *, force: bool = False
):
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists() and path.stat().st_size > 500 and not force:
        return
    if force:
        path.unlink(missing_ok=True)
    async with semaphore:
        for attempt in range(5):
            try:
                await edge_tts.Communicate(text, voice, rate="-5%").save(str(path))
                print(path.relative_to(ROOT))
                return
            except Exception:
                path.unlink(missing_ok=True)
                if attempt == 4:
                    raise
                await asyncio.sleep(1.5 * (attempt + 1))


def write_wave(path: Path, duration: float, sampler):
    rate = 22050
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(rate)
        frames = bytearray()
        for index in range(int(duration * rate)):
            time = index / rate
            value = max(-1.0, min(1.0, sampler(time, duration)))
            frames.extend(struct.pack("<h", int(value * 32767)))
        output.writeframes(frames)


def envelope(time, duration, attack=0.025, release=0.12):
    return min(1.0, time / attack, max(0.0, (duration - time) / release))


def tone(frequencies, volume=0.22):
    def sample(time, duration):
        signal = sum(math.sin(2 * math.pi * frequency * time) for frequency in frequencies)
        return volume * envelope(time, duration) * signal / len(frequencies)

    return sample


def music_sample(time, duration):
    chords = [
        (261.63, 329.63, 392.00),
        (220.00, 261.63, 329.63),
        (174.61, 220.00, 261.63),
        (196.00, 246.94, 293.66),
    ]
    chord = chords[int(time // 4) % len(chords)]
    bed = sum(math.sin(2 * math.pi * frequency * time) for frequency in chord) / 3
    melody_notes = [523.25, 659.25, 587.33, 493.88, 440.00, 523.25, 392.00, 493.88]
    note_time = time % 2
    melody = math.sin(2 * math.pi * melody_notes[int(time / 2) % 8] * time)
    melody *= math.exp(-2.2 * note_time)
    fade = min(1.0, time / 0.3, (duration - time) / 0.3)
    return max(0.0, fade) * (bed * 0.09 + melody * 0.07)


def convert_to_m4a(source: Path, destination: Path):
    destination.unlink(missing_ok=True)
    subprocess.run(
        [
            "afconvert",
            "-f",
            "m4af",
            "-d",
            "aac",
            "-b",
            "64000",
            str(source),
            str(destination),
        ],
        check=True,
    )
    source.unlink()


async def main(force_languages: Optional[Set[str]] = None):
    force_languages = force_languages or set()
    semaphore = asyncio.Semaphore(2)
    tasks = []
    for language in ("bangla", "english", "arabic"):
        entries = lessons(language)
        for index, (letter, word, _translation, _image) in enumerate(entries):
            spoken = spoken_lesson_text(language, letter, word)
            path = AUDIO / "voice" / language / f"{index:02}.mp3"
            tasks.append(
                generate_voice(
                    path,
                    spoken,
                    VOICES[language],
                    semaphore,
                    force=language in force_languages,
                )
            )
    for identifier, text in GUIDE.items():
        tasks.append(
            generate_voice(
                AUDIO / "guide" / f"{identifier}.mp3",
                text,
                VOICES["bangla"],
                semaphore,
            )
        )
    for language in ("bangla", "english", "arabic"):
        for identifier, text in vocabulary(language):
            tasks.append(
                generate_voice(
                    AUDIO / "vocabulary" / language / f"{identifier}.mp3",
                    text,
                    VOICES[language],
                    semaphore,
                    force=language in force_languages,
                )
            )
    await asyncio.gather(*tasks)

    effects = {
        "tap": (0.10, tone((740, 980), 0.16)),
        "correct": (0.42, tone((523.25, 659.25, 783.99), 0.25)),
        "retry": (0.30, tone((330, 277), 0.16)),
        "star": (0.55, tone((659.25, 880, 1046.50), 0.23)),
        "flip": (0.14, tone((420, 620), 0.12)),
        "stroke_start": (0.16, tone((523.25, 659.25), 0.13)),
        "stroke_complete": (0.28, tone((659.25, 783.99), 0.20)),
        "celebrate": (0.85, tone((523.25, 659.25, 783.99, 1046.50), 0.25)),
    }
    for identifier, (duration, sampler) in effects.items():
        wav = AUDIO / "effects" / f"{identifier}.wav"
        write_wave(wav, duration, sampler)
        convert_to_m4a(wav, wav.with_suffix(".m4a"))

    music_wav = AUDIO / "music" / "learning_loop.wav"
    write_wave(music_wav, 16.0, music_sample)
    convert_to_m4a(music_wav, music_wav.with_suffix(".m4a"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--force-language",
        action="append",
        choices=tuple(VOICES),
        default=[],
        help="Regenerate every lesson clip for the selected language.",
    )
    arguments = parser.parse_args()
    asyncio.run(main(set(arguments.force_language)))
