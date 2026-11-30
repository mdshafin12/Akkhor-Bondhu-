"""Pure spoken-text helpers shared by audio generation and its tests."""


def spoken_lesson_text(language: str, letter: str, word: str) -> str:
    """Return one letter token followed by its example word."""
    spoken_letter = letter.split()[0] if language == "english" else letter
    return f"{spoken_letter}. {word}."
