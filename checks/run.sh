#!/usr/bin/env bash
# Compares Pharo with the native libraries, in both directions.
#
#     checks/run.sh VM IMAGE REFERENCES [COUNT] [FORMATS]
#
# IMAGE has the group `all` of the baseline. REFERENCES is the directory of get-references.sh.
# COUNT is the number of inputs for each format, 1000 if it is not given. There are four times as many
# damaged ones. FORMATS is a list like "Xz Bzip2"; without it, all formats are compared.
# PYTHON is a Python with the module of requirements.txt. WORK keeps the files, else they are removed.
# FILES are more files whose pieces serve as inputs.

set -euo pipefail
vm=$1
image=$2
references=$(cd "$3" && pwd)
count=${4:-1000}
formats=${5:-Snappy SnappyFramed Bzip2 Xz Lzma Lzip}
python=${PYTHON:-python3}
checks=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

if [ -z "${WORK:-}" ]; then
  WORK=$(mktemp -d)
  trap 'rm -rf "$WORK"' EXIT
fi
mkdir -p "$WORK"
export PYTHONDONTWRITEBYTECODE=1
export SNAPPY_LIBRARY=${SNAPPY_LIBRARY:-$references/libsnappy.so}
testdata=$references/snappy/testdata

# Sends a message to a check of the format, and expects a report without anything wrong. Too much
# time or memory is wrong too: CompressionCheck compares them with its limits.
failed=0
pharo() {
  local report
  report=$("$vm" --headless "$image" --no-default-preferences eval "(CompressionCheck for: $1) $2" 2>&1) || true
  echo "  Pharo, ${2%%:*}: $report" | tail -n 25
  grep -q ', 0 wrong' <<< "$report" || failed=1
}

run() {
  "$python" "$checks/$@" || failed=1
}

echo "== Test files of the native tools"
xz --version | head -n 1
for format in Xz Bzip2 Snappy; do
  [[ " $formats " == *" $format "* ]] || continue
  run files.py "$format" "$references" "$WORK/names" "$WORK/files" "$WORK/verdicts"
  pharo "$format" "judgeFiles: '$WORK/files' comparedTo: '$WORK/verdicts' names: '$WORK/names'"
done

run inputs.py "$count" 1 "$WORK/originals" \
  "$testdata"/{alice29.txt,fireworks.jpeg,geo.protodata,html,kppkn.gtb,paper-100k.pdf,urls.10K} ${FILES:-}

for format in $formats; do
  echo "== $format: $count inputs that the native library writes"
  run reference.py pack "$format" "$WORK/originals" "$WORK/packed"
  pharo "$format" "read: '$WORK/packed' comparedTo: '$WORK/originals'"
  pharo "$format" "readInPieces: '$WORK/packed' comparedTo: '$WORK/originals'"
  pharo "$format" "readWithLittleMemory: '$WORK/packed' comparedTo: '$WORK/originals'"

  echo "== $format: damaged data"
  run reference.py damage "$format" "$WORK/packed" $((count * 4)) 1 "$WORK/damaged" "$WORK/verdicts"
  pharo "$format" "judge: '$WORK/damaged' comparedTo: '$WORK/verdicts'"
  pharo "$format" "judgeInPieces: '$WORK/damaged' comparedTo: '$WORK/verdicts'"
  pharo "$format" "judgeWithLittleMemory: '$WORK/damaged' comparedTo: '$WORK/verdicts'"
  [[ "$format" != Lz* ]] || continue # these are only read here

  echo "== $format: $count inputs that Pharo writes"
  pharo "$format" "write: '$WORK/originals' to: '$WORK/written'"
  run reference.py unpack "$format" "$WORK/written" "$WORK/originals"
  pharo "$format" "writeInPieces: '$WORK/originals' to: '$WORK/written'"
  run reference.py unpack "$format" "$WORK/written" "$WORK/originals"
done

[ "$failed" = 0 ] && echo 'Everything agrees' || echo 'SOMETHING IS WRONG'
exit "$failed"
