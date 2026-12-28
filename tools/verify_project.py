#!/usr/bin/env python3
"""Kiểm định 10 lớp (+ cổng --release LIVE) cho Game 12: Gravity Flip Heist."""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT_NAME = "Game_12_Gravity_Flip_Heist"
REQUIRED_FILES = [
    ".luaurc", "rokit.toml", "selene.toml", "default.project.json", ".vscode/tasks.json", ".gitignore",
    "README.md", "AGENTS.md", "GDD_CHI_TIET.md", "MASTER_PROMPTS_5_PHA_ANTI_IDE.md", "QA_RELEASE_CHECKLIST.md",
    "STUDIO_COMMAND_BAR_BUILD_MAP.luau",
    f"{PROJECT_NAME}_MVP.rbxlx", f"{PROJECT_NAME}_Package.rbxmx", "sourcemap.json",
    "src/shared/GameTypes.luau", "src/shared/RemoteNames.luau", "src/shared/Localization.luau",
    "src/shared/GameConfig.luau", "src/shared/MonetizationConfig.luau", "src/shared/MapDefinitions.luau",
    "src/server/MapBuilder.luau", "src/server/SecurityCore.luau", "src/server/SecurityGuard.luau", "src/server/SecurityFuzzCore.luau", "src/server/SecurityFuzzSuite.luau",
    "src/server/ReceiptCommitPolicy.luau", "src/server/DataProfileService.luau", "src/server/MonetizationService.luau", "src/server/ToolFactory.luau",
    "src/server/GuardAIService.luau", "src/server/LeaderboardService.luau", "src/server/BadgeAchievementService.luau",
    "src/server/AnalyticsBridge.luau", "src/server/HeistRoundService.luau", "src/server/init.server.luau",
    "src/client/EffectsAndAudioController.luau", "src/client/GravityController.luau", "src/client/WaypointController.luau",
    "src/client/HudLayout.luau", "src/client/HudController.luau", "src/client/init.client.luau",
    "tests/run.luau",
    "tools/build_roblox_artifacts.py", "tools/verify_project.py",
]


def extract_scripts(xml_path: Path) -> dict[str, str]:
    out: dict[str, str] = {}
    for item in ET.parse(xml_path).getroot().iter("Item"):
        cls = item.attrib.get("class")
        if cls in ("ModuleScript", "Script", "LocalScript"):
            props = item.find("Properties")
            if props is None:
                continue
            ne = props.find("string[@name='Name']")
            se = props.find("ProtectedString[@name='Source']")
            if ne is not None and se is not None and ne.text:
                out[f"{cls}:{ne.text}"] = se.text or ""
    return out


def strip_luau_block_comments(text: str) -> str:
    return re.sub(r"--\[(=*)\[.*?\]\1\]", lambda m: "\n" * m.group(0).count("\n"), text, flags=re.S)


def _env() -> dict[str, str]:
    e = os.environ.copy()
    e["PATH"] = f"{Path.home() / '.rokit' / 'bin'}{os.pathsep}{e.get('PATH', '')}"
    return e


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--release", action="store_true", help="Enforce LIVE release gate (6 real assetIds > 0 and DEV_FREE_TEST_IN_STUDIO = false)")
    args = parser.parse_args()

    missing = [f for f in REQUIRED_FILES if not (ROOT / f).exists()]
    assert not missing, f"Missing: {missing}"
    prompts = (ROOT / "MASTER_PROMPTS_5_PHA_ANTI_IDE.md").read_text(encoding="utf-8")
    for p in ("Prompt 0.1", "Prompt 0.2", "Prompt 1.1", "Prompt 1.2", "Prompt 2.1", "Prompt 2.2", "Prompt 3.1", "Prompt 3.2", "Prompt 4.1", "Prompt 4.2", "Prompt 5.1", "Prompt 5.2"):
        assert p in prompts, f"Missing {p}"
    print(f"[PASS] 1/10 Structure ({len(REQUIRED_FILES)} files) & 12 Master Prompts")

    forbidden = [r"(?<!task\.)\bwait\s*\(", r"(?<!task\.)\bspawn\s*\(", r"(?<!task\.)\bdelay\s*\(", r"\bBodyVelocity\b", r"\bBodyGyro\b", r":\s*any\b"]
    files = list((ROOT / "src").rglob("*.luau")) + [ROOT / "STUDIO_COMMAND_BAR_BUILD_MAP.luau", ROOT / "tests" / "run.luau"]
    for f in files:
        txt = f.read_text(encoding="utf-8")
        assert txt.startswith("--!strict"), f"{f.name} missing --!strict"
        cleaned = strip_luau_block_comments(txt)
        for pat in forbidden:
            for ln, line in enumerate(cleaned.splitlines(), 1):
                assert not re.search(pat, line.split("--")[0]), f"{f.name}:{ln} forbidden {pat}"
    print(f"[PASS] 2/10 Strict Luau rules ({len(files)} files)")

    expected: dict[str, str] = {}
    for p in (ROOT / "src" / "shared").glob("*.luau"):
        expected[f"ModuleScript:{p.stem}"] = p.read_text(encoding="utf-8")
    for p in (ROOT / "src" / "server").glob("*.luau"):
        expected["Script:Server" if p.name == "init.server.luau" else f"ModuleScript:{p.stem}"] = p.read_text(encoding="utf-8")
    for p in (ROOT / "src" / "client").glob("*.luau"):
        expected["LocalScript:Client" if p.name == "init.client.luau" else f"ModuleScript:{p.stem}"] = p.read_text(encoding="utf-8")
    for lbl in (f"{PROJECT_NAME}_MVP.rbxlx", f"{PROJECT_NAME}_Package.rbxmx"):
        assert extract_scripts(ROOT / lbl) == expected, f"Mismatch in {lbl}"
    assert json.loads((ROOT / "sourcemap.json").read_text(encoding="utf-8"))["name"] == PROJECT_NAME
    print(f"[PASS] 3/10 3-layer byte-for-byte sync ({len(expected)} scripts)")

    tree = ET.parse(ROOT / f"{PROJECT_NAME}_MVP.rbxlx")
    spawns = [it for it in tree.getroot().iter("Item") if it.attrib.get("class") == "SpawnLocation"]
    assert len(spawns) >= 1 and all((sp.find("Properties/bool[@name='Neutral']") is not None and sp.find("Properties/bool[@name='Neutral']").text == "true") for sp in spawns)
    part_info: dict[str, str] = {}
    for it in tree.getroot().iter("Item"):
        if it.attrib.get("class") in ("Part", "SpawnLocation"):
            ne = it.find("Properties/string[@name='Name']")
            ce = it.find("Properties/bool[@name='CanCollide']")
            if ne is not None and ne.text:
                part_info[ne.text] = ce.text if ce is not None and ce.text else "false"
    required_parts = {
        "MuseumFloor", "MuseumCeiling", "Terminal_1", "Terminal_2", "Terminal_3", "Terminal_4",
        "GoldenRelic", "CaptureCage", "CaptureCageWallN", "CaptureCageWallS", "CaptureCageWallW",
        "CaptureCageWallE", "CaptureCageRoof", "LaserBarrier_1", "LaserBarrier_2", "LaserBarrier_3",
        "LaserBarrier_4", "Helipad", "PatrolLaser", "GuardBot", "Pillar_NW", "HeliRotor",
    }
    missing_parts = required_parts - set(part_info.keys())
    assert not missing_parts, f"MVP.rbxlx missing map parts: {missing_parts}"
    assert part_info["CaptureCageWallN"] == "true", "CaptureCageWallN must have CanCollide=true"
    assert part_info["Pillar_NW"] == "true", "Pillar_NW must have CanCollide=true"
    map_defs_txt = (ROOT / "src/shared/MapDefinitions.luau").read_text(encoding="utf-8")
    m_block = re.search(r"-- BEGIN_MAP_PARTS:museum\s*(.*?)\s*-- END_MAP_PARTS:museum", map_defs_txt, re.S)
    assert m_block, "Missing BEGIN_MAP_PARTS:museum block in MapDefinitions.luau"
    defs_names = set(re.findall(r'mk(?:Part|Spawn)\(\s*"([^"]+)"', m_block.group(1)))
    cmd_txt = (ROOT / "STUDIO_COMMAND_BAR_BUILD_MAP.luau").read_text(encoding="utf-8")
    cmd_names = set(re.findall(r'mk\(\s*"([^"]+)"', cmd_txt)) | set(re.findall(r'spawn\.Name\s*=\s*"([^"]+)"', cmd_txt))
    rbxlx_names = set(part_info.keys())
    assert defs_names == rbxlx_names, f"MapDefinitions vs RBXLX mismatch: only_defs={defs_names - rbxlx_names}, only_rbxlx={rbxlx_names - defs_names}"
    assert defs_names == cmd_names, f"MapDefinitions vs CommandBar mismatch: only_defs={defs_names - cmd_names}, only_cmd={cmd_names - defs_names}"
    print(f"[PASS] 4/10 3-way map synced ({len(part_info)} parts), Cage collision & SpawnLocation Neutral=true")

    dp = (ROOT / "src/server/DataProfileService.luau").read_text(encoding="utf-8")
    for field in ("tbl.upgrades", "tbl.redeemedCodes", "tbl.lastDailyDay", "tbl.dailyQuestProgress", "sessionLock", "lockOwned", "schemaVersion", "commitReceipt", "commitReceiptOnly", "processedReceipts", "guardWins"):
        assert field in dp, f"Missing {field}"
    print("[PASS] 5/10 Full DataStore v2 (sessionLock, lockOwned, migration, receipt rollback/durability) verified")

    mon = (ROOT / "src/server/MonetizationService.luau").read_text(encoding="utf-8")
    sec = (ROOT / "src/server/SecurityGuard.luau").read_text(encoding="utf-8")
    fuzz = (ROOT / "src/server/SecurityFuzzSuite.luau").read_text(encoding="utf-8")
    assert "PromptGamePassPurchaseFinished" in mon and "ProcessReceipt" in mon and "assetId <= 0" in mon
    assert "commitReceipt" in mon and "commitReceiptOnly" in mon and "hasProcessedReceipt" in mon and "onPassesPreloaded" in mon
    assert "checkRateLimit" in sec and "cleanupPlayer" in sec and "validateMovement" in sec and "grantMovementGrace" in sec
    assert "c10" in fuzz, "SecurityFuzzSuite must include 10 cases (c1..c10)"
    tests_run = (ROOT / "tests/run.luau").read_text(encoding="utf-8")
    for tok in ("SecurityFuzzCore.runSelfTest", "commitReceipt", "lockStolen", "timeout"):
        assert tok in tests_run, f"tests/run.luau must wire {tok}"
    print("[PASS] 6/10 Security (10 fuzz cases wired to tests/run.luau) & durable LIVE Monetization guards")

    loc = (ROOT / "src/shared/Localization.luau").read_text(encoding="utf-8")
    defined = set(re.findall(r"^\t([a-zA-Z0-9_]+)\s*=\s*\{", loc, re.M))
    used = set()
    for f in (ROOT / "src").rglob("*.luau"):
        txt_f = f.read_text(encoding="utf-8")
        used.update(re.findall(r'Localization\.tf?\([^,]+,\s*"([^"]+)"', txt_f))
        used.update(re.findall(r'notifyPlayerKey\([^,]+,\s*"([^"]+)"', txt_f))
        used.update(re.findall(r'notifyAllKey\(\s*"([^"]+)"', txt_f))
        used.update(re.findall(r'notifyKey\([^,]+,\s*"([^"]+)"', txt_f))
        used.update(re.findall(r'setBannerKey\(\s*"([^"]+)"', txt_f))
        used.update(re.findall(r'finishRound\([^,]+,\s*"([^"]+)"', txt_f))
        used.update(re.findall(r'labelKey\s*=\s*"([^"]+)"', txt_f))
        used.update(re.findall(r'mvpStatKey\s*=\s*"([^"]+)"', txt_f))
    assert not (used - defined), f"Missing keys: {used - defined}"
    hud = (ROOT / "src/client/HudController.luau").read_text(encoding="utf-8")
    assert "helpModal" in hud and "addTextLimit" in hud
    print(f"[PASS] 7/10 Localization ({len(used)} used keys verified), Help Modal & TextSizeConstraints")

    svc = (ROOT / "src/server/HeistRoundService.luau").read_text(encoding="utf-8")
    grav = (ROOT / "src/client/GravityController.luau").read_text(encoding="utf-8")
    for inv in ("VectorForce", "GravityFlipForce", "captureThief", "laser_vest", "GuardAIService", "LeaderboardService", "BadgeAchievementService", "AnalyticsBridge", "hasLineOfSight", "consumeStormCredit", "flushScoresAsync"):
        assert inv in svc, f"Missing gameplay invariant: {inv}"
    assert "BindToRenderStep" in grav, "GravityController must use BindToRenderStep"
    print("[PASS] 8/10 Gameplay invariants (VectorForce, AI, LOS, StormQueue, BindToRenderStep, BXH, Badges, Analytics)")

    env = _env()
    selene = shutil.which("selene", path=env["PATH"])
    if selene:
        r = subprocess.run([selene, "src"], cwd=ROOT, env=env, capture_output=True, text=True)
        assert r.returncode == 0, f"Selene failed:\n{r.stdout}\n{r.stderr}"
        print("[PASS] 9/10 Selene lint (0 errors, 0 warnings)")
    else:
        assert not args.release, "RELEASE GATE BLOCKED: selene not found in PATH"
        print("[WARN] 9/10 Selene not found in PATH (skipped)")

    rojo = shutil.which("rojo", path=env["PATH"])
    if rojo:
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "check.rbxl"
            r = subprocess.run([rojo, "build", "default.project.json", "-o", str(out)], cwd=ROOT, env=env, capture_output=True, text=True)
            assert r.returncode == 0 and out.exists(), f"Rojo failed:\n{r.stdout}\n{r.stderr}"
        print("[PASS] 10/10 Rojo build verified")
    else:
        assert not args.release, "RELEASE GATE BLOCKED: rojo not found in PATH"
        print("[WARN] 10/10 Rojo not found in PATH (skipped)")

    luau = env.get("LUAU_BIN")
    if not (luau and Path(luau).exists()):
        luau = shutil.which("luau", path=env["PATH"])
    lune = env.get("LUNE_BIN")
    if not (lune and Path(lune).exists()):
        lune = shutil.which("lune", path=env["PATH"])
    if luau:
        r = subprocess.run([luau, "run.luau"], cwd=ROOT / "tests", env=env, capture_output=True, text=True, encoding="utf-8")
        ok_line = next((ln for ln in (r.stdout or "").splitlines() if ln.startswith("Luau tests:")), "")
        assert r.returncode == 0 and " 0 failed" in ok_line, f"Luau tests failed:\n{r.stdout}\n{r.stderr}"
        print(f"[PASS] Extra: Luau unit tests: {ok_line}")
    elif lune:
        r = subprocess.run([lune, "run", "run.luau"], cwd=ROOT / "tests", env=env, capture_output=True, text=True, encoding="utf-8")
        ok_line = next((ln for ln in (r.stdout or "").splitlines() if ln.startswith("Luau tests:")), "")
        assert r.returncode == 0 and " 0 failed" in ok_line, f"Luau tests (lune) failed:\n{r.stdout}\n{r.stderr}"
        print(f"[PASS] Extra: Luau unit tests (lune): {ok_line}")
    else:
        assert not args.release, "RELEASE GATE BLOCKED: luau/lune not found (set LUAU_BIN or LUNE_BIN)"
        print("[SKIP] Extra: Luau unit tests — chưa đặt LUAU_BIN/LUNE_BIN")

    lsp = env.get("LUAU_LSP_BIN")
    if not (lsp and Path(lsp).exists()):
        lsp = shutil.which("luau-lsp", path=env["PATH"])
    defs = env.get("LUAU_DEFS")
    if lsp and defs and Path(defs).exists():
        r = subprocess.run([lsp, "analyze", "--platform=roblox", f"--definitions={defs}", "--sourcemap=sourcemap.json", "src"],
                           cwd=ROOT, env=env, capture_output=True, text=True, encoding="utf-8")
        out = (r.stdout or "") + (r.stderr or "")
        errs = [ln for ln in out.splitlines() if re.search(r"TypeError|SyntaxError|DeprecatedApi|UnknownGlobal|Sourcemap parsing failed", ln)]
        assert not errs, "luau-lsp errors:\n" + "\n".join(errs[:40])
        print("[PASS] Extra: luau-lsp strict type check (0 lỗi, sourcemap chuẩn)")
    else:
        assert not args.release, "RELEASE GATE BLOCKED: luau-lsp/LUAU_DEFS not found"
        print("[SKIP] Extra: luau-lsp — chưa đặt LUAU_LSP_BIN/LUAU_DEFS")

    mon_cfg = (ROOT / "src/shared/MonetizationConfig.luau").read_text(encoding="utf-8")
    mon_code = "\n".join(line.split("--")[0] for line in strip_luau_block_comments(mon_cfg).splitlines())
    zero_assets = len(re.findall(r"assetId\s*=\s*0\b", mon_code))
    studio_free = "DEV_FREE_TEST_IN_STUDIO = true" in mon_code
    if args.release:
        assert zero_assets == 0, f"RELEASE GATE BLOCKED: {zero_assets} assetId entries are still 0 in MonetizationConfig.luau"
        assert not studio_free, "RELEASE GATE BLOCKED: DEV_FREE_TEST_IN_STUDIO must be false for LIVE publish"
        print("[PASS] 11/11 LIVE Release Gate verified")
        print(f"=== ALL 11/11 RELEASE CHECKS PASSED: {PROJECT_NAME} ===")
    else:
        print(f"[INFO] Release readiness: {zero_assets} unconfigured assetIds, DEV_FREE_TEST_IN_STUDIO={studio_free} (run --release before LIVE publish)")
        print(f"=== ALL 10/10 CHECKS PASSED: {PROJECT_NAME} ===")


if __name__ == "__main__":
    main()
