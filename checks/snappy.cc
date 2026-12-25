// The functions of google/snappy that reference.py calls. The names are not mangled, so that Python finds them.

#include <cstddef>

#include "snappy.h"

extern "C" {

size_t pack_bound(size_t size) { return snappy::MaxCompressedLength(size); }

size_t pack(const char* data, size_t size, char* packed, int level) {
  size_t packed_size = 0;
  snappy::RawCompress(data, size, packed, &packed_size, snappy::CompressionOptions(level));
  return packed_size;
}

bool unpacked_size(const char* packed, size_t size, size_t* result) {
  return snappy::GetUncompressedLength(packed, size, result);
}

bool unpack(const char* packed, size_t size, char* data) {
  return snappy::RawUncompress(packed, size, data);
}
}
