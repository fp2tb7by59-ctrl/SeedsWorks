# SeedWorks — code map

Swift Playground iPad game (SwiftUI + SceneKit, no external assets).
Open `SeedWorks.swiftpm` in Swift Playground and Run.
`paste-in-version/` holds the same Swift files for manual pasting.

## Files

| File | What lives there |
|---|---|
| `SeedWorks.swiftpm/App.swift` | App entry point. |
| `SeedWorks.swiftpm/Package.swift` | Swift Playground manifest (iOS 17.5, Swift 5 mode). |
| `SeedWorks.swiftpm/ContentView.swift` | Scene view, clean HUD (exact positions, no full-screen layers), hotbar, action buttons. |
| `SeedWorks.swiftpm/JoystickView.swift` | Movement joystick. |
| `SeedWorks.swiftpm/CraftingPanelView.swift` | Crafting panel + recipe cards. |
| `SeedWorks.swiftpm/MapTalkViews.swift` | Map panel + villager talk panel. |
| `SeedWorks.swiftpm/MenuViews.swift` | Menu + pause overlays. |
| `SeedWorks.swiftpm/SettingsView.swift` | Settings panel + settings load/save/apply. |
| `SeedWorks.swiftpm/GameTypes.swift` | Helpers, seeded RNG, resources, node kinds. |
| `SeedWorks.swiftpm/BuildingTypes.swift` | Building kinds + costs/power, game phase, chunk keys. |
| `SeedWorks.swiftpm/EntityTypes.swift` | Live objects: resource nodes, buildings, robots, enemies, lairs, belt items, villagers, quests, recipes. |
| `SeedWorks.swiftpm/GameModel.swift` | Game state (`GameModel` ObservableObject), inventory, power/storage, objectives. |
| `SeedWorks.swiftpm/GameLifecycle.swift` | Start/continue/reset world, pause, saving to UserDefaults. |
| `SeedWorks.swiftpm/GameWorld.swift` | Scene setup, player/core models, shape helpers. |
| `SeedWorks.swiftpm/ChunkGen.swift` | Chunk streaming + seeded world generation (biomes, ponds, lairs). |
| `SeedWorks.swiftpm/ResourceVisuals.swift` | Resource and tree visuals. |
| `SeedWorks.swiftpm/EntityVisuals.swift` | Building, robot, enemy, lair and villager visuals. |
| `SeedWorks.swiftpm/GameActions.swift` | Harvesting, build ghost preview. |
| `SeedWorks.swiftpm/Placement.swift` | Placement validation, extractor facing rules. |
| `SeedWorks.swiftpm/MachineUpdate.swift` | Build confirmation, machine production timers. |
| `SeedWorks.swiftpm/GameRobots.swift` | Helper/fighter robot behaviour. |
| `SeedWorks.swiftpm/GameSaveTypes.swift` | Codable save-data structs. |
| `SeedWorks.swiftpm/GameCombat.swift` | Conveyor transport (belt chaining + item delivery). |
| `SeedWorks.swiftpm/Combat.swift` | Player attack/jump, enemy AI, fighter robots, damage/death/lair clearing. |
| `SeedWorks.swiftpm/GameCrafting.swift` | Recipe list, crafting rules (table required, tool tiers), demolish with refund. |
| `SeedWorks.swiftpm/GameVillagers.swift` | Villagers moving in as the base grows, wandering, daily quests + rewards. |
| `SeedWorks.swiftpm/GameUpdate.swift` | Per-frame tick: movement + limb swing, camera (explicit world-up), day cycle, chunk streaming, autosave. |

## Systems at a glance

- **World**: endless 44 m chunks, radius 2 streaming around the player.
  Deterministic RNG from `seed + chunk coords` (`chunkSeed`), so the same
  seed always generates the same world. Chunk (0,0) is centred on the Core.
  Biomes: forest / meadow / desert / rocky; ponds, cacti, mushrooms;
  crystal far from spawn; enemy lairs (~1 in 5 chunks beyond 55 m)
  guarding Rich Crystal Rocks.
- **Building**: ghost preview snapped to a 2 m grid, green/red base plate,
  validity hints (cost, overlap, required resource within 9 m).
  Most things are crafted at a **Crafting Table**; cost is paid on CONFIRM.
- **Machines**: extractors/miner/drill produce on timers; refinery converts
  ore to plates/wire; Big Chest +300; COAL generator +800 main power, solar +1 weak; low power slows
  machines to 30%. Output rides **conveyor belts** (nearest belt, chains
  belt-to-belt, delivers to Core/nearest Big Chest) when a belt is nearby.
  A belt pointing away from a Big Chest pulls stored items out of it.
  Extractors must FACE their resource (front arrow) or they pause.
- **Robots**: helpers seek/harvest/deliver (roam or base-only mode);
  fighters follow in formation or guard the base and auto-attack.
- **Enemies**: lair colonies patrol/chase/attack player and robots;
  health bars, loot, lair-clear bonus; cleared state and remaining
  guard counts are saved.
- **Villagers**: bed+room+wish, cap grows with Core level (max 6),
  wander, and give a daily quest each (deliver/harvest/build/refine/
  defeat/clear lair) with rewards. Quests reset each real-world day.
- **Tools/upgrades**: axe/pickaxe/sword tiers, armor, swift boots,
  big backpack, repair kit — crafted at the table.
- **Save**: UserDefaults JSON (`SeedWorksSaveV1`), autosave every 20 s.
  New fields are optional so older saves still decode.

## Conventions (learned the hard way)

- Never bare `.pi` — always `Float.pi` (Swift Playground ambiguity error).
- Camera always `look(at:up:localFront:)` with up `(0,1,0)` or it rolls.
- Never replace the SCNScene or the camera node; rebuild inside the
  scene and reuse the same camera node forever. SwiftUI may skip
  `updateUIView` when the representable's inputs look unchanged, so a
  new camera node leaves the screen looking through the old one
  (v4/v5/v5.1 bugs). Pass `sceneVersion` into GameSceneView.
- `isBlocked` means inside a collider; open ground is never blocked
  (inverted returns once trapped the player around spawn, v5.2).
- World generation RNG streams must be independent of gameplay state,
  or lairs/resources shift when chunks reload.
- HUD controls use exact `.position(...)`; full-screen frames/stacks
  swallow joystick and camera touches.
- Camera drag is right-side only; joystick is the topmost control.
- Break up dense expressions; audit helper argument labels at every
  call site before sending a version (no local Swift toolchain —
  the iPad is the compiler).
- Keep every Swift file small (target under ~400 lines): Swift
  Playground builds each file as a thunk with a 30-second limit
  (v3 timed out at 886/945 lines); smaller files also compile faster
  in parallel (v5.3 split the six biggest files).
- Each sent version: copy files to `paste-in-version/`, zip, `unzip -t`,
  git commit + tag `vN`, update `PROJECT_LOG.md`, push to GitHub.

- `TreeFarm.swift` — tree seeds, planting on 3m farm grid, growth.

- `Connections.swift` — strict port/belt-chain connection system.

- `PowerSystem.swift` — wired power (strong Core/coal vs weak solar),
  repeaters, generator fuel, Battery charge/drain/wireless 12m
  coverage, lamp light capping, wire visuals.
- `Progression.swift` — eras/Core levels/objective chain/landmarks.
- `Contracts.swift` — contract board + villager jobs.
