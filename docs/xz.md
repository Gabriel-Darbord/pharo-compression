# xz

## A part of a file

An xz file has an index at its end. With it, a part of the file can be read without the rest:

```smalltalk
'data.xz' asFileReference binaryReadStreamDo: [ :stream |
	| file |
	file := XzFile on: stream.
	file size. "the size of the original"
	file copyFrom: 5000001 to: 5000100 ].
```

The places count from 1, as in a collection. For a part that is too large for the memory, take it in pieces:

```smalltalk
file from: 1 to: file size do: [ :bytes :count |
	target next: count putAll: bytes startingAt: 1 ].
```

A block is always read from its beginning. So this helps only if the file has many blocks:

- This library writes a block for each 3 MB at level 1, and for each 24 MB at level 2.
- The program xz writes many blocks with several threads, or with `--block-size=1MiB`. With one thread, it writes one block for all.

`file blocks` tells what is there. The check of a block is compared only if the part goes to the end of the block. The index has its own checksum, and it is compared always.

## What is read

| | |
| --- | --- |
| Checks | none, CRC32, CRC64, SHA-256 |
| Filters | LZMA2, delta, and those for the machine code of x86, PowerPC, IA-64, ARM, ARM-Thumb, ARM64, SPARC and RISC-V |
| Structure | several blocks, several streams, padding between them |

A filter for machine code changes the addresses in programs, so that more of them are equal. A file that asks for an unknown filter or check gives a `CompressionUnsupportedError` that names it.

## `.lzma` and `.lz`

`Lzma` reads the format that came before xz. It has no checksum and no real mark at its beginning. So `CompressionFormat formatOf:` knows only files whose header looks as programs write it. `Lzma readStreamOn:` reads the others too. All values of its three numbers lc, lp and pb are read, also those that the program xz refuses.

`Lzip` reads the files of the program lzip, versions 0 and 1.
