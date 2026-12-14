# SeedWorks — project memory & checkpoints

Mark asked (2026-12-13) for a new Swift game for iPad / Swift Playground
(no Mac): resources, machines, robots, 3D, joystick character, buildable
extractors for trees/stone/minerals, refineries, storage, big explorable
world with seed generation. This is a separate game from Dead Factory;
do not overwrite that project.

## How to work on this project
- Swift Playground on iPad only. Package.swift mirrors the proven
  Dead Factory manifest (`swiftLanguageModes: [.v5]`, iOS 17.5).
- Never use bare `.pi`; always `Float.pi`. Camera uses explicit
  world-up `look(at:up:localFront:)` with up (0,1,0).
- Before sending: copy Swift files to `paste-in-version/`, zip
  `SeedWorks.swiftpm paste-in-version README.md`, `unzip -t`, commit, tag.
- No Swift toolchain on Luna's machine: static audit only, Mark's iPad
  is the real build test. Ask for a screenshot of the first error.

## v1 (sent 2026-12-13, awaiting on-device confirmation)
- Endless seeded chunk world (44 m chunks, radius 2 streaming,
  deterministic SplitMix-style RNG from seed + chunk coords; biomes:
  forest/meadow/desert/rocky; crystal only >75 m from spawn;
  harvested amounts remembered per node id, pruned when untouched).
- Third-person character, left joystick, drag-orbit camera, zoom,
  sprint, slide-along collision, harvest button with nearby prompt.
- Build ghost preview snapped to 2 m grid, green/red base plate,
  validity hints (cost, overlap, required resource within 9 m),
  Rotate + CONFIRM, stays selected for repeat placement.
- Machines: Lumber Extractor, Stone Miner, Mineral Drill (output =
  nearest mineral), Refinery (2 iron ore→plate, 1 copper ore→2 wire),
  Storage Silo (+200), Solar Panel (+25 power), Conveyor (+50% speed
  to machines within 8 m), Helper Robot (seeks/harvests 5/delivers to
  Core or nearest Silo, robots spread across targets).
- Power: Core 35 + solar; overuse slows machines to 30%.
- Objective chain with rewards, day cycle, autosave to UserDefaults
  (seed, inventory, buildings, robots, player, objectives, node amounts).
- Files: App, ContentView, GameTypes, GameModel, GameWorld,
  GameActions, GameUpdate (~2,700 lines).

## v2 (sent 2026-12-13, awaiting on-device confirmation)
- Mark reported: player cannot move; wanted Minecraft-style UI, conveyor
  belts, better player model, enemy colonies with lairs guarding special
  material rocks, fighter robots, better joystick.
- Movement fix: v1 HUD full-screen stacks likely covered the joystick.
  v2 look-drag is right-side only, decorative HUD is hit-test disabled,
  joystick is the topmost control, bigger (154pt), deadzone, push fully
  to sprint. Also fixed chunk centring (chunk 0 now centred on Core, so
  starter resources really are around spawn).
- Minecraft-style UI: hotbar (Hand + 8 machines), hearts, crosshair,
  square panels, resource slots top, inventory grid (all machines incl.
  Fighter), round Harvest/Attack/Jump/zoom buttons right.
- Player model: blocky head with hair/cap/face, jacket/pockets/belt,
  backpack with tanks, swinging arms/legs, jump.
- Conveyors really transport: machine output rides nearest belt, chains
  belt-to-belt (max 8), delivers to Core/nearest Silo; animated stripes.
- Enemy lairs: ~1 in 5 chunks beyond 55m has a colony (3-5 rusty mech
  guards, brute in larger colonies) around a Rich Crystal Rock (30
  crystal), totem/banner/spikes/scorched ring. Guards patrol, chase and
  attack player/robots; health bars, loot, lair-clear bonus (+4 crystal,
  +2 plates), cleared state + remaining guards saved. Player health,
  regen, death respawn at Core dropping some wood/stone.
- Fighter Robots: follow in formation, auto-attack enemies, health,
  can be destroyed; buildable from Inventory.
- Save format extended with optional fields so v1 saves still decode.

## v3 (sent 2026-12-13, awaiting on-device confirmation)
- Mark screenshot: camera stuck top-down, player hidden behind tree.
  Cause: v2 HUD full-screen frames swallowed camera drag. Fix: HUD now
  exact .position layout, zero full-screen frames, camera drag right
  side, lower default pitch, 🎥 reset-camera button, glowing ring at
  player feet.
- Mark direction: NO tower defense. Yes crafting, more world, villagers
  with daily quests (Stardew-style, more villagers as base grows),
  QoL. Clean UI; most crafting at a Crafting Table.
- Clean screen: objective top-left only, hotbar = Hand/Table/Axe/Pick/
  Sword, resource counts moved into crafting panel, hearts+power above
  hotbar, Craft/Map/Camera/Pause top-right.
- Crafting Table building; recipes: all machines/robots (place ghost,
  pay on confirm), axe/pickaxe/sword tiers (yield/damage), armor, swift
  boots, big backpack, repair kit. Table required within 7m.
- Villagers: 1 + 1 per 5 buildings (max 6), named, wander base, daily
  quests (deliver/harvest/build/refine/defeat/clear lair) with rewards,
  quest marker, talk panel; quests saved, reset each real day.
- World: ponds with reeds, desert cacti, forest mushrooms.
- QoL: minimap panel, demolish nearest (half refund), helper/fighter
  robot mode toggles, haptic on craft.
- Code pushed to GitHub: github.com/fp2tb7by59-ctrl/SeedsWorks (public,
  created by Mark 2026-12-13) with CODE_MAP.md as Luna's durable code
  map; push every new version there too.

## v3.1 (sent 2026-12-13, awaiting on-device confirmation)
- Mark screenshot: "SeedWorks Crashed - Timed out waiting for a thunk
  to build after 30.0 seconds", slow to load. Cause: ContentView.swift
  886 lines and GameWorld.swift 945 lines exceeded Swift Playground's
  per-file build limit.
- Fix, no gameplay change: split ContentView into ContentView (442) +
  CraftingPanelView + MapTalkViews + MenuViews; split GameWorld into
  GameWorld (206) + ChunkGen + EntityVisuals. Largest file now
  GameTypes 566. Rule: keep files under ~550 lines.
- Pushed to GitHub SeedsWorks as usual.

## v4 (sent 2026-12-13, awaiting on-device confirmation)
- v3.1 RUNS on Mark's iPad (screenshot: clean UI, player at Core).
  Bug: joystick moved player on map but not on screen. Cause: resetWorld
  replaced the SCNScene object; SCNView kept showing the old scene while
  the game updated the new one. Fix: rebuild inside the same scene
  (setupScene clears root children); never assign scene = SCNScene().
- Player improved: scarf, goggles on cap, cap logo, cheeks, reflective
  stripe, belt pouches, gloves, knee pads, boot soles, backpack pocket,
  bedroll, antenna with glowing tip.
- Trees: pine/oak/birch/blossom species by seed, roots, branches,
  clustered canopies, fruit, base bushes.
- Landscape: mountains + clouds backdrop travelling with player, dirt
  clearing + path at Core, more ground patches, bushes/flowers/grass.

## v5 (sent 2026-12-13, awaiting on-device confirmation)
- v4: player moves but camera does not follow. Cause: SCNView kept its
  old pointOfView (removed camera node) after world rebuild. Fix:
  updateUIView always reassigns pointOfView to model.cameraNode;
  sceneVersion bump forces the refresh.
- Settings section (menu + pause): camera sensitivity, camera distance,
  invert look, crosshair, shadows, high quality (60fps+AA), reset
  settings, delete saved world. Persisted in UserDefaults.
- Faster load: initial chunks 9 -> 5 (rest stream in), fewer ground
  patches/decor, sphere segments 14 -> 10.
- Full code audit (Mark request) folded into v5: independent RNG streams
  (lairs/resources no longer shift on chunk reload), stuck-escape
  collision, continue loads world once, delete-save sticks, robot cargo
  + belt items saved, partial robot delivery, fog reveals backdrop,
  cached machine animation nodes + shared materials, refinery alternates
  iron/copper, local-midnight quest reset, dead code removed, GameTypes
  and GameActions split under the size limit.

## v5.1 (sent 2026-12-13, awaiting on-device confirmation)
- v5 build error: global costText(for:) collided with instance
  costText properties. Renamed helper to formatCostText; scanned for
  other global/member name collisions (none).

## v5.2 (sent 2026-12-13, awaiting on-device confirmation)
- v5.1 built and ran, but camera STILL did not follow. Root cause:
  setupScene created a NEW cameraNode on every world rebuild, and
  SwiftUI skipped updateUIView because GameSceneView's inputs looked
  unchanged (same model object; sceneVersion was published but never
  read in the view body), so pointOfView stayed on the old removed
  camera. The v5 "reassign in updateUIView" fix never got a chance
  to run. Fix, three layers: (1) never replace cameraNode - reuse the
  same node for the life of the game, create its SCNCamera once;
  (2) GameSceneView now takes sceneVersion as an input so a rebuild
  forces updateUIView; (3) updateCamera re-adds cameraNode to the
  scene graph if it ever has no parent. Rule: nodes the SCNView holds
  (pointOfView) must never be recreated.

## v5.3 (sent 2026-12-13, awaiting on-device confirmation)
- v5.2 CONFIRMED by Mark: camera follows now ("Yeah, better now").
- New bug: cannot leave spawn area. Cause: isBlocked returns were
  inverted (open ground = blocked, inside a collider = free), so the
  player was trapped in a bubble around Core/resources. Fixed;
  canStand stuck-escape still works for saved overlaps.
- Mark: compile takes too long, clean code more. Split the six
  biggest files (GameModel 535, GameTypes 517, ChunkGen 484,
  ContentView 467, GameCombat 405, GameActions 399) into smaller
  files; largest file now ContentView 397, most under 300, so Swift
  Playground's per-file thunks build faster in parallel. No gameplay
  change from the splits; brace balance + duplicate-type audit clean.

## v6 (sent 2026-12-14, awaiting on-device confirmation)
- Mark confirmed v5.3 "a little better" (can explore). Requests:
  extractors must face their resource; Craft button -> Inventory
  (craft table by hand, rest at table); silo -> big chest with
  conveyor/robot input+output; building materials incl. roofs;
  check code 3 times before pushing; ideas welcome.
- Extractors: facedResource() cone check (front = local +Z, glowing
  ground arrow), placement hint says rotate to face, production
  pauses when nothing faced, ghost starts facing camera direction.
- Inventory: top button 📦 Inventory; away from table shows resources
  + Craft Crafting Table only; near table shows Machines/Building/
  Tools/Upgrades tabs. Hotbar Table slot removed.
- Big Chest (storage kind, save-compatible): +300, chest visual with
  in/out ports; belts/robots deliver in; belt pointing away pulls
  stored items out every 3s (capacity + direction guards).
- Building pieces: floor, wall, window wall, door (open, walkable),
  roof, fence. Tile on 2m grid, floor/roof layer with walls, machines
  can sit on floors; walls/windows/fences block, floor/door/roof don't.
- Checked 3x as asked: (1) balance/dup/size scan caught a missing
  brace in BuildingTypes; (2) call-site + exhaustive-switch scan;
  (3) independent audit - no compile errors, 3 logic issues fixed
  (chest belt limbo, floors blocking machines, duplicate layers).
  Placement.swift split out to keep files small.
- Ideas offered to Mark: villager beds/houses, chest filters,
  extractor upgrades, lamp post, stairs/second floor.

## v6.1 (sent 2026-12-14, awaiting on-device confirmation)
- Mark: v6 has "a lot of errors", audit 3 times EVERY push.
- Root cause found by installing a real Swift compiler: a scripted
  edit spliced ~150 duplicated lines into Placement.swift (anchor
  matched an earlier occurrence), causing redeclaration errors.
  Balance/call-site/review checks cannot see duplicates.
- Fix: Placement.swift rebuilt from the intact copy (118 lines).
- Permanent fix: tools/audit.sh runs before every push - (1) swiftc
  -parse all files, (2) swiftc -typecheck all game-logic files
  against stub iOS modules in tools/stubs/, (3) duplicate-declaration
  scan. All 3 clean for v6.1. UI files remain parse-only.

## v7 (sent 2026-12-14, awaiting confirmation)
- Mark played v6.1 (launch crash resolved) and asked: building
  pieces connect + micro adjuster; harvest counts only when
  delivered to chest by belt or by hand; belts easy to connect;
  description/blueprint menu in inventory; tools not in hotbar
  until crafted (punch trees first, different tool UI); tree
  seeds to plant organized tree farms.
- Snap: belts snap to nearby belt end+rotation, pieces snap beside
  nearby piece aligned; micro-adjust nudge 0.5m (◀▶▲▼⟲), offset
  after snap. Conveyor pair gap 3.0.
- Buffer: produceResource no-belt -> building.buffer (cap 10,
  crate visual grows), Harvest collects by hand, belt delivery
  counts. Buffer saved.
- Guide: BuildingKind.blueprint + 📖 Guide toggle in panel.
- Hotbar: empty dark slots until crafted, then framed + tier stars.
- Seeds: ResourceKind.treeSeed, 35% drop punching trees, plant
  snaps 3m grid (rows), grows ~3min, saved (plantedTrees +
  grown saved as growth 1), unloadChunk skips planted-.
- Trees: apple/palm/sequoia added (pine/oak/birch/blossom kept).
- New file TreeFarm.swift (added to audit.sh). Audit 3x clean
  after every chunk.

## v8 (sent 2026-12-14, awaiting confirmation)
- Mark's 12-point list. Belt arrow in planning; erase button near
  building (half back); protective sphere r30 (enemies attack
  player+machines outside, building HP); hotbar hidden in build
  mode; blueprint layout drawings in Guide; strict connections
  (Connections.swift: output/input ports, beltPath nil if chain
  ends nowhere - no delivery without proper connection, verified
  snap math in Python for 24 rotations); refinery green input /
  orange output, ore+coal inputs, hand-feed; robots expensive +
  battery + charging station required first + settings button;
  coal ore/nodes, generator (coal belt/hand, +60, burns 1/20s),
  wires+repeaters (PowerSystem.swift, unpowered machines stop),
  power bar HUD; villagers bed+room+wish; chest filters; extractor
  upgrades expensive Lv2/3; lamp posts (real light), stairs, stone
  wall/floor, bed.
- Audit 3x clean after every chunk. EntityVisuals 513 lines.

## v9 (sent 2026-12-14, awaiting confirmation)
- Mark: playtest it, improve systems, more machines, cooking,
  achievements. Built headless playtest harness tools/playtest.sh
  (compiles real logic + stubs, bot plays). 24 checks PASS.
  Bugs found by playtest: belt item teleported to storage when
  destination demolished (now waits), cookMeal used nearest
  building of any kind (now nearest campfire/stove).
- Cooking/hunger/apples/meals, 18 achievements + rewards,
  sawmill/planks (bed cost), crusher, sprinkler, start empty.

## v10 (sent 2026-12-14, awaiting confirmation)
- Mark asked for swarm of sub bots to do every test. 5 bots:
  runtime playtest (27 checks, 2 bugs), static audit (clean,
  file-size warning), balance sim, save compat (v6-v8 decode OK),
  performance. All actionable findings fixed (see README v10).
  Playtest harness now 26 checks ALL PASS incl. swarm regressions.

## v11 (sent 2026-12-14, awaiting confirmation)
- Day/night cycle DayNight.swift, solar daylight scaling, sleep
  in beds. Playtest: solar noon 95 vs night 45, sleep heals/skips.

## v12 (sent 2026-12-14, awaiting confirmation)
- Controls redesign: custom Material-inspired HudStyle, SF Symbol
  icons instead of emojis on controls, circular joystick, pill
  context chips, FAB attack button. Frames/positions unchanged.

## v13 (2026-12-14)
- Weather/seasons, fishing, beekeeping, villager market.

## v14 (sent 2026-12-14, awaiting confirmation)
- Tech tree, blueprint stamp, caves, trains. All 8 ideas done.

## v15 (sent 2026-12-14, awaiting confirmation)
- Gear Crafter, gear/wool/gold costs, gold ore+bars, sheep/wool, 4 armor types.

## v16 (sent 2026-12-14, awaiting confirmation)
- Mark: "do it all" progression rework + coal is MAIN power, solar
  really weak (hundreds needed), Battery for far lights/no long wire.
- Eras 1-5 = Core levels (Survival/Automation/Industry/Village/
  Expedition), recipe gating with locked cards, grandfathering:
  Core level derived from buildings owned on load, objective
  recomputed from state (old index never sends advanced players
  back). Core bundles use current-era goods (no deadlocks);
  benefits: sphere 30->46m, +150 storage/level, villager cap
  2->6, Core power 60->220, dome/ring/crystal scale.
- Objective chain fixed: harvest/table/lumber/stone/COAL
  generator/belt+chest/Core2/drill/refinery/Core3/gear/charging+
  robot/Core4/villager/fighter+lair/research/Core5/cave-or-train.
- Power x10 uses (extractor 50, drill/refinery 100, gear 70,
  lamp 10, belt 5, robot 30/50); generator +800 burns 1 coal/12s
  (drill 1 coal/5s sustains ~2); solar +1 noon/0 night, cheap
  (4 wood/2 stone/1 copper), Solar Mk2 +1 more, Solar Array +2
  more (max +4, still weak); Core trickle 60+. Unpowered-by-design
  machines (beehive) no longer slow on grid overload.
- Battery (Industry, 4 plate/8 wire/1 gear): charge 0-1000,
  +25/s wired to strong Core/coal points, +0.5/s/panel solar
  trickle within 12m; powers lamps/machines in 12m wirelessly,
  drain = load*0.15/s (lamp ~11min full), charge bar + nearby %,
  charge saved, unpowered lamps stay dark (capLights).
- Contracts: 3 active finished-goods deliveries, tier scaling,
  coins + occasional crystal, persisted. Villager jobs Farmer/
  Cook/Miner/Trader with passive effects, persisted, talk-panel
  buttons. Tech branches: Fast Belts vs Strong Extractors
  (extractorMk2 id kept), Coal Efficiency (+1000, 18s burn) vs
  Solar Array (needs Solar Mk2), Robot Hauler (+12 carry) vs
  Robot Miner (faster harvest); Core prerequisites; old saves
  owning both rivals keep both. Deep Drill now actually works.
- Landmarks: Ancient Grove/Crystal Spire/Gold Canyon/Sunken Ruin
  deterministic 135-185m, rich 3x nodes in chunk gen, discovery
  +150 coins/+3 crystal, saved ids, Guide/Map direction hint.
- Save: coreLevel/contracts/contractsCompleted/villagerJobs/
  discoveredLandmarks + building charge/inputGold, all optional;
  playtest strips v16 keys and verifies v15 save loads.
- Audit 3x clean; playtest extended with v16 checks (power
  numbers, battery far lamp/drain/charge, era gating +
  grandfathering, objective remap/order, Core upgrade, contract,
  tech branches, jobs/trader, landmarks, save + old-save compat).

## v17 (sent 2026-12-14, awaiting confirmation) - swarm playtest fixes
- Generator double-timer bug (burned coal 2x fast) fixed.
- Cave save stranding, train cart respawn on load, resetWorld
  gaps (armor/blueprint/sheep/ponds), pond leak per chunk.
- Blueprint paste charges only placed pieces, no cave portal copy.
- Objective high-water mark; grandfather from tech/armor/jobs.
- Battery load sharing + gentler drain; robot mixed cargo fixed;
  hand-feed gold; Deep Drill 3%; Fast Belts boosts belt-fed
  machines; Miner job buffed; market sells coal/wool/gear;
  small-shape shadows off; audit slice by marker.

## v18 (sent 2026-12-14, awaiting confirmation) - main menu + worlds
- New Material main menu: world list cards (name/seed/day/Core/
  difficulty), Play, delete with confirm step, create panel.
- World settings: name, seed random/typed, difficulty
  Peaceful/Normal/Hard (damage x0/x1/x1.6), day length 2-30min,
  weather/seasons on-off, starter kit, Creative (free building,
  all eras, no hunger).
- Multiple worlds each own save slot; old single save migrates
  to "My World" automatically. Pause menu restyled, no emojis.

## v18.1 (sent 2026-12-14) - type-check timeout fix
- Split MenuViews (333->182) into CreateWorldView + PauseView;
  extracted ContextButtonsView from ContentView (500->453).

## v18.2 (sent 2026-12-14) - more type-check splits
- HUD top/controls extracted (ContentView 453->291); Guide tab
  extracted (CraftingPanel 350->208). All UI files <300 lines.

## v19 (sent 2026-12-14) - grid, belts, graphics (Mark 11 points)
- Overflow guard in audit.sh (no file >520 lines).
- Black text in world name/seed fields. Micro-adjust deleted,
  rotation 90-degree steps. Wanderers roam outside sphere.
- Sheep body stays when sheared; sheep can be hunted.
- Belt arrow ghost-only; corner belts snap+validate; belt half
  2.0/port 2.0 so chains/corners/ports share 2m grid.
- Invisible grid: buildings/pieces/belts/resources/planted trees
  all on 2m lattice; ground checker aligned to grid.
- Animation stops unpowered. Coal Extractor (era 1, face coal).
- Creative: all eras unlocked + free. Wires sag, thinner, capped.
- Inventory resource grid 9x2 fits panel, SF Symbol custom icons.
- Graphics: stronger sun/weaker ambient, fog depth, checker ground.

## v19.1 (sent 2026-12-14) - symbolName fix + compile speed
- Root cause: symbolName/symbolColor were nested inside title var
  (brace), so ResourceKind had no such members on iPad. Fixed;
  playtest now probes resource icons so audit catches this class.
- Swarm compile audit: EntityVisuals 519->323 (CharacterVisuals
  split), GuideView body 145->21 (5 section structs). Overflow
  guard tightened 520->400 lines; biggest file now 381.
