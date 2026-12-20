"""Compile the LFSO menu masks. Optional build step. Requires Inkscape and Pillow."""
from pathlib import Path
from io import BytesIO
from subprocess import check_output
import struct
from PIL import Image

root = Path(__file__).resolve().parents[1]


def compile_mask(name, width):
    # Rasterize the vector at four times the target size. Store straight alpha
    # with white RGB even on transparent pixels, so tinting has no dark fringe.
    raw = check_output(["inkscape", str(root / "art" / (name + ".svg")),
                        "--export-type=png", "--export-width=" + str(width * 4),
                        "--export-filename=-"])
    mask = Image.open(BytesIO(raw)).getchannel("A")
    levels = width.bit_length()
    header = [124, 0x2100f, width, width, width * 4, 0, levels] + [0] * 11
    header += [32, 0x41, 0, 32, 0xff0000, 0xff00, 0xff, 0xff000000, 0x401008, 0, 0, 0, 0]
    with (root / "gui" / (name + ".dds")).open("wb") as target:
        target.write(b"DDS " + struct.pack("<31I", *header))
        for level in range(levels):
            dim = width >> level
            alpha = mask.resize((dim, dim), Image.Resampling.LANCZOS)
            pixels = bytearray([255]) * (dim * dim * 4)
            pixels[3::4] = alpha.tobytes()
            target.write(pixels)


if __name__ == "__main__":
    compile_mask("tab", 128)
    compile_mask("menu", 512)
