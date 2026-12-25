# Compression for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-compression/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-compression/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

This library reads and writes xz, bzip2 and Snappy in pure Pharo. The image alone does the work, without a native library and without a command of the system.

- **One way to use all formats**: bytes to bytes, or a stream over another stream.
- **xz** is written at two levels, one fast and one small. The older formats `.lzma` and `.lz` are read.
- **A part of a large xz file** can be read without the rest.
- **Snappy** has both forms: the blocks of Parquet and Avro, and the framed files.
- **It is made for data from strangers.** You can limit the memory and the size of the result. Wrong data gives an error, never an endless loop.
- **Two plugs**: a reader for `.tar.xz` and `.tar.bz2`, and the three codecs for [pharo-avro](https://github.com/Gabriel-Darbord/pharo-avro).

[It is checked](docs/development.md) against the native libraries, in both directions.

## Load

```smalltalk
Metacello new
	baseline: 'PharoCompression';
	repository: 'github://Gabriel-Darbord/pharo-compression:main/src';
	load.
```

This does not load the tests, nor the two plugs. The groups `xz`, `bzip2` and `snappy` hold one format each. `tar` and `avro` are the plugs.

## Use

```smalltalk
page := String loremIpsum: 10000.
packed := Xz compress: page utf8Encoded.
(Xz decompress: packed) utf8Decoded = page. "true"
```

`Bzip2`, `Snappy` and `SnappyFramed` understand the same messages. For data that you did not write, say how large the result may be:

```smalltalk
Xz decompress: packed maximumSize: 1000000.
```

Files and connections have streams. A reader finds the format from the first bytes:

```smalltalk
'log.xz' asFileReference binaryWriteStreamDo: [ :file |
	(Xz writeStreamOn: file level: 1)
		nextPutAll: 'A long log' utf8Encoded;
		finish ].
'log.xz' asFileReference binaryReadStreamDo: [ :file |
	(CompressionReadStream on: file) upToEnd utf8Decoded ]. "'A long log'"
```

With the group `tar`, go through an archive file by file:

```smalltalk
'sources.tar.xz' asFileReference binaryReadStreamDo: [ :file |
	(TarReader onCompressed: file) do: [ :entry |
		entry isFile ifTrue: [ Transcript showCr: entry name , ' ' , entry size asString ] ] ].
```

Inspect a file whose name ends with `.xz`, `.bz2`, `.lzma`, `.lz` or `.sz` to see [its parts](docs/inspector.md).

## What it does not cover

- **It is slower than the native programs**, about six times for xz and bzip2, and more for Snappy. [Measurements](docs/measurements.md) says from which size on this matters.
- **LZ4** is in [pharo-lz4-tools](https://github.com/svenvc/pharo-lz4-tools), **Brotli** in [pharo-brotli](https://github.com/Gabriel-Darbord/pharo-brotli) and **Zstandard** in [pharo-zstd](https://github.com/Gabriel-Darbord/pharo-zstd). gzip and zip are in each image.
- **Snappy as the Java client of Kafka frames it** is not read. That form is neither the block nor the framed format.
- **Tar archives are only read**, and nothing is written to the disk.
- **Passwords and archives of 7-Zip** are not covered.

## Documentation

- [Which format to choose](docs/choosing.md).
- [Reading](docs/reading.md): streams, limits, errors.
- [Writing](docs/writing.md): the levels, streams, `flush`.
- [xz](docs/xz.md): a part of a file, filters and checks, `.lzma` and `.lz`.
- [Tar archives](docs/tar.md): `.tar.xz` and `.tar.bz2`, file by file.
- [Avro](docs/avro.md): the codecs `snappy`, `bzip2` and `xz`.
- [The inspector](docs/inspector.md): the parts of a file.
- [Measurements](docs/measurements.md): sizes and times, beside the native programs.
- [Development](docs/development.md): the packages, the tests, and the checks against the native libraries.
- [Changelog](CHANGELOG.md).

## License

[MIT](LICENSE). Some classes follow code of [xz](https://github.com/tukaani-project/xz) and [bzip2](https://sourceware.org/bzip2/), and some test files of xz are here. [Their licences](licenses) say which ones, and both are free.
