# Which format to choose

If you only read files, the file decides. If you write, look here first.

| Format | In Pharo | Choose it when |
| --- | --- | --- |
| xz | This library, in pure Pharo | The file must be small, is written once and read often, such as a data set or a release. |
| bzip2 | This library, in pure Pharo | You must read or write `.bz2`. For long texts, it also writes small files faster than the good level of xz. |
| Snappy | This library, in pure Pharo | The other side wants it: Parquet, Avro and others. It is fast, and its files are large. |
| gzip | `GZipReadStream` and `GZipWriteStream`, in each image | Every program must read it. You want no package to load. |
| LZ4 | [pharo-lz4-tools](https://github.com/svenvc/pharo-lz4-tools), in Pharo | Speed matters more than size, and both sides have it. |
| Brotli | [pharo-brotli](https://github.com/Gabriel-Darbord/pharo-brotli), in pure Pharo | You send text to browsers. |
| Zstandard | [pharo-zstd](https://github.com/Gabriel-Darbord/pharo-zstd), a binding to the library in C | You have much data and control both sides. The library in C must be there. |

Some hints:

- **For text, try bzip2 and xz.** On long texts they are close, and bzip2 is written faster. On programs and tables, xz is smaller. xz is read faster than bzip2.
- **To read parts of a large file**, use xz with several blocks. See [xz](xz.md).
- **To notice damage**, use xz, bzip2 or framed Snappy, because they have checksums. A block of Snappy and a file `.lzma` have none.
- **`.lzma` is old.** Write xz instead. This library only reads `.lzma` and `.lz`.
- **For pictures, films and archives**, use nothing. They are packed already.
- **For gigabytes**, use a native program. [Measurements](measurements.md) has numbers.

## The two forms of Snappy

`Snappy` is one block, with nothing around it. Formats such as Parquet and Avro hold such blocks, and know their sizes themselves. A block says nothing about its format, so no reader can find it by itself.

`SnappyFramed` is for files and connections. It has chunks with checksums, and a mark at its beginning. Such files often end with `.sz`.

Data of one form cannot be read as the other.
