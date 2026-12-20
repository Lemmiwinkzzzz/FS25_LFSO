"""Build the LFSO development package or verify an existing package."""

import argparse
import hashlib
import struct
import xml.etree.ElementTree as ET
from pathlib import Path
from zipfile import ZIP_DEFLATED, BadZipFile, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = ROOT / "FS25_LFSO.zip"


def package_files():
    descriptor = ROOT / "modDesc.xml"
    metadata = ET.parse(descriptor).getroot()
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
    scale = ROOT / "gui" / "creditScale.dds"
    data = scale.read_bytes()
    if (len(data) != 128 + 256 * 128 * 4 or data[:4] != b"DDS "
            or struct.unpack_from("<II", data, 12) != (128, 256)):
        raise ValueError("Check the LFSO credit scale.")

    return [descriptor, icon, menu, scale] + [ROOT / name for name in scripts]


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
