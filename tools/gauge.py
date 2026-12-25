"""Generate the original LFSO credit scale as a DXT5 DDS texture."""
import math
from pathlib import Path
import struct
from PIL import Image
from dds import write_dxt5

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
image = Image.frombytes("RGBA", (width, height), bytes(pixels), "raw", "BGRA")
path = Path(__file__).resolve().parents[1] / "gui" / "creditScale.dds"
write_dxt5(path, image.convert("RGB"), image.getchannel("A"), width, height)
