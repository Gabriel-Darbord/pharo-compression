"""Put the test files of a format in records, with what the native tool makes of them.

python files.py FORMAT REFERENCES NAMES PACKED VERDICTS

REFERENCES is the directory of get-references.sh. FORMAT is Xz, Bzip2 or Snappy.
A verdict is "1" and the original for a good file, nothing for a bad one, and "?" for a
file that needs something that this library does not have.

The originals come from the commands `xz` and `bzip2`, and from the library of Snappy. For bzip2,
they must have the MD5 sums that are beside the files. An older `xz` does not know all filters:
the good files that it refuses are left out, and named.
"""

import hashlib
import pathlib
import subprocess
import sys

import records
import reference


def native(command, path):
    """The bytes that the command writes, or None if it refuses the file."""
    with open(path, "rb") as file:
        done = subprocess.run([command, "-dc"], stdin=file, capture_output=True)
    return done.stdout if done.returncode == 0 else None


def xz(references):
    folder = references / "xz" / "tests" / "files"
    for path in sorted(folder.iterdir()):
        kind = path.name.split("-")[0]
        if kind not in ("good", "bad", "unsupported") or path.suffix not in (".xz", ".lzma", ".lz"):
            continue
        original = native("xz", path)
        if kind == "good":
            if original is None:
                print(f"{path.name} is left out: the command xz here does not read it")
                continue
            yield path.name, path.read_bytes(), b"1" + original
        else:
            if original is not None:
                print(f"the command xz reads {path.name}, which is said to be {kind}")
            yield path.name, path.read_bytes(), b"" if kind == "bad" else b"?"


def bzip2(references):
    folder = references / "bzip2-tests"
    for path in sorted(folder.rglob("*.bz2")):
        original = native("bzip2", path)
        md5 = path.with_suffix(".md5").read_text().split()[0]
        if hashlib.md5(original).hexdigest() != md5:
            raise ValueError(f"{path.name} does not give its MD5 sum")
        yield path.name, path.read_bytes(), b"1" + original
    for path in sorted(folder.rglob("*.bz2.bad")):
        yield path.name, path.read_bytes(), b""


def snappy(references):
    library = reference.Snappy()
    for path in sorted((references / "snappy" / "testdata").iterdir()):
        data = path.read_bytes()
        if path.suffix != ".snappy":
            yield path.name, library.pack(data, 0), b"1" + data
            continue
        try:
            library.unpack(data)
            raise ValueError(f"the library reads {path.name}")
        except reference.Refused:
            yield path.name, data, b""


def main(name, references, names, packed, verdicts):
    items = list({"Xz": xz, "Bzip2": bzip2, "Snappy": snappy}[name](pathlib.Path(references)))
    records.write(names, (item[0].encode() for item in items))
    records.write(packed, (item[1] for item in items))
    records.write(verdicts, (item[2] for item in items))
    kinds = [item[2][:1] for item in items]
    print(f"{name}: {kinds.count(b'1')} good files, {kinds.count(b'')} bad ones, {kinds.count(b'?')} unsupported ones")


if __name__ == "__main__":
    main(*sys.argv[1:])
