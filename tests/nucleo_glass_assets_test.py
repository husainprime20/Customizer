#!/usr/bin/env python3
"""Validate the vendored Nucleo Glass SVG subset and both resource mappings."""
from pathlib import Path
import re
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "src/web/nucleo-glass"
ICONS = {
    "grid": "Grid",
    "color-palette": "ColorPalette",
    "image": "Image",
    "gauge": "Gauge",
    "circle-check": "CircleCheck",
    "video": "Video",
    "sliders-vertical": "SlidersVertical",
    "help-chat": "HelpChat",
    "gear": "Gear",
    "circle-info": "CircleInfo",
    "sparkle": "Sparkle",
    "wrench-screwdriver": "WrenchScrewdriver",
    "storage": "Storage",
    "box-archive": "BoxArchive",
    "app-stack": "AppStack",
    "code-editor": "CodeEditor",
    "refresh": "Refresh",
}

qml = (ROOT / "src/qml/Icons.js").read_text(encoding="utf-8")
web = (ROOT / "src/web/app.js").read_text(encoding="utf-8")
cmake = (ROOT / "CMakeLists.txt").read_text(encoding="utf-8")
notice = (ASSETS / "README.md").read_text(encoding="utf-8")
assert 'qrc:/qt/qml/BSICustomizer/nucleo-glass/' in qml
assert 'nucleo-glass/${name}.svg' in web
assert 'BSI_NUCLEO_GLASS_ICONS' in cmake
assert "https://nucleoapp.com/license" in notice
assert "nucleo-glass@1.4.1" in notice
page_icons = web.split("const pageIconNames = [", 1)[1].split("];", 1)[0]
for name in ("grid", "color-palette", "image", "gauge", "circle-check", "video",
             "sliders-vertical", "help-chat", "gear", "circle-info", "sparkle",
             "wrench-screwdriver", "storage", "box-archive", "app-stack"):
    assert f"'{name}'" in page_icons, f"Chromium page icon missing {name}"
for name in ("color-palette", "refresh", "circle-info"):
    assert f"nucleoIcon('{name}')" in web, f"Chromium settings icon missing {name}"

for name, export in ICONS.items():
    assert export in notice, f"Nucleo provenance missing export {export}"
    path = ASSETS / f"{name}.svg"
    assert path.is_file(), f"Missing Nucleo Glass icon: {path}"
    assert f"$nucleo:{name}" in qml, f"Native mapping missing {name}"
    assert f"src/web/nucleo-glass/{name}.svg" in cmake, f"QRC resource missing {name}"
    raw = path.read_text(encoding="utf-8")
    assert not re.search(r"var\(--nc-", raw), f"Unmaterialized color variable in {path}"
    assert raw.count("url(#") == len(re.findall(r"url\(#[^)]+\)", raw)), f"Malformed SVG URL in {path}"
    root = ET.fromstring(raw)
    assert root.tag.endswith("svg") and root.attrib.get("viewBox") == "0 0 24 24"
    assert root.attrib.get("width") == "24px" and root.attrib.get("height") == "24px"
    ids = {element.attrib["id"] for element in root.iter() if "id" in element.attrib}
    references = []
    for element in root.iter():
        for value in element.attrib.values():
            references.extend(re.findall(r"url\(#([^)]+)\)", value))
    assert references, f"Nucleo Glass effects missing from {path}"
    assert not (set(references) - ids), f"Broken SVG references in {path}: {set(references) - ids}"
    for element in root.iter():
        for key, value in element.attrib.items():
            if key.endswith("href"):
                assert not value.startswith(("http:", "https:", "//")), f"External SVG dependency in {path}"
            assert not key.lower().startswith("on"), f"Event-handler attribute in {path}"

print(f"PASS: {len(ICONS)} Nucleo Glass SVGs parse locally and are embedded for QML + Chromium.")
