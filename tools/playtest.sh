#!/bin/bash
# Headless playtest: compile the real game logic with stub iOS modules
# into a runnable program and let a bot play it (Mark asked Luna to
# playtest, 2026-12-14). Catches runtime bugs the audit cannot.
set -e
SWIFT="${SWIFT:-$HOME/workspace/tools/swift-6.0.3-RELEASE-ubuntu24.04/usr/bin/swiftc}"
cd "$(dirname "$0")/.."
OUT="$(mktemp -d)"
python3 - "$OUT" <<'PY'
import pathlib, re, sys
out = pathlib.Path(sys.argv[1])
logic = "GameTypes BuildingTypes EntityTypes GameSaveTypes GameModel GameLifecycle GameWorld ChunkGen ResourceVisuals EntityVisuals CharacterVisuals NewMachineVisuals GameActions Placement MachineUpdate GameCombat Combat GameRobots GameCrafting GameVillagers GameUpdate TreeFarm Connections PowerSystem Achievements DayNight Weather TechBlueprintCaveTrain Animals Worlds Progression Contracts".split()
for name in logic:
    s = pathlib.Path(f"SeedWorks.swiftpm/{name}.swift").read_text()
    s = re.sub(r'import (UIKit|SceneKit|Combine|SwiftUI)\n', '', s)
    (out / f"{name}.swift").write_text(s)
for m in ["UIKit", "SceneKit", "Combine"]:
    s = pathlib.Path(f"tools/stubs/{m}.swift").read_text()
    s = re.sub(r'import \w+\n', '', s).replace("public ", "")
    (out / f"Stub{m}.swift").write_text("import Foundation\n" + s)
lines = pathlib.Path("SeedWorks.swiftpm/SettingsView.swift").read_text().splitlines()
ext = "\n".join(lines[0:4] + lines[133:])
ext = re.sub(r'import (UIKit|SceneKit|Combine|SwiftUI)\n', '', ext)
(out / "SettingsExt.swift").write_text(ext)
PY
cp tools/playtest-main.swift "$OUT/main.swift"
"$SWIFT" -o "$OUT/playtest" "$OUT"/*.swift
timeout 180 "$OUT/playtest"
