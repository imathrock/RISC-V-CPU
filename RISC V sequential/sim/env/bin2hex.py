"""Flat binary -> $readmemh file, one 32-bit little-endian word per line, zero-padded to N words."""
import sys

src, dst, words = sys.argv[1], sys.argv[2], int(sys.argv[3])
data = open(src, "rb").read()
data += bytes(-len(data) % 4)
if len(data) // 4 > words:
    sys.exit(f"{src}: {len(data) // 4} words > {words}")
data += bytes(words * 4 - len(data))
with open(dst, "w") as f:
    for i in range(0, len(data), 4):
        f.write(f"{int.from_bytes(data[i:i + 4], 'little'):08x}\n")
