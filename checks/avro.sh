#!/usr/bin/env bash
# Exchanges Avro files with Python, with the codecs snappy, bzip2 and xz.
#
#     checks/avro.sh VM IMAGE
#
# IMAGE has the group `avro` of the baseline. Python writes files, Pharo reads them and writes the same
# records again, and Python reads those. PYTHON is a Python with the modules of requirements.txt.

set -euo pipefail
vm=$1
image=$2
python=${PYTHON:-python3}
checks=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

"$python" "$checks/avro.py" write "$work"
"$vm" --headless "$image" --no-default-preferences eval "
('$work' asFileReference childrenMatching: '*.avro') do: [ :file |
  file avroReadDo: [ :reader |
    (file withExtension: 'pharo') avroWrite: reader schema do: [ :writer |
      writer codecName: reader codecName.
      writer nextPutAll: reader upToEnd ] ] ].
'Pharo read the files and wrote them again'"
"$python" "$checks/avro.py" compare "$work"
