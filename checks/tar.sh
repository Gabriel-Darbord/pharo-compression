#!/usr/bin/env bash
# Reads archives .tar.xz and .tar.bz2 of Python and of the command tar.
#
#     checks/tar.sh VM IMAGE [FOLDER]
#
# IMAGE has the group `tar` of the baseline. The command tar packs FOLDER, or else the folder of these scripts.

set -euo pipefail
vm=$1
image=$2
python=${PYTHON:-python3}
checks=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
folder=${3:-$checks}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

"$python" "$checks/tar.py" write "$work" "$folder"
"$vm" --headless "$image" --no-default-preferences eval "
('$work' asFileReference childrenMatching: '*.tar.*') do: [ :file |
  (file parent / (file basename , '.pharo')) writeStreamDo: [ :lines |
    file binaryReadStreamDo: [ :stream |
      (TarReader onCompressed: stream) do: [ :entry |
        lines
          << entry kind; << '|';
          print: entry size; << '|';
          print: entry modificationTime asUnixTime; << '|';
          print: entry permissions; << '|';
          << (MD5 hashMessage: entry contents) hex; << '|';
          << (entry name withoutSuffix: '/'); << '|';
          << entry linkTarget; lf ] ] ] ].
'Pharo read the archives'"
"$python" "$checks/tar.py" compare "$work"
