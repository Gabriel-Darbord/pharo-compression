# Changelog

## Unreleased

The first version.

### Added

- **One way to use all formats**: `compress:`, `decompress:`, `readStreamOn:` and `writeStreamOn:`. `maximumSize:` and `maximumMemory:` limit what data from strangers can cost.
- **Snappy**: the block and the framed format, read and written.
- **bzip2**: read and written at nine levels, with several streams in one file and the old randomised blocks.
- **xz**: read, with all checks and filters of its format, and written at two levels.
- **`.lzma` and `.lz`**: read.
- **`XzFile`** reads a part of an xz file without the rest.
- **Tar**: `TarReader` reads `.tar.xz`, `.tar.bz2` and others, file by file. It is a group of its own.
- **Avro**: the codecs `snappy`, `bzip2` and `xz` for pharo-avro. They are a group of their own.
- **The inspector** shows the parts of a compressed file.
