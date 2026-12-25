# Development

## Packages

| Package | What is in it |
| --- | --- |
| `PharoCompression-Core` | What all formats share: the messages, the streams, the limits, the errors, the checksums. |
| `PharoCompression-Snappy`, `PharoCompression-Bzip2`, `PharoCompression-Xz` | The formats. Each needs only the first package. `.lzma` and `.lz` are in the last one. |
| `PharoCompression-Inspector` | The report on the parts of a file, and its page. |
| `PharoCompression-Tar` | The reader for archives of tar. |
| `PharoCompression-Avro` | The codecs for pharo-avro. |
| `PharoCompression-Tests`, and `-Inspector-Tests`, `-Tar-Tests`, `-Avro-Tests` | The tests. |
| `PharoCompression-Checks` | Classes that compare Pharo with the native libraries, and that measure. |

The comment of `BaselineOfPharoCompression` lists the groups.

Start with the comments of `CompressionFormat`, `CompressionDecoder` and `CompressionEncoder`. Each comment has an example, and a test runs them.

A new format needs a subclass of `CompressionFormat`, a decoder that implements `decodeMore`, and an encoder if it is written too. A decoder that sends `startPart:at:` has a page in the inspector.

## Where the code comes from

The formats were written from their descriptions. Some classes follow the code of others, and their comments say so:

- the filters for machine code, the rules of the fast parser, and the search in the binary trees follow liblzma of [xz](https://github.com/tukaani-project/xz), which is under 0BSD,
- the table for randomised blocks is from [bzip2](https://sourceware.org/bzip2/).

The folder `licenses` has the licences. Nothing here comes from the parts of xz that are under the GPL.

## Checks against the native libraries

The tests hold small files. The folder `checks` compares much more, in both directions. CI does this on Linux for each pull request, with fewer inputs.

You need Python, a C++ compiler, Git, the commands `xz` and `bzip2`, and an image with the group `all`:

```bash
checks/get-references.sh ../references
python3 -m venv ../python
../python/bin/pip install --requirement checks/requirements.txt
export PYTHON=$PWD/../python/bin/python
checks/run.sh "$VM" "$IMAGE" ../references 5000
checks/avro.sh "$VM" "$IMAGE"
checks/tar.sh "$VM" "$IMAGE" ../references/snappy
```

`get-references.sh` takes the test files of xz, bzip2 and Snappy at fixed commits. It builds the library of Snappy. Nothing of xz and bzip2 is built or run: their files are only read as data.

`run.sh` checks that

- each good test file gives the bytes of the native tool, each bad one gives an error, and each file that needs something unknown gives an error that says so,
- Pharo reads what the native library writes, with every level, check and filter, at once and in pieces,
- the native library reads what Pharo writes at each level, at once and in pieces with `flush`,
- damaged data gives an error or the bytes that the native library reads,
- each damaged record takes at most 5 seconds, and the image does not grow by more than 256 MB,
- with a small limit of memory, a reader gives the right bytes or a `CompressionLimitError`, and never keeps more than the limit and half a megabyte for its tables,
- a stream that found an error signals it again at each later read.

`avro.sh` exchanges files with the two Python packages for Avro. `tar.sh` reads archives of Python and of the command `tar`.

The inputs are random, but the same ones for the same seed. They have from no byte to 10 million: text, repeats, random bytes, and pieces of real files. `FILES` names more real files.

The report of a check has three numbers for damaged data where Pharo and the native library do not agree:

- **over the limit of memory**: the data needs more memory than allowed. This is normal in the two checks `WithLittleMemory`.
- **refused only here**: Pharo gives an error, and the library gives bytes. For bzip2, this is an impossible Huffman code that no symbol uses.
- **wrong**: both give bytes, but different ones, or the time or the memory was too much. This must be 0.

liblzma refuses `.lzma` files whose numbers lc and lp have a sum over 4. The format allows them, and Pharo reads them. The check does not make such files.

## Continuous integration

`ci.yml` runs the tests and the checks on Pharo 13 and 14. The job `All jobs passed` is the one that a merge waits for. `optional.yml` does the same on Pharo 15, which can break from upstream, and no merge waits for it.

## Critiques

Some critiques of Pharo stay on purpose:

- **Long methods, high complexity, many arguments and many variables** in the readers, the writers and the searches. These run for each byte, and a message for each step makes them much slower. For the same reason, one of them has its own loop and comparison instead of `to:do:` and `min:`. The loop over all records in `CompressionCheck` is long too, but easier to read in one piece.
- **`at: 1`** where an index is a place in a table, not "the first one".
- **`A + B * C`**: Pharo goes from left to right, and this is what is meant.
- **Classes without references**: filters and codecs are found among the subclasses. The check and the benchmark are for you.
- **`do:` instead of `collect:`** in the tests of tar, because a `TarReader` is no collection.
- **String concatenation** where a string is short and speed does not matter.
- **`caseOf:`** in the reader of tar, for the kinds of entries that say more about the next one.
- **`instVarAt:` and `isKindOf:`** in `CompressionCheck`, which looks into a decoder to count its memory.
- **`ifTrue:` without `ifFalse:` as an answer**, where the answer is `nil` otherwise, as the comment or the sender says.
- **Variables that may be read before they are written**: they are written in a block that always runs, or read only after a test that says that they are there.
- **`or:` instead of a search in a literal** in two filters, and **a second counter** or **`whileTrue:`** in two loops that run for each byte. The step of the loop in `XzX86Filter` is not always the same.
- **A variable with one literal** in `XzIa64Filter`. It is the table of the format.
- **`error` in the protocol `accessing`** in `CompressionReport`: it answers why the file could not be read, and signals nothing.
- **Many methods in `AbstractFileReference`**: this is a class of Pharo. The inspector adds its page there.
