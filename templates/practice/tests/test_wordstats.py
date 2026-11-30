import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))

from wordstats import count_words  # noqa: E402


class CountWordsTest(unittest.TestCase):
    def test_counts(self):
        self.assertEqual(count_words("a b  c"), 3)


if __name__ == "__main__":
    unittest.main()
