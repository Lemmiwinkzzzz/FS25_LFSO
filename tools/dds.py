"""Compile DXT5 interface textures with Pillow and ImageMagick 7."""
from subprocess import check_output
import struct

from PIL import Image


def write_dxt5(path, rgb, alpha, width, height):
    # Filter RGB and alpha independently. The mask keeps its white tint even
    # at transparent edges. Always sample the source, never a compressed mip.
    count = max(width, height).bit_length()
    blocks = []
    for level in range(count):
        w, h = max(1, width >> level), max(1, height >> level)
        image = rgb.resize((w, h), Image.Resampling.LANCZOS)
        image.putalpha(alpha.resize((w, h), Image.Resampling.LANCZOS))
        data = check_output([
            "magick", "-size", f"{w}x{h}", "-depth", "8", "rgba:-",
            "-define", "dds:compression=dxt5", "-define", "dds:mipmaps=0", "dds:-"
        ], input=image.tobytes())
        if data[84:88] != b"DXT5" or len(data) != 128 + 16*((w+3)//4)*((h+3)//4):
            raise ValueError(f"Invalid DXT5 data for {path.name} at level {level}.")
        blocks.append(data[128:])

    # A single DDS header describes the complete chain. Linear size is the
    # byte count of the first level, including any partial 4 by 4 blocks.
    header = [124, 0xA1007, height, width, len(blocks[0]), 0, count] + [0]*11
    header += [32, 4, int.from_bytes(b"DXT5", "little")] + [0]*5
    header += [0x401008, 0, 0, 0, 0]
    path.write_bytes(b"DDS " + struct.pack("<31I", *header) + b"".join(blocks))
