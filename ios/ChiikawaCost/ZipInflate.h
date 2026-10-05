#ifndef ZipInflate_h
#define ZipInflate_h

#include <stddef.h>
#include <stdint.h>

int cc_inflate_raw(
    const uint8_t *source,
    size_t sourceLength,
    uint8_t *destination,
    size_t destinationCapacity,
    size_t *decodedLength
);

#endif
