import re, sys, pathlib

files = [
    "src/qml/components/SidebarButton.qml",
    "src/qml/pages/AppearancePage.qml",
    "src/qml/components/GradientEditor.qml",
    "src/qml/components/ColorField.qml",
    "src/qml/UpdateBanner.qml",
]

ok = True
for f in files:
    text = pathlib.Path(f).read_text(encoding="utf-8")
    stripped = re.sub(r'"(?:[^"\\]|\\.)*"', '""', text)
    stripped = re.sub(r"'(?:[^'\\]|\\.)*'", "''", stripped)
    stripped = re.sub(r'//[^\n]*', '', stripped)
    stripped = re.sub(r'/\*.*?\*/', '', stripped, flags=re.S)
    opens = stripped.count('{')
    closes = stripped.count('}')
    status = "OK" if opens == closes else f"MISMATCH opens={opens} closes={closes}"
    print(f"{f}: {status}")
    if opens != closes:
        ok = False

sys.exit(0 if ok else 1)
