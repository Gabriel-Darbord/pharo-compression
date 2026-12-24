# Writing

`Xz compress:` takes a `ByteArray` and answers a `ByteArray`. For a text, choose the encoding yourself, as in `Xz compress: aString utf8Encoded`.

## Levels

`compress:level:` and `writeStreamOn:level:` take a level, from fast to small. Without one, you get the smallest.

| Format | Levels | What the level does |
| --- | --- | --- |
| xz | 1 | Fast. It looks back up to 1 MB. |
| | 2 | Small. It looks back up to 8 MB, and compares many ways to write the same bytes. |
| bzip2 | 1 to 9 | The size of a block, from 100,000 to 900,000 bytes. All are about as fast. |
| Snappy, framed Snappy | 1 | There is only one. |

[Measurements](measurements.md) has the sizes and the times.

`Lzma` and `Lzip` are only read. To write them signals a `CompressionUnsupportedError`.

## Streams

```smalltalk
'log.xz' asFileReference binaryWriteStreamDo: [ :file |
	| stream |
	stream := Xz writeStreamOn: file level: 1.
	stream nextPutAll: 'The first line' utf8Encoded.
	stream nextPutAll: 'The second line' utf8Encoded.
	stream finish ].
```

`finish` writes the end. Without it, the file is not complete. `close` does the same, and closes the other stream too.

`flush` sends what is there, so that the other side can read it now. Each `flush` makes the file larger, because it cuts the data:

- **xz**: the block goes on, but it is packed in two parts. Level 2 then uses a faster and weaker search for the block.
- **bzip2**: a new stream begins, because its blocks do not end at a whole byte. Each reader takes several streams in one file.
- **framed Snappy**: a new chunk begins.
- **a block of Snappy** cannot be sent in parts. Everything is written at `finish`.

## What the files have

- **xz**: the filter LZMA2, the check CRC64, and a block for each 3 MB at level 1 or 24 MB at level 2. The blocks let a reader [take a part](xz.md) of the file. An older xz can read them too.
- **bzip2**: one stream, or one more after each `flush`.
- **framed Snappy**: chunks of 65,536 bytes. A chunk that would not get smaller is stored as it is.

`Xz` keeps only one block in the memory, and what the search needs: about 20 MB at level 1, and 150 MB at level 2. To choose the size of a block, make the encoder yourself:

```smalltalk
CompressionWriteStream
	on: file
	encoder: ((Xz encoderWithLevel: 2) blockSize: 1000000; yourself).
```

The writers never use the filters for machine code. The readers know them all.
