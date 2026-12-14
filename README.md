# SeedWorks — iPad Swift Playground game (v16)

A 3D resource / machines / robots game. Explore an endless seeded world,
harvest trees, stone, iron, copper and crystal, build extractors,
refineries and storage, and let helper robots gather for you.

## Open it on your iPad

1. Save `SeedWorks-iPad-v16.zip` to Files and unzip it.
2. Open the `SeedWorks.swiftpm` folder in Swift Playground.
3. Tap Run. Landscape works best.

If Swift Playground will not open the `.swiftpm` package, use the
`paste-in-version` folder instead: create a new App project in Swift
Playground, then add/replace these files with the ones in that folder:
`ContentView.swift`, `GameTypes.swift`, `GameModel.swift`,
`GameWorld.swift`, `GameActions.swift`, `GameUpdate.swift`, `GameCombat.swift`, `GameCrafting.swift`, `GameVillagers.swift`, `CraftingPanelView.swift`, `MapTalkViews.swift`, `MenuViews.swift`, `ChunkGen.swift`, `EntityVisuals.swift`, `SettingsView.swift`, `GameRobots.swift`, `GameSaveTypes.swift`.
(Keep the App file Swift Playground created for you.)

## How to play

- **Left joystick** moves — push it fully to sprint. **Drag the right
  side** of the screen to orbit the camera. `+` / `−` zoom, ⬆️ jumps.
- Walk up to a tree, rock or deposit and tap **⛏️ Harvest**.
  Tap **⚔️ Attack** to fight enemies.
- Choose a machine from the **hotbar** at the bottom (or 🎒 Inventory
  for everything, including Fighter Robots). It appears as a ghost in front
  of you. **Green plate = good spot, red = problem** (the hint says why).
  Rotate, then tap **CONFIRM**. It stays selected so you can place
  another copy if you can afford it.
- Extractors must be near the right resource:
  Lumber Extractor near trees, Stone Miner near stone,
  Mineral Drill near iron / copper / crystal.
- **Refinery** turns 2 Iron Ore + coal → 1 Iron Plate and
  1 Copper Ore + coal → 2 Copper Wire (green INPUT, orange OUTPUT).
- **Big Chest** adds +300 storage.
- **Helper Robots** harvest on their own and deliver to the Core or
  the nearest Storage Silo.
- **Power — coal is king:** a Coal Generator gives **+800** and is
  your main power (burns 1 coal / 12s; belt coal into its green
  input). A **Solar Panel gives only +1** at noon and 0 at night —
  you would need hundreds for a normal base (extractors use 50,
  refineries 100, lamps 10). The Core trickles 60-220 by level.
  If you use more than you generate, machines run slowly; unwired
  machines stop. **Battery:** wire it to the Core/Generator to
  charge (nearby solar trickles in), then it powers lamps and
  machines within 12m with **no wires** — perfect for far lights —
  draining as it works.
- **Eras + Core:** upgrade the Core (Guide tab) with bundles of
  finished goods to unlock Survival → Automation → Industry →
  Village → Expedition recipes, a bigger protective sphere, more
  storage/villagers and more Core power. Locked recipes stay
  visible with the era needed. Old saves keep everything: Core
  level is derived from buildings already owned.
- **Contracts** (Guide): deliver finished goods (gears, planks,
  honey, meals, wool, gold bars…) for coins and sometimes crystal.
- **Villager jobs:** talk to a villager and assign Farmer, Cook,
  Miner or Trader for real passive effects.
- **Tech branches:** some techs lock their rival (Coal Efficiency
  vs Solar Array, Robot Hauler vs Miner, Fast Belts vs Strong
  Extractors). Choose!
- **Landmarks:** Ancient Grove, Crystal Spire, Gold Canyon and
  Sunken Ruin hide 135-185m out with rich nodes and a discovery
  reward. The Guide/Map hint points the way.
- The world is **endless**: new seeded chunks generate as you explore
  and unload behind you. Same seed = same world. Crystal only appears
  far from spawn, so explore!
- Follow the 🎯 objective at the top left for rewards.
- Your world **saves automatically** every 20 seconds and when you
  pause. Use **Continue Saved World** on the menu to come back.

## v16 notes

- Progression rework: 5 eras tied to Core levels 1-5, recipe
  gating with locked cards, Core upgrade bundles (meals/planks/
  gears/wool/gold/honey/crystal), bigger sphere/storage/villager
  cap/Core power per level, fixed objective chain teaching coal
  before robots. Old saves grandfathered from buildings owned.
- Power rebalance: uses x10 (extractor 50, refinery 100, lamp 10,
  belt 5); Coal Generator +800 main power, burns 1 coal/12s;
  Solar Panel +1 at noon, 0 at night, cheap to build (hundreds
  needed for a normal base, as requested); Core trickle 60-220.
- New Battery building (Industry era): charges fast wired to
  Core/Generator, trickles from nearby solar, powers lamps and
  machines within 12m wirelessly, drains by load, charge bar +
  % readout, charge saved.
- Contracts board (3 active, harder tiers), villager jobs
  (Farmer/Cook/Miner/Trader), mutually exclusive tech branches,
  4 deterministic far landmarks with discovery rewards, 4 new
  achievements (22 total).

## v15 notes

- Gear Crafter: green INPUT takes 2 materials (1 Iron Plate +
  2 Copper Wire), orange OUTPUT makes Gears. Belt or hand feed.
- Updated costs: robots and charging station need gears, beds
  need wool, iron/crystal armor need gears.
- Gold ore in rocky/desert biomes and caves; refinery makes
  Gold Bars (2 gold ore + coal).
- Sheep wander the world: shear for wool (regrows), beds and
  Wool Armor need it.
- Armor types: Wool (22%), Iron (42%), Gold (58%), Crystal (72%)
  damage reduction, crafted in order.

## v14 notes (ideas 2,3,5,7 of 8 - all 8 done)

- Tech tree at a Research Table: Fast Belts, Extractor Mk2,
  Solar Mk2, Robot Mk2, Deep Drill (Guide tab).
- Blueprint stamp: copy nearby setup, paste it elsewhere for the
  total material cost (Guide tab).
- Cave Portal: deep cave with rich crystal/iron/copper/coal and
  guardians; same portal exits.
- Trains: rails + 2 stations, cart hauls up to 30 items from a
  station buffer to the other station automatically.

## v13 notes (ideas 1,4,6,8 of 8)

- Weather & seasons: rain/storm/snow, rain boosts tree farms and
  cuts solar, winter slows growth. HUD shows season + weather.
- Fishing at ponds, cook fish meals, rare crystal fish.
- Beehives make honey (faster near trees), angry bees if rushed.
- Villager market in talk panel: daily prices, sell surplus for
  coins, buy seeds/plates.

## v12 notes

- Custom Material-inspired control design: tonal dark-green glass
  surfaces, seed-green primary, large rounded corners, elevation
  shadows, pill chips, FAB-style action buttons.
- No emojis on controls: clean icon glyphs (backpack, map, camera,
  pause, hammer, bolt, hand/tree/hammer/shield hotbar).
- Circular joystick. Same positions/sizes/hit areas as before, so
  movement, camera drag and build mode are unaffected (verified by
  audit + playtest).

## v11 notes

- Real day/night cycle (8-minute day): sun and moon cross the sky,
  orange dawn/dusk, stars at night, HUD clock with day counter.
- Solar panels scale with daylight and stop at night; coal
  generators and lamps matter after dark. Dusk warning message.
- Sleep in a bed in the evening/night: skip to morning, full heal,
  hunger cost, villagers get fresh quests.

## v10 notes (swarm-tested)

Five test bots (playtest, code audit, balance, save, performance)
tested v9 in parallel. Fixes: robots safe inside sphere, starvation
actually hurts, new game resets hunger/achievements, corrupt save
cleared. Balance: achievement reward meal+wood (crystal stays rare),
Core power 45, belts 1 power, generator +80, cheaper extractor
upgrades, robots carry 10, crusher double output, slower hunger,
bigger base storage, stairs from planks. Performance: wires only
redraw on change, max 6 real lights, small parts cast no shadows.

## v9 notes

- Luna playtested the real game logic headlessly (tools/playtest.sh):
  a bot punches trees, builds belt lines, refines, charges robots,
  houses villagers, cooks, and soaks 5 minutes. It found and fixed
  items teleporting into storage when a chest was demolished
  mid-ride, and cooking failing near other buildings.
- Cooking + hunger: apples drop from trees, Campfire/Stove cook
  meals, Eat button, hunger bar.
- Achievements: 18 milestones with crystal rewards, in the Guide.
- New machines: Sawmill (wood->planks, beds need planks), Stone
  Crusher (stone->iron/copper/coal), Sprinkler (trees grow 3x).
- Start with empty pockets: punch trees first, like Minecraft.

## v8 notes

- Belts show a big green direction arrow while planning; items only
  travel on properly connected chains (port -> belts -> destination).
- Erase button when near a building (half materials back), chest
  filter button, extractor upgrade button, robot settings button.
- Protective sphere around the Core: outside it enemies attack you
  and your machines. Hotbar hides while building.
- Blueprint layout drawings in the 📖 Guide.
- Refinery: green INPUT (ore+coal) / orange OUTPUT, needs coal.
- Robots: expensive, battery, Charging Station required first.
- Coal ore, Coal Generator, wires + repeaters, power level bar.
- Villagers need a bed in a walled room + their own wish.
- Lamp posts, stairs, stone walls/floors, beds.

## v7 notes

- House pieces and belts snap to connect; micro-adjust arrows nudge
  the ghost in 0.5m steps.
- Machine output waits in a crate: it only counts when a belt
  delivers it to a Big Chest/Core, or you collect it by hand.
- 📖 Guide in Inventory: basic blueprint for every machine.
- Tools start as empty hotbar slots - punch trees, craft at the
  table, then they appear with tier stars.
- Punch trees for 🌱 seeds, plant them on a 3m grid for organized
  tree farms. New trees: apple, palm, giant sequoia.

## v6.1 notes

- Built for Swift Playground on iPad (no Mac, no developer account).
- Code was audited by hand (call sites, argument labels, no bare `.pi`,
  explicit camera world-up) but could not be compiled here — there is
  no Swift/iOS toolchain on Luna's machine. Your iPad is the real test.
- If it fails to build, send Luna a screenshot of the first error
  (file + message) and it will be fixed across the whole codebase.
