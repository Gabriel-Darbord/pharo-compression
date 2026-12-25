# Avro

[pharo-avro](https://github.com/Gabriel-Darbord/pharo-avro) reads and writes files of Avro. It has no codec for `snappy`, `bzip2` and `xz`. The group `avro` of this library adds the three:

```smalltalk
Metacello new
	baseline: 'PharoCompression';
	repository: 'github://Gabriel-Darbord/pharo-compression:main/src';
	load: 'avro'.
```

It loads the package `Avro` too, at the commit that this library was checked with.

You need nothing more to read. pharo-avro finds a codec by its name, and the file has that name. To write, say the name:

```smalltalk
file avroWrite: schema do: [ :writer |
	writer codecName: 'xz'.
	writer nextPutAll: records ].
```

- `snappy` is a block of Snappy and a CRC32 of the original, as the specification of Avro wants it.
- `bzip2` and `xz` use the levels that make the smallest files.
- A reader's limit for the size of a block is respected. A larger block is an error.

If you unload the package `PharoCompression-Avro`, pharo-avro says again that it does not know the codecs.
