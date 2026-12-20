"""Generate the original LFSO credit scale as a BGRA DDS texture."""
import math
from pathlib import Path
import struct

width, height = 256, 128
pixels = bytearray()
for y in range(height):
    for x in range(width):
        u, v = x + 0.5 - 128, 128 - y - 0.5
        radius = math.hypot(u, v)
        score = 300 + 550 * math.atan2(v, -u) / math.pi
        alpha = min(1, max(0, min(124 - radius, radius - 109)))
        for stop, color in [(580, 0xff978c), (670, 0xffbd78), (740, 0xc4e77b),
                            (800, 0x80e5b8), (850, 0x68d6ec)]:
            if score <= stop:
                break
        if min(abs(score-t) for t in (580, 670, 740, 800)) < 1.8:
            alpha = 0
        pixels.extend(struct.pack("<I", color | round(255 * alpha) << 24))
header = [124, 0x100f, height, width, width*4, 0, 0] + [0]*11
header += [32, 0x41, 0, 32, 0xff0000, 0xff00, 0xff, 0xff000000, 0x1000, 0, 0, 0, 0]
path = Path(__file__).resolve().parents[1] / "gui" / "creditScale.dds"
path.write_bytes(b"DDS " + struct.pack("<31I", *header) + pixels)
