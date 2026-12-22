"""Build the LFSO package or verify an existing package."""

import argparse
import hashlib
import struct
import xml.etree.ElementTree as ET
from pathlib import Path
from zipfile import ZIP_DEFLATED, BadZipFile, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "FS25_LFSO.zip"


def menu_mask(name, size):
    path = ROOT / "gui" / name
    data = path.read_bytes()
    levels = size.bit_length()
    pixels = sum((size >> level) ** 2 for level in range(levels))
    if (len(data) != 128 + 4 * pixels or data[:4] != b"DDS "
            or struct.unpack_from("<II", data, 12) != (size, size)
            or struct.unpack_from("<I", data, 28)[0] != levels
            or struct.unpack_from("<I", data, 104)[0] != 0xff000000):
        raise ValueError(f"Check the dimensions, alpha and mipmaps of {name}.")
    alpha = data[131:128 + 4 * size * size:4]
    if alpha[0] != 0 or 255 not in alpha or not any(0 < a < 255 for a in alpha):
        raise ValueError(f"Expected a transparent mask with smooth edges in {name}.")
    return path


def check_description(metadata):
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    start = "<!-- mod-description:start -->"
    end = "<!-- mod-description:end -->"
    if readme.count(start) != 1 or readme.count(end) != 1:
        raise ValueError("Mark the mod description once in README.md.")
    body, closing, _ = readme.partition(start)[2].partition(end)
    if not closing or not body.strip():
        raise ValueError("Check the description between the markers in README.md.")
    plain = body.strip().replace("## Features", "Features").replace("**", "")
    if plain != metadata.findtext("description/en", "").strip():
        raise ValueError("Review and update README.md and the English description in modDesc.xml together.")


def package_files():
    descriptor = ROOT / "modDesc.xml"
    metadata = ET.parse(descriptor).getroot()
    check_description(metadata)
    if metadata.findtext("author") != "Lemmiwinkzzzz":
        raise ValueError("Check the LFSO author.")
    if metadata.find("multiplayer[@supported='true']") is None:
        raise ValueError("Enable multiplayer for LFSO tests.")
    if metadata.findtext("iconFilename") != "icon.dds":
        raise ValueError("Check the LFSO icon path.")

    icon = ROOT / "icon.dds"
    header = icon.read_bytes()[:128]
    if (len(header) != 128 or header[:4] != b"DDS "
            or struct.unpack_from("<II", header, 12) != (512, 512)):
        raise ValueError("Expected a 512 by 512 DDS icon.")

    scripts = [node.attrib["filename"] for node in metadata.findall("extraSourceFiles/sourceFile")]
    sources = sorted(p.relative_to(ROOT).as_posix() for p in (ROOT / "scripts").rglob("*.lua"))
    if sorted(scripts) != sources:
        raise ValueError("List each Lua file in scripts exactly once in modDesc.xml.")

    menu = ROOT / "gui" / "LFSOMenu.xml"
    frame = ET.parse(menu).getroot()
    if frame.tag != "GUI" or frame.find(".//*[@id='lfsoBody']") is None:
        raise ValueError("Check the LFSO menu frame.")
    for element_id in ("lfsoContent", "lfsoBody"):
        element = frame.find(f".//*[@id='{element_id}']")
        if element is None or element.get("size") != "100% 100%" or element.get("position") != "0px 0px":
            raise ValueError("The finance page must fill the native frame.")
    tab = menu_mask("tab.dds", 128)
    controls = menu_mask("menu.dds", 512)
    scale = ROOT / "gui" / "creditScale.dds"
    data = scale.read_bytes()
    if (len(data) != 128 + 256 * 128 * 4 or data[:4] != b"DDS "
            or struct.unpack_from("<II", data, 12) != (128, 256)):
        raise ValueError("Check the LFSO credit scale.")

    return [descriptor, icon, menu, scale, tab, controls] + [ROOT / name for name in scripts]


def build(files):
    with ZipFile(PACKAGE, "w") as archive:
        for path in files:
            entry = ZipInfo(path.relative_to(ROOT).as_posix())
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED)


def verify(files):
    expected = {path.relative_to(ROOT).as_posix(): path for path in files}
    with ZipFile(PACKAGE) as archive:
        if archive.namelist() != list(expected):
            raise ValueError("The ZIP file list differs from the package list.")
        for name, source in expected.items():
            if archive.read(name) != source.read_bytes():
                raise ValueError(f"Rebuild the package. The contents of {name} differ.")
    print(PACKAGE.name, hashlib.sha256(PACKAGE.read_bytes()).hexdigest())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Verify the ZIP without writing it.")
    args = parser.parse_args()
    try:
        files = package_files()
        if not args.check:
            build(files)
        verify(files)
    except (OSError, ET.ParseError, KeyError, ValueError, BadZipFile) as error:
        parser.error(str(error))
