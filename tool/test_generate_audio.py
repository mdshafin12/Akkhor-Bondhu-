import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from audio_text import spoken_lesson_text


class SpokenLessonTextTest(unittest.TestCase):
    def test_english_case_pair_is_spoken_once(self):
        self.assertEqual(spoken_lesson_text("english", "A a", "Apple"), "A. Apple.")
        self.assertEqual(spoken_lesson_text("english", "B b", "Ball"), "B. Ball.")
        self.assertEqual(spoken_lesson_text("english", "Z z", "Zoo"), "Z. Zoo.")

    def test_other_languages_keep_their_letter_label(self):
        self.assertEqual(spoken_lesson_text("bangla", "আ", "আম"), "আ. আম.")
        self.assertEqual(spoken_lesson_text("arabic", "ا", "أسد"), "ا. أسد.")


if __name__ == "__main__":
    unittest.main()
