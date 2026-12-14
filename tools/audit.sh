#!/bin/bash
# SeedWorks 3x audit before every push (Mark's rule, 2026-12-14).
# 1) Real Swift compiler parse of every file.
# 2) Real typecheck of all game-logic files against stub iOS modules.
# 3) Duplicate-declaration scan (the v6 bug: a spliced file duplicated
#    ~150 lines; balance checks cannot see that, the compiler can).
set -e
SWIFT="${SWIFT:-$HOME/workspace/tools/swift-6.0.3-RELEASE-ubuntu24.04/usr/bin/swiftc}"
cd "$(dirname "$0")/.."
STUBS="$(mktemp -d)"
for m in UIKit SceneKit Combine SwiftUI; do
  "$SWIFT" -emit-module -module-name "$m" -I "$STUBS" "tools/stubs/$m.swift" -o "$STUBS/$m.swiftmodule"
done
echo "AUDIT 0: overflow guard (Mark rule: no file over 400 lines)"
for f in SeedWorks.swiftpm/*.swift; do
  lines=$(wc -l < "$f")
  if [ "$lines" -gt 400 ]; then echo "OVERFLOW: $f has $lines lines"; exit 1; fi
done
echo "AUDIT 1/3: parse"
for f in SeedWorks.swiftpm/*.swift; do
  [ "$(basename "$f")" = Package.swift ] && continue
  "$SWIFT" -parse "$f"
done
echo "AUDIT 2/3: typecheck game logic"
{ sed -n '1,4p' SeedWorks.swiftpm/SettingsView.swift; awk '/^extension GameModel/{f=1} f' SeedWorks.swiftpm/SettingsView.swift; } > "$STUBS/SettingsExt.swift"
"$SWIFT" -typecheck -I "$STUBS" \
  SeedWorks.swiftpm/GameTypes.swift SeedWorks.swiftpm/BuildingTypes.swift \
  SeedWorks.swiftpm/EntityTypes.swift SeedWorks.swiftpm/GameSaveTypes.swift \
  SeedWorks.swiftpm/GameModel.swift SeedWorks.swiftpm/GameLifecycle.swift \
  SeedWorks.swiftpm/GameWorld.swift SeedWorks.swiftpm/ChunkGen.swift \
  SeedWorks.swiftpm/ResourceVisuals.swift SeedWorks.swiftpm/EntityVisuals.swift SeedWorks.swiftpm/CharacterVisuals.swift \
  SeedWorks.swiftpm/GameActions.swift SeedWorks.swiftpm/Placement.swift \
  SeedWorks.swiftpm/MachineUpdate.swift SeedWorks.swiftpm/GameCombat.swift \
  SeedWorks.swiftpm/Combat.swift SeedWorks.swiftpm/GameRobots.swift \
  SeedWorks.swiftpm/GameCrafting.swift SeedWorks.swiftpm/GameVillagers.swift \
  SeedWorks.swiftpm/GameUpdate.swift SeedWorks.swiftpm/TreeFarm.swift SeedWorks.swiftpm/Connections.swift SeedWorks.swiftpm/PowerSystem.swift SeedWorks.swiftpm/NewMachineVisuals.swift SeedWorks.swiftpm/Achievements.swift SeedWorks.swiftpm/DayNight.swift SeedWorks.swiftpm/Weather.swift SeedWorks.swiftpm/TechBlueprintCaveTrain.swift SeedWorks.swiftpm/Animals.swift SeedWorks.swiftpm/Worlds.swift SeedWorks.swiftpm/Progression.swift SeedWorks.swiftpm/Contracts.swift "$STUBS/SettingsExt.swift"
echo "AUDIT 3/3: duplicate declarations"
python3 - <<'PY'
import pathlib, re, collections, sys
decls = collections.defaultdict(list)
for p in sorted(pathlib.Path('SeedWorks.swiftpm').glob('*.swift')):
    for i, l in enumerate(p.read_text().splitlines(), 1):
        m = re.match(r'\s+(?:private\s+)?func\s+(\w+)\s*\(([^)]*)\)', l)
        if m:
            labels = tuple(re.findall(r'(?:^|,)\s*(\w+)\s*:', m.group(2)))
            decls[(m.group(1), labels)].append(f"{p.name}:{i}")
dups = {k: v for k, v in decls.items() if len(v) > 1}
for k, v in dups.items():
    print("DUPLICATE", k, v)
sys.exit(1 if dups else 0)
PY
echo "ALL 3 AUDITS CLEAN"
