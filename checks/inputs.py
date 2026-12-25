"""Make many different inputs, always the same ones for the same seed.

Usage: python inputs.py COUNT SEED OUTPUT [FILE ...]

They have from 0 to 10 million bytes. Pieces of the files, if there are any, are used beside the made-up data.
"""

import random
import string
import sys

import records

LARGEST = 10_000_000
LETTERS = string.ascii_lowercase
TAGS = ["div", "span", "a", "p", "li", "ul", "td", "script", "meta", "h1"]
OTHER_SCRIPTS = "àéîõüßñçøåжзиклмнαβγδεשלוםعربي日本語中文字한국어"


def size(rng, largest=200_000):
    """Small sizes are the most frequent, but each order of magnitude has some."""
    return int(2 ** rng.uniform(0, largest.bit_length() - 1)) + rng.randrange(3)


def words(rng, count):
    return ["".join(rng.choices(LETTERS, k=rng.randint(1, 12))) for _ in range(count)]


def cut(make, rng, wanted):
    parts, length = [], 0
    while length < wanted:
        part = make()
        parts.append(part)
        length += len(part)
    return b"".join(parts)[:wanted]


def made_up_text(rng, wanted, files):
    vocabulary = words(rng, rng.choice([5, 50, 500, 5000]))
    return cut(lambda: (rng.choice(vocabulary) + rng.choice([" ", " ", " ", ", ", ". ", "\n"])).encode(), rng, wanted)


def real_data(rng, wanted, files):
    if not files:
        return made_up_text(rng, wanted, files)
    data = rng.choice(files)
    start = rng.randrange(max(1, len(data) - wanted))
    return data[start:start + wanted]


def html(rng, wanted, files):
    names = words(rng, 20)

    def element():
        tag = rng.choice(TAGS)
        return f'<{tag} class="{rng.choice(names)}" id="{rng.randrange(1000)}">{rng.choice(names)}</{tag}>\n'.encode()

    return cut(element, rng, wanted)


def unicode_text(rng, wanted, files):
    return cut(lambda: ("".join(rng.choices(OTHER_SCRIPTS, k=rng.randint(1, 9))) + " ").encode(), rng, wanted)


def random_bytes(rng, wanted, files):
    return rng.randbytes(wanted)


def few_values(rng, wanted, files):
    values = rng.randbytes(rng.randint(1, 20))
    return bytes(rng.choices(values, k=wanted))


def runs(rng, wanted, files):
    return cut(lambda: rng.randbytes(1) * size(rng, 5000), rng, wanted)


def repeated(rng, wanted, files):
    piece = rng.randbytes(size(rng, 40_000))
    return (piece * (wanted // len(piece) + 1))[:wanted]


def rows(rng, wanted, files):
    """Numbers in columns, as in a picture, a sound or a table of a database."""
    width = rng.randint(2, 40)
    row = bytearray(rng.randbytes(width))

    def next_row():
        for _ in range(rng.randint(0, 3)):
            place = rng.randrange(width)
            row[place] = (row[place] + rng.randint(-2, 2)) % 256
        return bytes(row)

    return cut(next_row, rng, wanted)


def far_copies(rng, wanted, files):
    """Pieces from far behind, between bytes that do not repeat."""
    result = bytearray(rng.randbytes(min(wanted, 50)))
    while len(result) < wanted:
        if rng.random() < 0.5:
            result += rng.randbytes(rng.randint(1, 200))
        else:
            start = rng.randrange(len(result))
            result += result[start:start + rng.randint(2, 300)]
    return bytes(result[:wanted])


KINDS = [made_up_text, real_data, real_data, html, unicode_text, random_bytes, few_values, runs, repeated, rows, far_copies]


def mixed(rng, wanted, files):
    parts = rng.randint(2, 6)
    return b"".join(rng.choice(KINDS)(rng, wanted // parts + 1, files) for _ in range(parts))[:wanted]


def make(number, rng, files):
    if number % 100 == 0:
        return b""
    if number % 100 == 1:
        return rng.randbytes(1)
    if number % 1000 == 2:
        return mixed(rng, LARGEST, files)
    kind = rng.choice(KINDS + [mixed, mixed])
    return kind(rng, size(rng), files)


def main(count, seed, output, *names):
    files = []
    for name in names:
        with open(name, "rb") as file:
            files.append(file.read())
    rng = random.Random(int(seed))
    records.write(output, (make(number, rng, files) for number in range(int(count))))


if __name__ == "__main__":
    main(*sys.argv[1:])
