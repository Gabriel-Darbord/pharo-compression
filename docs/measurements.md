# Measurements

These numbers belong to one version and one machine: Pharo 14 on macOS, on an Apple M5 Max. Make them again before you decide something with them. The last section tells how.

The data is the [Silesia corpus](https://sun.aei.polsl.pl/~sdeor/index.php?page=silesia): 12 files with 212 million bytes of texts, programs, tables and pictures. The native programs are xz 5.8.5 and bzip2 1.0.8, each with one thread, and the library [google/snappy](https://github.com/google/snappy) at the commit in `checks/get-references.sh`.

## Sizes

Sizes in bytes. "1", "2" and "9" are the levels of this library.

| File | Original | Snappy | Snappy in C++ | bzip2, 1 | bzip2, 9 | `bzip2 -9` | xz, 1 | `xz -1` | xz, 2 | `xz -6` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| xml | 5345280 | 1225447 | 1299366 | 567581 | 441987 | 441186 | 545112 | 560200 | 454092 | 453260 |
| ooffice | 6152192 | 4210815 | 4290349 | 3001693 | 2856333 | 2862526 | 2658460 | 2668664 | 2450764 | 2426816 |
| reymont | 6627202 | 3113431 | 3204491 | 1486823 | 1257647 | 1246230 | 1789036 | 1848176 | 1318820 | 1317152 |
| sao | 7251944 | 6407816 | 6437634 | 5068885 | 4950975 | 4940524 | 4895872 | 4925436 | 4433192 | 4415072 |
| x-ray | 8474240 | 8126666 | 8457853 | 4332100 | 4050039 | 4051112 | 4991436 | 4973432 | 4469832 | 4489912 |
| mr | 9970564 | 5339676 | 5399507 | 2572900 | 2436806 | 2441280 | 3064720 | 3085820 | 2749204 | 2750228 |
| osdb | 10085684 | 4853989 | 5324851 | 3744836 | 2803475 | 2802792 | 3355228 | 3414108 | 2861892 | 2850104 |
| dickens | 10192446 | 6068238 | 6249045 | 3309770 | 2827630 | 2799520 | 3574620 | 3662084 | 2828096 | 2831676 |
| samba | 21606400 | 7605224 | 8014394 | 5084298 | 4553929 | 4549759 | 4511656 | 4542840 | 3812080 | 3787400 |
| nci | 33553445 | 5702048 | 6121795 | 2359493 | 1821768 | 1812734 | 2344020 | 2355892 | 1800396 | 1779272 |
| webster | 41458703 | 19329129 | 19984210 | 10304435 | 8733099 | 8644714 | 11045840 | 11272028 | 8701904 | 8628848 |
| mozilla | 51220480 | 25945617 | 26568762 | 18655132 | 17876599 | 17914392 | 15129308 | 15109144 | 13679556 | 13503600 |
| all | 211938580 | 97928096 | 101352257 | 60487946 | 54610287 | 54506769 | 57905308 | 58417824 | 49559828 | 49233340 |

What the table says:

- **The good level of xz is as small as `xz -6`.** It is at most 1.3 % larger, and on three files it is a little smaller.
- **The fast level of xz is as small as `xz -1`**, and smaller than bzip2 on programs and tables.
- **bzip2 is as small as the native program**, because the format leaves little to choose.
- **bzip2 is smaller than xz on some data**: here on `reymont`, `xml` and `osdb`, and on the medical pictures `mr` and `x-ray`.

## Times

All 12 files, in seconds. For Pharo, the bytes are in the memory. The library of Snappy worked in the memory too. For the programs xz and bzip2, the time to start them is in the number.

| Writer | Bytes | Write | Read |
| --- | ---: | ---: | ---: |
| Snappy | 97928096 | 3.6 | 2.2 |
| Snappy in C++ | 101352257 | 0.3 | 0.1 |
| bzip2, level 1 | 60487946 | 46.5 | 18.2 |
| bzip2, level 9 | 54610287 | 52.8 | 18.8 |
| `bzip2 -9` | 54506769 | 9.6 | 3.4 |
| xz, level 1 | 57905308 | 43.1 | 12.8 |
| `xz -1` | 58417824 | 5.8 | 1.9 |
| xz, level 2 | 49559828 | 275.7 | 11.3 |
| `xz -6` | 49233340 | 45.0 | 1.8 |

Pharo needs about six times as long for xz and bzip2, and more than ten times for Snappy.

## From which size on a native program is better

To start a program costs time too, here 15 to 25 ms. So a native program is not faster for small data. These are times in ms for the beginning of a part of the file `samba`. The time of the native program is that of `LibC runCommand:` with files, and the reading of the result.

| Bytes | xz, 2: write | `xz -6` | xz: read | `xz -d` | bzip2, 9: write | `bzip2 -9` | bzip2: read | `bzip2 -d` |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1000 | 0 | 23 | 0 | 20 | 1 | 21 | 0 | 19 |
| 10000 | 6 | 20 | 1 | 17 | 7 | 18 | 4 | 15 |
| 30000 | 23 | 24 | 4 | 17 | 20 | 16 | 13 | 15 |
| 100000 | 78 | 31 | 13 | 24 | 66 | 29 | 43 | 22 |
| 300000 | 247 | 42 | 37 | 25 | 185 | 41 | 125 | 30 |
| 1000000 | 919 | 102 | 113 | 40 | 748 | 82 | 358 | 54 |
| 3000000 | 2995 | 370 | 225 | 54 | 1118 | 159 | 555 | 84 |

- **Below 30 KB, Pharo is faster** than a native program that has to be started. To read xz, this is so up to about 200 KB.
- **Up to some megabytes**, both are fast enough for most uses. Pharo needs up to three seconds to write 3 MB at the good level of xz, and less for all else.
- **From about 10 MB on, use a native program** if you write xz at the good level, because Pharo then needs ten seconds and more.
- **From about 100 MB on, use a native program** for everything but Snappy.

A binding to a library starts no program, so it is faster at each size.

## The search for matches

A writer of xz looks for earlier bytes that are equal to the next ones. Two ways to find them were tried: chains, which hold all places with the same first bytes, and binary trees, which hold them in order. "Depth" is how many places are compared. The numbers are for one part of each of six Silesia files (dickens, xml, mozilla, samba, sao, nci), together.

| Parser | Search | Depth | Bytes | Write, seconds |
| --- | --- | ---: | ---: | ---: |
| fast | chains | 4 | 13078988 | 8.3 |
| fast | **chains** | **16** | 12726347 | 9.2 |
| fast | chains | 48 | 12532679 | 11.4 |
| fast | trees | 4 | 12896027 | 15.4 |
| fast | trees | 16 | 12296869 | 23.0 |
| best | chains | 12 | 12075394 | 31.9 |
| best | chains | 48 | 11866487 | 41.9 |
| best | chains | 150 | 11743377 | 69.3 |
| best | trees | 16 | 11657035 | 40.0 |
| best | **trees** | **48** | 11601848 | 41.8 |

So level 1 uses chains, and level 2 uses trees. In the same time, trees make smaller files for the good level. For the fast level, they need twice the time.

Of the time of level 2, almost one half goes into the search in the trees.

## Make them again

For a file of your own, with nothing else running, and the group `all` of the baseline:

```smalltalk
CompressionBenchmark tableFor: 'text' asFileReference.
```

This measures the first and the last level of each format, and gzip in Pharo beside them. For the native programs:

```bash
time xz -T1 -6 -k text
time bzip2 -9 -k text
```
