# Development and test prerequisites

The repository's default application build needs a **Qt 6.5+ C++ SDK** with
Core, Gui, Network, Qml, Quick, QuickControls2, Svg, Multimedia, WebEngineQuick
and WebChannel. CI pins Qt 6.8.3. Set `BSI_CHROMIUM_UI=OFF` to build the native
QML recovery frontend without WebEngine. Debian 12's stock Qt 6.4 packages are
too old for the root CMake project; use a matching Qt SDK and set
`CMAKE_PREFIX_PATH`/`Qt6_DIR` to that SDK.

On Debian/Ubuntu, the Python Qt runtime also needs these host libraries (they
are not included in PySide wheels):

```sh
sudo apt-get update
sudo apt-get install -y build-essential pkg-config libgl1 libegl1 libxkbcommon0 libdbus-1-3
```

Create the isolated Python test environment and install its pinned tooling:

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements-test.txt
```

`requirements-test.txt` supplies PySide6 6.8.3 / PyQt5 5.15.11 for the two Qt
runtime families, CMake for the source-provenance checks, and the PE audit
libraries. It does **not** install distro libraries or the Qt C++ SDK.

Useful local checks:

```sh
QT_QPA_PLATFORM=offscreen .venv/bin/python tests/workspace_qml_lint_test.py
QT_QPA_PLATFORM=offscreen .venv/bin/python tests/ui_page_settings_panel_test.py
node tests/native_skin_ui_test.mjs
cmake -S . -B build -DCMAKE_PREFIX_PATH=/path/to/Qt/6.8.3/<host>/lib/cmake
cmake --build build --parallel
```
