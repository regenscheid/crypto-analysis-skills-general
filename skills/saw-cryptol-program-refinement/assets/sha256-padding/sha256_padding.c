_Static_assert(__CHAR_BIT__ == 8 && sizeof(unsigned int) == 4 &&
               sizeof(unsigned long long) == 8, "expected x86-64 ABI widths");

/* Copy the remaining 0..63 bytes and return the number of 64-byte blocks written. */
unsigned int sha256_final_blocks(const unsigned char *tail, unsigned int tail_bytes,
                                 unsigned long long total_bytes, unsigned char *out)
{
    unsigned int blocks = tail_bytes < 56u ? 1u : 2u;
    unsigned int end = 64u * blocks;
    unsigned int i;

    for (i = 0; i < tail_bytes; ++i) {
        out[i] = tail[i];
    }
    out[i++] = 0x80;
    while (i < end - 8u) {
        out[i++] = 0;
    }

    unsigned long long bits = total_bytes << 3;
    for (i = 0; i < 8; ++i) {
        out[end - 1u - i] = (unsigned char)bits;
        bits >>= 8;
    }
    return blocks;
}
