# Tar archives

The group `tar` of the baseline reads an archive file by file. It writes nothing to the disk.

```smalltalk
'sources.tar.xz' asFileReference binaryReadStreamDo: [ :file |
	(TarReader onCompressed: file) do: [ :entry |
		entry name = 'project/README.md'
			ifTrue: [ Transcript showCr: entry contents utf8Decoded ] ] ].
```

`onCompressed:` finds the format from the first bytes: xz, bzip2, lzma, lzip or framed Snappy. `on:` takes any stream that gives the bytes of an archive. For `.tar.gz`, the image has all that is needed:

```smalltalk
'sources.tar.gz' asFileReference binaryReadStreamDo: [ :file |
	(TarReader on: (GZipReadStream on: file)) do: [ :entry | Transcript showCr: entry name ] ].
```

An entry has `name`, `kind`, `size`, `modificationTime`, `permissions`, `userName`, `groupName` and `linkTarget`. `contents` answers all its bytes, and `readStream` gives them as a stream.

## What to know

- **Only the last entry can be read.** The archive is read once, from its beginning to its end. An entry that you do not read is skipped.
- **Check a name before you write a file with it.** It comes from the archive as it is. It can begin with `/`, or have `..` in it, and so lead out of your folder.
- **Look at `size` before `contents`** if the archive comes from a stranger, or read from `readStream`.
- **It reads** the formats ustar, pax and GNU, with their long names and large files, and the first format of tar.
- **Files with holes**, which GNU tar calls sparse, have their name and size. Their contents signal a `CompressionUnsupportedError`.
- **An archive without a mark at its end** is accepted if it ends between two files. Some programs write it so.

To write files, or for other kinds of archives, look at [libarchive for Pharo](https://github.com/demarey/libarchive). It is a binding to a library in C.
