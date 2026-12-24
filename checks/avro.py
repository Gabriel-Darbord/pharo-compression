"""Write Avro files with Python, and compare what Pharo writes from them.

python avro.py write DIRECTORY
    One file for each codec and each Python package that has the codec.

python avro.py compare DIRECTORY
    Beside each file NAME.avro, Pharo wrote NAME.pharo with the same records. Both packages must read it.
"""

import json
import pathlib
import random
import sys

# This script has the name of the package `avro`, so its folder must not come first.
sys.path = [place for place in sys.path if pathlib.Path(place or ".").resolve() != pathlib.Path(__file__).resolve().parent]

import avro.datafile
import avro.io
import avro.schema
import fastavro

SCHEMA = {
    "type": "record",
    "name": "Reading",
    "fields": [
        {"name": "station", "type": "string"},
        {"name": "time", "type": "long"},
        {"name": "value", "type": "double"},
        {"name": "note", "type": ["null", "string"]},
        {"name": "raw", "type": "bytes"},
    ],
}


def readings(count):
    rng = random.Random(count)
    return [
        {
            "station": f"station {rng.randrange(50)}",
            "time": 1_700_000_000_000 + number * 60_000,
            "value": rng.random() * 100,
            "note": rng.choice([None, "dry", "Grüße"]),
            "raw": rng.randbytes(rng.randrange(20)),
        }
        for number in range(count)
    ]


def write_avro(path, codec, records):
    with open(path, "wb") as file:
        writer = avro.datafile.DataFileWriter(file, avro.io.DatumWriter(), avro.schema.parse(json.dumps(SCHEMA)), codec=codec)
        for record in records:
            writer.append(record)
        writer.close()


def read_avro(path):
    with open(path, "rb") as file:
        return list(avro.datafile.DataFileReader(file, avro.io.DatumReader()))


def write_fastavro(path, codec, records):
    with open(path, "wb") as file:
        fastavro.writer(file, SCHEMA, records, codec=codec)


def read_fastavro(path):
    with open(path, "rb") as file:
        return list(fastavro.reader(file))


def write(directory):
    for count in (0, 1, 1000, 100_000):
        for codec in ("snappy", "bzip2", "xz"):
            write_fastavro(directory / f"fastavro-{codec}-{count}.avro", codec, readings(count))
            if codec != "xz" and count < 100_000:  # the package avro does not have xz, and is slow
                write_avro(directory / f"avro-{codec}-{count}.avro", codec, readings(count))


def compare(directory):
    wrong = files = 0
    for path in sorted(directory.glob("*.avro")):
        _, codec, count = path.stem.split("-")
        expected = readings(int(count))
        written = path.with_suffix(".pharo")
        readers = [read_fastavro] if codec == "xz" or len(expected) == 100_000 else [read_fastavro, read_avro]
        with open(written, "rb") as file:
            right = fastavro.reader(file).codec == codec
        right = right and all(reader(written) == expected for reader in readers)
        files += 1
        wrong += not right
        if not right:
            print(f"{written.name} is wrong")
    print(f"{files} files that Pharo read and wrote again, {wrong} wrong")
    return 0 if files and not wrong else 1


if __name__ == "__main__":
    sys.exit({"write": write, "compare": compare}[sys.argv[1]](pathlib.Path(sys.argv[2])))
