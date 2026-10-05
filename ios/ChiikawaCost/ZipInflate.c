#include "ZipInflate.h"
#include <zlib.h>

int cc_inflate_raw(
    const uint8_t *source,
    size_t sourceLength,
    uint8_t *destination,
    size_t destinationCapacity,
    size_t *decodedLength
) {
    z_stream stream = {0};
    stream.next_in = (Bytef *)source;
    stream.avail_in = (uInt)sourceLength;
    stream.next_out = destination;
    stream.avail_out = (uInt)destinationCapacity;

    if (inflateInit2(&stream, -MAX_WBITS) != Z_OK) return 1;
    int result = inflate(&stream, Z_FINISH);
    if (decodedLength) *decodedLength = stream.total_out;
    inflateEnd(&stream);
    return result == Z_STREAM_END ? 0 : 2;
}
