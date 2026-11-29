"""Compile the bundled Nucleo SVGs under the production Qt resource prefix.

The real application gets these files from qt_add_qml_module; direct QQmlEngine
fixtures must register the same qrc paths explicitly before loading production
QML so image warnings reflect product bugs, not a missing test resource table.
"""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET

from PySide6.QtCore import QResource


def register_nucleo_resources(directory):
    project = Path(__file__).resolve().parents[1]
    assets = project / "src/web/nucleo-glass"
    rcc = os.environ.get("BSI_NUCLEO_RCC") or shutil.which("rcc")
    if not rcc:
        python_version = f"python{sys.version_info.major}.{sys.version_info.minor}"
        candidates = [
            Path(sys.executable).parent.parent / "lib" / python_version / "site-packages/PySide6/Qt/libexec/rcc",
            Path.home() / ".local/lib" / python_version / "site-packages/PySide6/Qt/libexec/rcc",
            project / ".venv/lib" / python_version / "site-packages/PySide6/Qt/libexec/rcc",
            Path("/usr/lib/qt6/bin/rcc"),
            Path("/usr/lib/qt5/bin/rcc"),
        ]
        rcc = next((str(path) for path in candidates if path.is_file()), None)
    assert rcc, "rcc is required to embed the Nucleo assets in Qt UI fixtures"

    qrc = ET.Element("RCC")
    resource = ET.SubElement(qrc, "qresource", prefix="/qt/qml/BSICustomizer")
    icons = sorted(assets.glob("*.svg"))
    assert len(icons) == 17, f"expected all 17 bundled Nucleo icons, found {len(icons)}"
    for icon in icons:
        ET.SubElement(resource, "file", alias=f"nucleo-glass/{icon.name}").text = str(icon)
    qrc_path = Path(directory) / "NucleoGlass.qrc"
    binary = Path(directory) / "NucleoGlass.rcc"
    ET.ElementTree(qrc).write(qrc_path, encoding="utf-8")
    subprocess.run([str(rcc), "--binary", "--format-version", "1", "--no-compress",
                    str(qrc_path), "-o", str(binary)], check=True)
    assert QResource.registerResource(str(binary)), "register Nucleo Glass UI resources"
    return binary
