"""Tiny word statistics helpers (practice code)."""


def count_words(text: str) -> int:
    """Return the number of whitespace-separated words in text."""
    return len(text.split())


def longest_word(text: str) -> str:
    """Return the longest word, or '' for empty text. First one wins on ties."""
    words = text.split()
    return max(words, key=len) if words else ""
