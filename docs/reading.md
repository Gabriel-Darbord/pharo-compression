# Reading

`Xz decompress:` takes a `ByteArray` with all the data, and answers a `ByteArray`. The data must end where the byte array ends. `Bzip2`, `Snappy`, `SnappyFramed`, `Lzma` and `Lzip` do the same.

If you do not know the format, ask for it:

```smalltalk
CompressionFormat formatOf: (Bzip2 compress: #[ 1 2 3 ]). "Bzip2"
CompressionFormat formatOfFileNamed: 'data.tar.xz'. "Xz"
```

The first message looks at the first bytes, and answers `nil` if it knows no such beginning. This is always so for a block of Snappy.

## Data from strangers

A few bytes can become gigabytes. This is no mistake in the data, so only you can say how much is too much:

```smalltalk
Xz decompress: bytes maximumSize: 1000000.
```

A larger result signals a `CompressionLimitError`.

There is a second limit, for the memory that a reader needs for its own work. The writer of a file chooses how much this is: the dictionary of xz can have up to 4 GB. The limit is 128 MB if you do not change it. That is enough for each level of the program xz. A reader or a stream takes another one:

```smalltalk
(Xz readStreamOn: file)
	maximumSize: 100000000;
	maximumMemory: 20000000;
	upToEnd.
```

Data that only says that it is large gets no memory. The window for the dictionary grows with the bytes that are really there. While it grows, the old window and the new one exist together. So choose a limit of at least one and a half times the dictionary, and half a megabyte. A small file needs less than its dictionary: about three times its original, and 350 KB. A `.lzma` file with unusual options can need 25 MB more.

| Format | Memory for reading |
| --- | --- |
| xz, lzma, lzip | One and a half times the dictionary of the file: 13 MB for `xz -6`, and 101 MB for `xz -9`. |
| bzip2 | About 5 MB at most. |
| framed Snappy | Less than 1 MB. |
| a block of Snappy | The whole block and its original. From a stream, the block needs up to three times its size, because its buffer grows. |

## Errors

| Class | Meaning |
| --- | --- |
| `CompressionError` | The data is wrong. |
| `CompressionTruncatedError` | The data ends too early. What came before has no mistake. |
| `CompressionLimitError` | The result, or the memory, is larger than you allowed. |
| `CompressionUnsupportedError` | The data asks for something that is not here. The text says what is missing. |

The last three are subclasses of the first one, so one handler is enough. `position` is the byte where the reader was when it saw the mistake. The byte that was damaged can be an earlier one.

A stream cannot go on after an error. Each later read signals the same error again, and gives no more bytes. This is also true after an error of the other stream, and after a time limit that stopped a read in the middle.

## Checksums

xz, bzip2, lzip and framed Snappy have checksums, and they are always compared. Some limits come from the formats:

- **A checksum comes after its data.** A stream can give you some bytes of a block, and only then find that the block is damaged. `decompress:` gives you nothing in this case. With a stream, wait for the end before you trust the bytes.
- **A block of Snappy and a file `.lzma`** have no checksum. Changed data can be correct data for other bytes, and then no reader can see it.
- **In framed Snappy, some kinds of chunks are skipped**, as the format wants. If the first bit of a chunk changes, its data is skipped too, and no reader can see it.
- **A framed Snappy file has no mark at its end.** If it was cut between two chunks, no reader can see it.

This library is a little stricter than libbz2. A block of bzip2 can have a Huffman code that is impossible, but that the block never uses. libbz2 reads such a block. Here it is an error, because no writer makes it.

## Streams

`readStreamOn:` reads from another binary stream, and is a stream itself:

```smalltalk
'log.bz2' asFileReference binaryReadStreamDo: [ :file |
	| stream |
	stream := Bzip2 readStreamOn: file.
	stream maximumSize: 100000000.
	[ stream atEnd ] whileFalse: [ self handle: (stream next: 65536) ] ].
```

`CompressionReadStream on: file` finds the format from the first bytes. Only the block of Snappy has to be in the memory at once. The other formats keep what the table above says, however long the file is.

The stream takes 64 KB at a time from the other one. Two cases need `readStreamOn:pieceSize:` with a piece size of 1. It is slower, but it takes no byte too early:

- **The other side writes a part, flushes, and waits** for you. `readSomeInto:startingAt:count:` then gives what is there, and waits only for the first byte.
- **Something comes after the compressed data** in the same stream. Send `allowsTrailingData: true` too. A file `.lzma` whose header has the size is an exception: up to 20 bytes more can be taken, to look for a mark at its end.

By default, other bytes after the end are an error. The programs `bzip2` and `lzip` ignore them. `allowsTrailingData: true` does this too, and `.lz` has it as its default. A damaged second part of a file can then get lost without an error.

A file can have several streams one after the other, as `cat a.xz b.xz` makes them. They are read as one.
