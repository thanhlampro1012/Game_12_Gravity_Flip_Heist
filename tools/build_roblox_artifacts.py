#!/usr/bin/env python3
"""Biên dịch đồng bộ 3 lớp chuẩn Rojo 7.4.4 từ nguồn bản đồ duy nhất MapDefinitions.luau."""
from __future__ import annotations

import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

PROJECT_ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = PROJECT_ROOT / "src"
PROJECT_NAME = "Game_12_Gravity_Flip_Heist"
MAP_DEFS_PATH = SRC_DIR / "shared" / "MapDefinitions.luau"
RBXLX_OUT = PROJECT_ROOT / f"{PROJECT_NAME}_MVP.rbxlx"
RBXMX_OUT = PROJECT_ROOT / f"{PROJECT_NAME}_Package.rbxmx"
SOURCEMAP_OUT = PROJECT_ROOT / "sourcemap.json"


class RefGen:
    def __init__(self) -> None:
        self._n = 0

    def next(self) -> str:
        self._n += 1
        return f"RBX12{self._n:05d}"


def cdata(raw: str) -> str:
    return f"<![CDATA[{raw.replace(']]>', ']]]]><![CDATA[>')}]]>"


def rgb_f(r: int, g: int, b: int) -> tuple[float, float, float]:
    return (round(r / 255.0, 6), round(g / 255.0, 6), round(b / 255.0, 6))


MAT = {"SmoothPlastic": 272, "Neon": 288, "Marble": 784, "Slate": 800, "Metal": 1088, "Glass": 1568}

PART_RE = re.compile(
    r'mkPart\(\s*"(?P<name>[^"]+)"\s*,'
    r'\s*Vector3\.new\((?P<sx>[^,]+),\s*(?P<sy>[^,]+),\s*(?P<sz>[^)]+)\)\s*,'
    r'\s*Vector3\.new\((?P<px>[^,]+),\s*(?P<py>[^,]+),\s*(?P<pz>[^)]+)\)\s*,'
    r'\s*Color3\.fromRGB\((?P<r>\d+),\s*(?P<g>\d+),\s*(?P<b>\d+)\)\s*,'
    r'\s*Enum\.Material\.(?P<mat>\w+)\s*,'
    r'\s*(?P<collide>true|false)\s*,'
    r'\s*(?P<transp>[^,)]+)'
)

SPAWN_RE = re.compile(
    r'mkSpawn\(\s*"(?P<name>[^"]+)"\s*,'
    r'\s*Vector3\.new\((?P<sx>[^,]+),\s*(?P<sy>[^,]+),\s*(?P<sz>[^)]+)\)\s*,'
    r'\s*Vector3\.new\((?P<px>[^,]+),\s*(?P<py>[^,]+),\s*(?P<pz>[^)]+)\)\s*,'
    r'\s*Color3\.fromRGB\((?P<r>\d+),\s*(?P<g>\d+),\s*(?P<b>\d+)\)\s*\)'
)


def parse_default_map_parts() -> list[tuple[str, str, tuple[float, float, float], tuple[float, float, float], tuple[int, int, int], str, bool, float]]:
    text = MAP_DEFS_PATH.read_text(encoding="utf-8")
    m_block = re.search(r"-- BEGIN_MAP_PARTS:museum\s*(.*?)\s*-- END_MAP_PARTS:museum", text, re.S)
    assert m_block, "Missing BEGIN_MAP_PARTS:museum block in MapDefinitions.luau"
    parts: list[tuple[str, str, tuple[float, float, float], tuple[float, float, float], tuple[int, int, int], str, bool, float]] = []
    for line in m_block.group(1).splitlines():
        s = line.strip()
        if not s or s.startswith("--"):
            continue
        pm = PART_RE.search(s)
        if pm:
            parts.append((
                "Part",
                pm.group("name"),
                (float(pm.group("sx")), float(pm.group("sy")), float(pm.group("sz"))),
                (float(pm.group("px")), float(pm.group("py")), float(pm.group("pz"))),
                (int(pm.group("r")), int(pm.group("g")), int(pm.group("b"))),
                pm.group("mat"),
                pm.group("collide") == "true",
                float(pm.group("transp")),
            ))
            continue
        sm = SPAWN_RE.search(s)
        if sm:
            parts.append((
                "SpawnLocation",
                sm.group("name"),
                (float(sm.group("sx")), float(sm.group("sy")), float(sm.group("sz"))),
                (float(sm.group("px")), float(sm.group("py")), float(sm.group("pz"))),
                (int(sm.group("r")), int(sm.group("g")), int(sm.group("b"))),
                "SmoothPlastic",
                True,
                0.0,
            ))
            continue
        raise ValueError(f"Unrecognized map entry in MapDefinitions.luau: {s}")
    names = {p[1] for p in parts}
    required = {"MuseumFloor", "MuseumCeiling", "CaptureCageWallN", "LaserBarrier_1", "LaserBarrier_4", "HeistSpawn"}
    missing = required - names
    assert not missing, f"MapDefinitions.luau missing required parts: {missing}"
    return parts


def part_xml(
    ref: RefGen,
    cls: str,
    name: str,
    size: tuple[float, float, float],
    pos: tuple[float, float, float],
    rgb: tuple[int, int, int],
    mat: str = "SmoothPlastic",
    collide: bool = True,
    transp: float = 0.0,
) -> str:
    assert mat in MAT, f"Unknown material in MapDefinitions.luau: {mat}"
    cr, cg, cb = rgb_f(*rgb)
    spawn_tags = '\n        <bool name="Neutral">true</bool><bool name="Enabled">true</bool>' if cls == "SpawnLocation" else ""
    return f"""    <Item class="{cls}" referent="{ref.next()}">
      <Properties>
        <string name="Name">{escape(name)}</string>
        <bool name="Anchored">true</bool><bool name="CanCollide">{'true' if collide else 'false'}</bool>
        <float name="Transparency">{transp:.3f}</float><token name="Material">{MAT[mat]}</token>{spawn_tags}
        <token name="TopSurface">0</token><token name="BottomSurface">0</token>
        <Color3 name="Color"><R>{cr}</R><G>{cg}</G><B>{cb}</B></Color3>
        <Vector3 name="size"><X>{size[0]:.3f}</X><Y>{size[1]:.3f}</Y><Z>{size[2]:.3f}</Z></Vector3>
        <CoordinateFrame name="CFrame"><X>{pos[0]:.3f}</X><Y>{pos[1]:.3f}</Y><Z>{pos[2]:.3f}</Z><R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12><R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>
      </Properties>
    </Item>
"""


def script_xml(ref: RefGen, cls: str, name: str, src: str, children: str = "") -> str:
    return f"""    <Item class="{cls}" referent="{ref.next()}"><Properties><string name="Name">{escape(name)}</string><ProtectedString name="Source">{cdata(src)}</ProtectedString></Properties>\n{children}    </Item>\n"""


def build_map(ref: RefGen) -> str:
    specs = parse_default_map_parts()
    parts = [part_xml(ref, cls, name, size, pos, rgb, mat, collide, transp) for (cls, name, size, pos, rgb, mat, collide, transp) in specs]
    return f"""    <Item class="Folder" referent="{ref.next()}"><Properties><string name="Name">GravityHeistMap</string></Properties>\n{''.join(parts)}    </Item>\n"""


def code_sections(ref: RefGen) -> tuple[str, str, str]:
    sh_items = "".join(script_xml(ref, "ModuleScript", p.stem, p.read_text(encoding="utf-8")) for p in sorted((SRC_DIR / "shared").glob("*.luau")))
    sh = f"""    <Item class="Folder" referent="{ref.next()}"><Properties><string name="Name">Shared</string></Properties>\n{sh_items}    </Item>\n"""
    sv_init = (SRC_DIR / "server" / "init.server.luau").read_text(encoding="utf-8")
    sv_ch = "".join(script_xml(ref, "ModuleScript", p.stem, p.read_text(encoding="utf-8")) for p in sorted((SRC_DIR / "server").glob("*.luau")) if p.name != "init.server.luau")
    sv = script_xml(ref, "Script", "Server", sv_init, sv_ch)
    cl_init = (SRC_DIR / "client" / "init.client.luau").read_text(encoding="utf-8")
    cl_ch = "".join(script_xml(ref, "ModuleScript", p.stem, p.read_text(encoding="utf-8")) for p in sorted((SRC_DIR / "client").glob("*.luau")) if p.name != "init.client.luau")
    cl = script_xml(ref, "LocalScript", "Client", cl_init, cl_ch)
    return sh, sv, cl


def main() -> None:
    r1 = RefGen()
    map_xml = build_map(r1)
    sh1, sv1, cl1 = code_sections(r1)
    RBXLX_OUT.write_text(f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External><External>nil</External>
  <Item class="Workspace" referent="{r1.next()}"><Properties><string name="Name">Workspace</string><float name="Gravity">196.2</float></Properties>\n{map_xml}  </Item>
  <Item class="Lighting" referent="{r1.next()}"><Properties><string name="Name">Lighting</string><float name="Brightness">1.6</float><float name="ClockTime">2.0</float><Color3 name="Ambient"><R>0.313725</R><G>0.352941</G><B>0.470588</B></Color3><Color3 name="OutdoorAmbient"><R>0.196078</R><G>0.235294</G><B>0.372549</B></Color3></Properties></Item>
  <Item class="ReplicatedStorage" referent="{r1.next()}"><Properties><string name="Name">ReplicatedStorage</string></Properties>\n{sh1}  </Item>
  <Item class="ServerScriptService" referent="{r1.next()}"><Properties><string name="Name">ServerScriptService</string></Properties>\n{sv1}  </Item>
  <Item class="StarterPlayer" referent="{r1.next()}"><Properties><string name="Name">StarterPlayer</string></Properties><Item class="StarterPlayerScripts" referent="{r1.next()}"><Properties><string name="Name">StarterPlayerScripts</string></Properties>\n{cl1}    </Item></Item>
</roblox>\n""", encoding="utf-8")

    r2 = RefGen()
    sh2, sv2, cl2 = code_sections(r2)
    RBXMX_OUT.write_text(f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External><External>nil</External>
  <Item class="Folder" referent="{r2.next()}"><Properties><string name="Name">{PROJECT_NAME}_Package</string></Properties>\n{sh2}{sv2}{cl2}  </Item>
</roblox>\n""", encoding="utf-8")

    SOURCEMAP_OUT.write_text(json.dumps({
        "name": PROJECT_NAME,
        "className": "DataModel",
        "children": [
            {"name": "ReplicatedStorage", "className": "ReplicatedStorage", "children": [{"name": "Shared", "className": "Folder", "filePaths": ["src/shared"], "children": [{"name": p.stem, "className": "ModuleScript", "filePaths": [f"src/shared/{p.name}"]} for p in sorted((SRC_DIR / "shared").glob("*.luau"))]}]},
            {"name": "ServerScriptService", "className": "ServerScriptService", "children": [{"name": "Server", "className": "Script", "filePaths": ["src/server", "src/server/init.server.luau"], "children": [{"name": p.stem, "className": "ModuleScript", "filePaths": [f"src/server/{p.name}"]} for p in sorted((SRC_DIR / "server").glob("*.luau")) if p.name != "init.server.luau"]}]},
            {"name": "StarterPlayer", "className": "StarterPlayer", "children": [{"name": "StarterPlayerScripts", "className": "StarterPlayerScripts", "children": [{"name": "Client", "className": "LocalScript", "filePaths": ["src/client", "src/client/init.client.luau"], "children": [{"name": p.stem, "className": "ModuleScript", "filePaths": [f"src/client/{p.name}"]} for p in sorted((SRC_DIR / "client").glob("*.luau")) if p.name != "init.client.luau"]}]}]},
        ],
    }, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"[OK] Built {RBXLX_OUT.name} ({RBXLX_OUT.stat().st_size / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
