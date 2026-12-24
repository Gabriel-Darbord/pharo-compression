"""Make packed archives of tar, and compare what Pharo and Python read in them.

python tar.py write DIRECTORY [FOLDER]
    Archives of the module tarfile in its three formats, and of the command tar with the files of FOLDER.

python tar.py compare DIRECTORY
    Beside each archive, Pharo wrote a file NAME.pharo with a line for each entry.
"""

import hashlib
import io
import pathlib
import random
import subprocess
import sys
import tarfile

KINDS = {
    tarfile.LNKTYPE: "hardLink",
    tarfile.SYMTYPE: "symbolicLink",
    tarfile.CHRTYPE: "characterDevice",
    tarfile.BLKTYPE: "blockDevice",
    tarfile.DIRTYPE: "directory",
    tarfile.FIFOTYPE: "pipe",
}


def write(directory, folder=None):
    formats = {"ustar": tarfile.USTAR_FORMAT, "gnu": tarfile.GNU_FORMAT, "pax": tarfile.PAX_FORMAT}
    for name, number in formats.items():
        for packing in ("xz", "bz2"):
            with tarfile.open(directory / f"python-{name}.tar.{packing}", f"w:{packing}", format=number) as archive:
                fill(archive, random.Random(name))
    if folder:
        for name in ("ustar", "pax"):  # the names that both GNU tar and bsdtar know
            for option, packing in (("-J", "xz"), ("-j", "bz2")):
                path = directory / f"tar-{name}.tar.{packing}"
                subprocess.run(["tar", f"--format={name}", option, "-cf", path, "-C", folder, "."], check=True)


def fill(archive, rng):
    for number in range(300):
        name = "/".join("x" * rng.randint(1, 60) for _ in range(rng.randint(1, 3))) + str(number)
        if archive.format != tarfile.USTAR_FORMAT and number % 5 == 0:
            name = "ü" * rng.randint(1, 200) + name
        entry = tarfile.TarInfo(name)
        entry.mtime = rng.randrange(1 << 31)
        entry.mode = rng.randrange(0o1000)
        entry.type = rng.choice([tarfile.REGTYPE] * 5 + list(KINDS))
        if entry.type in (tarfile.LNKTYPE, tarfile.SYMTYPE):
            entry.linkname = name[: rng.randint(1, 90)] if archive.format == tarfile.USTAR_FORMAT else name + "-target"
        data = b""
        if entry.type == tarfile.REGTYPE:
            data = rng.randbytes(rng.choice([0, 1, 511, 512, 513, 100_000]))
        entry.size = len(data)
        archive.addfile(entry, io.BytesIO(data))


def lines(path):
    with tarfile.open(path) as archive:
        for entry in archive:
            data = archive.extractfile(entry).read() if entry.isreg() else b""
            yield "|".join(
                [
                    KINDS.get(entry.type, "file"),
                    str(entry.size if entry.isreg() else 0),
                    str(int(entry.mtime // 1)),
                    str(entry.mode),
                    hashlib.md5(data).hexdigest(),
                    entry.name.rstrip("/"),
                    entry.linkname,
                ]
            )


def compare(directory):
    wrong = archives = entries = 0
    for path in sorted(directory.glob("*.tar.*")):
        if path.suffix == ".pharo":
            continue
        expected = list(lines(path))
        found = path.with_name(path.name + ".pharo").read_text("utf-8").split("\n")[:-1]
        archives += 1
        entries += len(expected)
        if found != expected:
            wrong += 1
            different = [pair for pair in zip(expected, found) if pair[0] != pair[1]]
            print(f"{path.name}: {len(expected)} entries, and {len(found)} in Pharo", *different[:1])
    print(f"{archives} archives with {entries} entries, {wrong} wrong")
    return 0 if archives and not wrong else 1


if __name__ == "__main__":
    sys.exit({"write": write, "compare": compare}[sys.argv[1]](*map(pathlib.Path, sys.argv[2:])))
