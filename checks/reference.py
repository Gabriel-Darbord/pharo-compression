"""Pack, unpack and judge data with the native libraries.

FORMAT is the name of a class in Pharo: Snappy, SnappyFramed, Bzip2, Xz, Lzma or Lzip.

- Snappy: the library that get-references.sh builds. SNAPPY_LIBRARY is its path.
- SnappyFramed: the Python module cramjam, with the library snap in Rust. The library of Google has no frames.
- Bzip2: the module bz2 of Python, with libbz2.
- Xz, Lzma, Lzip: the module lzma of Python, with liblzma. It does not know lzip, so only the data goes through
  it, and the few bytes around the data are read and written here.

python reference.py pack FORMAT ORIGINALS PACKED
    Write each original, with all levels and options in turn.

python reference.py unpack FORMAT PACKED ORIGINALS
    Read each packed record, and tell if it is the original.

python reference.py damage FORMAT PACKED COUNT SEED DAMAGED VERDICTS
    Change, remove or add bytes in COUNT records. A verdict is empty if the
    library refuses the data, and else it is "1" and the bytes that it read.
"""

import bz2
import ctypes
import lzma
import os
import random
import struct
import sys
import zlib

import records

LARGEST_RESULT = 1 << 26


class Refused(Exception):
    """The library says that the data is wrong."""


class Snappy:
    def __init__(self):
        self.library = ctypes.CDLL(os.environ["SNAPPY_LIBRARY"])
        self.library.pack_bound.restype = self.library.pack.restype = ctypes.c_size_t
        self.library.pack_bound.argtypes = [ctypes.c_size_t]
        self.library.pack.argtypes = [ctypes.c_char_p, ctypes.c_size_t, ctypes.c_char_p, ctypes.c_int]
        self.library.unpacked_size.restype = self.library.unpack.restype = ctypes.c_bool
        self.library.unpacked_size.argtypes = [ctypes.c_char_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
        self.library.unpack.argtypes = [ctypes.c_char_p, ctypes.c_size_t, ctypes.c_char_p]

    def pack(self, data, number):
        packed = ctypes.create_string_buffer(self.library.pack_bound(len(data)))
        size = self.library.pack(data, len(data), packed, 1 + number % 2)
        return packed.raw[:size]

    def unpack(self, packed):
        size = ctypes.c_size_t()
        if not self.library.unpacked_size(packed, len(packed), ctypes.byref(size)) or size.value > LARGEST_RESULT:
            raise Refused
        result = ctypes.create_string_buffer(size.value + 1)
        if not self.library.unpack(packed, len(packed), result):
            raise Refused
        return result.raw[: size.value]


class SnappyFramed:
    """The module writes nothing for an empty input, and reads nothing as an empty original. By the format, a stream
    starts with the chunk that names it, so nothing is an error here."""

    start = b"\xff\x06\0\0sNaPpY"

    def pack(self, data, number):
        import cramjam

        return bytes(cramjam.snappy.compress(data)) or self.start

    def unpack(self, packed):
        import cramjam

        if not packed:
            raise Refused
        try:
            return bytes(cramjam.snappy.decompress(packed))
        except cramjam.DecompressionError:
            raise Refused from None


class Streams:
    """A file can have several streams. Other bytes after them are refused here, because Pharo refuses them."""

    error = lzma.LZMAError

    def unpack(self, packed):
        result = bytearray()
        rest = packed
        while True:
            reader = self.reader()
            try:
                result += reader.decompress(rest, max_length=LARGEST_RESULT - len(result))
            except (self.error, OSError, EOFError):
                raise Refused from None
            if len(result) >= LARGEST_RESULT:
                raise OverflowError("a result is larger than this check expects")
            if not reader.eof:
                raise Refused
            rest = self.after_stream(reader.unused_data)
            if not rest:
                return bytes(result)


class Bzip2(Streams):
    reader = bz2.BZ2Decompressor

    def pack(self, data, number):
        if number % 10 == 9:
            half = len(data) // 2
            return bz2.compress(data[:half]) + bz2.compress(data[half:])
        return bz2.compress(data, 1 + number % 9)

    def after_stream(self, rest):
        return rest


class Xz(Streams):
    checks = [lzma.CHECK_CRC64, lzma.CHECK_CRC32, lzma.CHECK_SHA256, lzma.CHECK_NONE]
    before_lzma2 = [
        [],
        [{"id": lzma.FILTER_DELTA, "dist": 4}],
        [{"id": lzma.FILTER_X86}],
        [{"id": lzma.FILTER_ARM}],
        [{"id": lzma.FILTER_POWERPC}, {"id": lzma.FILTER_DELTA, "dist": 1}],
        [{"id": lzma.FILTER_SPARC}],
        [{"id": lzma.FILTER_IA64}],
        [{"id": lzma.FILTER_ARMTHUMB}],
    ]
    properties = [(3, 0, 2), (0, 0, 0), (4, 0, 4), (0, 4, 0), (1, 3, 2), (2, 2, 3)]

    def reader(self):
        return lzma.LZMADecompressor(lzma.FORMAT_XZ)

    def pack(self, data, number):
        check = self.checks[number // 20 % 4]
        preset = number % 10 | (lzma.PRESET_EXTREME if number // 10 % 2 else 0)
        if number % 3:
            return lzma.compress(data, check=check, preset=preset)
        lc, lp, pb = self.properties[number // 3 % 6]
        last = {"id": lzma.FILTER_LZMA2, "preset": preset, "lc": lc, "lp": lp, "pb": pb}
        return lzma.compress(data, check=check, filters=[*self.before_lzma2[number // 6 % 8], last])

    def after_stream(self, rest):
        zeros = len(rest) - len(rest.lstrip(b"\0"))
        if zeros % 4:
            raise Refused
        return rest[zeros:]


class Lzma(Streams):
    def reader(self):
        return lzma.LZMADecompressor(lzma.FORMAT_ALONE)

    def can_judge(self, packed):
        """The format allows lc up to 8 and lp up to 4, and Pharo reads all of them. liblzma refuses a sum over 4."""
        return not packed or packed[0] >= 225 or packed[0] % 9 + packed[0] // 9 % 5 <= 4

    def pack(self, data, number):
        lc, lp, pb = Xz.properties[number // 10 % 6]
        options = {"id": lzma.FILTER_LZMA1, "preset": number % 10, "lc": lc, "lp": lp, "pb": pb}
        return lzma.compress(data, format=lzma.FORMAT_ALONE, filters=[options])

    def after_stream(self, rest):
        if rest:
            raise Refused
        return rest


class Lzip:
    """The module knows only the data of this format. What is around it is read and written here."""

    def unpack(self, packed):
        result = bytearray()
        rest = packed
        while rest[:4] == b"LZIP" or not result and rest is packed:
            if len(rest) < 6 or rest[:4] != b"LZIP" or rest[4] > 1:
                raise Refused
            size = 1 << (rest[5] & 31)
            size -= size // 16 * (rest[5] >> 5)
            if not 1 << 12 <= size <= 1 << 29:
                raise Refused
            options = {"id": lzma.FILTER_LZMA1, "dict_size": size}
            reader = lzma.LZMADecompressor(lzma.FORMAT_RAW, filters=[options])
            try:
                data = reader.decompress(rest[6:], max_length=LARGEST_RESULT)
            except lzma.LZMAError:
                raise Refused from None
            if not reader.eof:
                raise Refused
            after = reader.unused_data
            end = struct.pack("<IQ", zlib.crc32(data), len(data))
            if rest[4] == 1:
                end += struct.pack("<Q", len(rest) - len(after) + 20)
            if after[: len(end)] != end:
                raise Refused
            result += data
            rest = after[len(end) :]
        return bytes(result)

    def pack(self, data, number):
        width = 12 + number % 12
        options = {"id": lzma.FILTER_LZMA1, "preset": number % 10, "dict_size": 1 << width}
        packed = lzma.compress(data, format=lzma.FORMAT_RAW, filters=[options])
        end = struct.pack("<IQQ", zlib.crc32(data), len(data), 6 + len(packed) + 20)
        return b"LZIP\1" + bytes([width]) + packed + end


def pack(name, originals, packed):
    library = globals()[name]()
    records.write(packed, (library.pack(data, number) for number, data in enumerate(records.read(originals))))


def unpack(name, packed, originals):
    library = globals()[name]()
    count = wrong = size = packed_size = 0
    for data, original in zip(records.read(packed), records.read(originals), strict=True):
        try:
            right = library.unpack(data) == original
        except Refused:
            right = False
        if not right:
            wrong += 1
            if wrong <= 20:
                print(f"record {count} is wrong")
        count += 1
        size += len(original)
        packed_size += len(data)
    print(f"{name}: {count} records, {wrong} wrong, {size} bytes, {packed_size} packed")
    return min(wrong, 1)


def damaged(data, rng):
    data = bytearray(data)
    for _ in range(rng.choice([1, 1, 1, 2, 5])):
        place = rng.randrange(min(len(data), rng.choice([20, 200, len(data)])) or 1) if data else 0
        if rng.random() < 0.3:  # near the end, where the checksums and the index are
            place = max(0, len(data) - 1 - place)
        kind = rng.randrange(5)
        if kind == 0 and data:
            data[place] ^= 1 << rng.randrange(8)
        elif kind == 1 and data:
            data[place] = rng.randrange(256)
        elif kind == 2:
            del data[place:place + rng.randint(1, 4)]
        elif kind == 3:
            data[place:place] = rng.randbytes(rng.randint(1, 4))
        else:
            del data[place:]
    return bytes(data)


def damage(name, packed, count, seed, damaged_name, verdicts):
    library = globals()[name]()
    rng = random.Random(int(seed))
    sources = [data for data in records.read(packed) if len(data) < 50_000]
    can_judge = getattr(library, "can_judge", lambda item: True)
    items = []
    while len(items) < int(count):
        item = damaged(sources[len(items) % len(sources)], rng)
        if can_judge(item):
            items.append(item)
    records.write(damaged_name, items)
    refused = 0

    def judged():
        nonlocal refused
        for item in items:
            try:
                yield b"1" + library.unpack(item)
            except Refused:
                refused += 1
                yield b""

    records.write(verdicts, judged())
    print(f"{name}: {len(items)} damaged records, the library refuses {refused}")


if __name__ == "__main__":
    sys.exit(globals()[sys.argv[1]](*sys.argv[2:]))
