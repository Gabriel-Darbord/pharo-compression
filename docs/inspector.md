# The inspector

Inspect a file whose name ends with `.xz`, `.bz2`, `.lzma`, `.lz` or `.sz`, and choose the pane "Compression". Or make a report yourself:

```smalltalk
(CompressionReport onBytes: (Xz compress: page utf8Encoded)) inspect.
(CompressionReport onFile: 'data.tar.xz' asFileReference) inspect.
(CompressionReport onBytes: (Snappy compress: page utf8Encoded) format: Snappy) inspect.
```

![A table with a row for each part of a bzip2 file: a header, four blocks, and the end](inspector.png)

Each row is a part of the file:

| Column | What it tells |
| --- | --- |
| Part | The kind: a header, a block, an index, a chunk, padding. |
| At | The first byte of the part in the file. It counts from 0. |
| Packed | How many bytes the part has in the file. |
| Original | How many bytes it gives. |
| Details | What else the file says: the check, the filters, the dictionary, the number of codes. |

In a bzip2 file, a part can begin inside a byte. The table then shows a rounded number. `parts` gives the exact one, as a fraction.

This helps to answer two questions:

- **Can a part of this xz file be read alone?** Yes, if there are many blocks.
- **Where is the damage?** If the data is wrong, the report has the parts before the mistake, and `error` says what is wrong.

The inspector shows files up to 16 MB. A report stops after 256 MB of the original, and after 100,000 parts.
