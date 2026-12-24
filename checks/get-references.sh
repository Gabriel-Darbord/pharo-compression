#!/usr/bin/env bash
# Gets what Pharo is compared with, at the versions that this repository is checked against: the
# library google/snappy, and the test files of xz and of bzip2.
#
#     checks/get-references.sh DIRECTORY
#
# Nothing of xz and bzip2 is built or run here: only their test files are read. Some of the test
# files are under the GPL, so this repository does not hold them.

set -euo pipefail
checks=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
mkdir -p "$1"
cd "$1"

# A repository at one commit. The last argument tells which files are wanted.
get() {
  git init --quiet "$1"
  git -C "$1" remote add origin "$2"
  git -C "$1" sparse-checkout set --no-cone "$4"
  git -C "$1" fetch --quiet --depth 1 origin "$3"
  git -C "$1" -c advice.detachedHead=false checkout --quiet FETCH_HEAD
  test "$(git -C "$1" rev-parse HEAD)" = "$3"
}

get snappy https://github.com/google/snappy.git 946606459314e55d029c85f9a8c46f8809467f0f '/*'
get xz https://github.com/tukaani-project/xz.git 59fe283691c0d18793e3aad43cdf45ea700a3972 '/tests/files/'
get bzip2-tests https://sourceware.org/git/bzip2-tests.git 5f31d0d2ef548f5232e1806796817f8e342ff63f '/*'

# The one file that CMake would write, then the library with the functions of snappy.cc in this folder.
sed -e 's/\${HAVE_SYS_UIO_H_01}/1/; s/\${PROJECT_VERSION_[A-Z]*}/0/' \
  snappy/snappy-stubs-public.h.in > snappy/snappy-stubs-public.h
${CXX:-c++} -std=c++11 -O2 -shared -fPIC -DNDEBUG -DHAVE_SYS_UIO_H=1 -I snappy \
  snappy/snappy.cc snappy/snappy-sinksource.cc snappy/snappy-stubs-internal.cc "$checks/snappy.cc" \
  -o libsnappy.so
echo "Snappy, and the test files of xz and bzip2, are in $PWD"
