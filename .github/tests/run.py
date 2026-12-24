"""Exercise the bar's Quick Keybind action with Lua 5.1 (pip install lupa).

    python .github/tests/run.py
"""
from pathlib import Path
from xml.etree import ElementTree

from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[2]
lua = LuaRuntime(unpack_returned_tuples=True)
load = lua.eval("function(code, name) return assert(loadstring(code, name)) end")
scripts = {}
for line in (ROOT / "BazBars.toc").read_text(encoding="utf-8").splitlines():
    if not line.strip() or line.startswith("#"):
        continue
    path = ROOT / line.strip().replace("\\", "/")
    if path.suffix == ".xml":
        ElementTree.parse(path)
    else:
        scripts[path.relative_to(ROOT).as_posix()] = load(path.read_text(encoding="utf-8-sig"), "@" + line)

test = Path(__file__).with_name("keybinds.lua")
load(test.read_text(encoding="utf-8"), "@" + test.name)(
    scripts["Modules/Bars/Bar.lua"], scripts["Modules/Bars/Keybinds.lua"]
)

# Exercise addon initialization independently of the module fixtures above.
menus = LuaRuntime(unpack_returned_tuples=True)
def menu_script(path):
    return menus.compile(path.read_text(encoding="utf-8-sig"), name="@" + path.name)

menu_script(Path(__file__).with_name("menus.lua"))(
    *(menu_script(ROOT / name) for name in (
        "Core/Core.lua", "Core/EditMode.lua", "Libs/BazSettings.lua", "SettingsLibrary.lua"
    ))
)
