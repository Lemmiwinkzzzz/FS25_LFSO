"""Compile the LFSO menu masks with Inkscape, Pillow and ImageMagick 7."""
from pathlib import Path
from io import BytesIO
from subprocess import check_output
from PIL import Image
from dds import write_dxt5

root = Path(__file__).resolve().parents[1]


def compile_mask(name, width):
    # Rasterize the vector at four times the target size. Store straight alpha
    # with white RGB even on transparent pixels, so tinting has no dark fringe.
    raw = check_output(["inkscape", str(root / "art" / (name + ".svg")),
                        "--export-type=png", "--export-width=" + str(width * 4),
                        "--export-filename=-"])
    mask = Image.open(BytesIO(raw)).getchannel("A")
    white = Image.new("RGB", (width, width), "white")
    write_dxt5(root / "gui" / (name + ".dds"), white, mask, width, width)


if __name__ == "__main__":
    compile_mask("tab", 128)
    compile_mask("menu", 512)
