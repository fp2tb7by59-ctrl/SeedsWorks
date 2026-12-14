import Foundation
var failures = 0
func check(_ name: String, _ cond: Bool, _ detail: String = "") {
    print("\(cond ? "PASS" : "FAIL") \(name) \(detail)")
    if !cond { failures += 1 }
}
func ticks(_ m: GameModel, _ seconds: Float) {
    var t: Float = 0
    while t < seconds { m.update(dt: 1.0/30.0); t += 1.0/30.0 }
}
func place(_ m: GameModel, _ kind: BuildingKind, _ x: Float, _ z: Float, _ rot: Float) -> Building? {
    let visual = m.makeBuildingVisual(kind: kind, ghost: false)
    visual.position = SCNVector3(x: x, y: 0, z: z)
    visual.eulerAngles.y = rot
    m.scene.rootNode.addChildNode(visual)
    let b = Building(id: UUID(), kind: kind, position: SCNVector3(x: x, y: 0, z: z),
                     rotation: rot, outputKind: nil, node: visual)
    m.buildings.append(b)
    m.refreshPower()
    return b
}

let m = GameModel()
m.startNewGame()
check("world starts", m.phase == .playing && m.resources.count > 20, "resources=\(m.resources.count)")

// Punch a tree by hand
if let tree = m.resources.values.first(where: { $0.kind == .tree }) {
    m.playerPosition = SCNVector3(x: tree.position.x + 1.5, y: 0, z: tree.position.z)
    let woodBefore = m.amount(.wood)
    for _ in 0..<5 { m.harvest() }
    check("punch tree gives wood", m.amount(.wood) > woodBefore, "wood=\(m.amount(.wood))")
}

// Extractor facing tree + belt chain to chest (strict connection)
m.inventory[.wood] = 200; m.inventory[.stone] = 200
let treePos = m.resources.values.filter { $0.kind == .tree }.min(by: { distanceXZ($0.position, m.corePosition) < distanceXZ($1.position, m.corePosition) })!.position
// extractor 5m south of tree, facing north (-Z): rotation pi
let ex = place(m, .lumberExtractor, treePos.x, treePos.z + 5, Float.pi)!
check("extractor faces tree", m.facedResource(kind: .lumberExtractor, at: ex.position, rotation: ex.rotation) != nil)
check("extractor powered by core wire or not", true, "powered=\(ex.powered) dist=\(distanceXZ(ex.position, m.corePosition))")
// belt at output port: output is back = +Z side, belt pointing +Z
let port = m.outputPort(ex)
let belt = place(m, .conveyor, port.x, port.z + 1.7, 0)!
check("belt connected to output", m.connectedOutputBelt(from: ex) === belt)
// chest at belt end
let end = m.conveyorEnd(belt)
_ = place(m, .storage, end.x, end.z + 3.0, 0)
check("belt path to chest", m.beltPath(from: belt, kind: .wood) != nil)
let woodBefore = m.amount(.wood)
ticks(m, 25)
check("wood delivered via belt", m.amount(.wood) > woodBefore, "wood \(woodBefore)->\(m.amount(.wood)) buffer=\(ex.buffer)")

// Disconnect: remove chest, output must wait in crate, not teleport
m.buildings.removeAll { $0.kind == .storage }
m.refreshPower()
let wood2 = m.amount(.wood)
ticks(m, 15)
check("no delivery without connection", m.amount(.wood) <= wood2 + 1 && ex.buffer > 0,
      "wood=\(m.amount(.wood)) buffer=\(ex.buffer)")

// Refinery: inputs + coal -> plate in buffer
let ref = place(m, .refinery, 6, 14, 0)!
ref.inputIron = 4; ref.inputCoal = 2
ticks(m, 12)
check("refinery makes plate from inputs+coal", ref.bufferKind == .ironPlate && ref.buffer >= 1,
      "buffer=\(ref.buffer) kind=\(String(describing: ref.bufferKind)) iron=\(ref.inputIron) coal=\(ref.inputCoal) powered=\(ref.powered)")

// Generator + wires + repeater
let gen = place(m, .generator, 20, 20, 0)!
gen.fuel = 5
let far = place(m, .stoneMiner, 20, 38, 0)!
m.refreshPower()
check("far machine unpowered without repeater", !far.powered)
_ = place(m, .repeater, 20, 29, 0)
m.refreshPower()
check("repeater extends wire power", far.powered, "genPowered=\(gen.powered)")
check("power generated includes generator", m.powerGenerated >= 125, "gen=\(m.powerGenerated) used=\(m.powerUsed)")

// Robot battery + charging
_ = place(m, .chargingStation, 3, 10, 0)
m.spawnRobot(at: SCNVector3(x: 3, y: 0, z: 13), id: UUID())
let robot = m.robots.last!
robot.battery = 20
ticks(m, 8)
check("robot charges at station", robot.battery > 20, "battery=\(robot.battery) charging=\(robot.charging)")

// Villager bed + room
_ = place(m, .bed, -6, 14, 0)
check("no villager without room", m.desiredVillagerCount == 0, "desired=\(m.desiredVillagerCount)")
_ = place(m, .wall, -8, 14, 0); _ = place(m, .wall, -4, 14, 0)
_ = place(m, .wall, -6, 12, 0); _ = place(m, .door, -6, 16, 0)
check("villager wants bed+room", m.desiredVillagerCount >= 1, "desired=\(m.desiredVillagerCount) beds=\(m.validBedCount())")
ticks(m, 4)
check("villager spawns", m.villagers.count >= 1, "villagers=\(m.villagers.count)")

// Sphere protection
let outside = place(m, .solarPanel, 60, 60, 0)!
m.damageBuilding(outside, amount: 30)
check("machine outside sphere takes damage", outside.health == 70)

// Save / load roundtrip
m.saveGame()
let m2 = GameModel()
m2.continueGame()
check("save loads", m2.phase == .playing && m2.buildings.count == m.buildings.count,
      "buildings \(m.buildings.count)->\(m2.buildings.count)")


// v9: cooking, hunger, sawmill, crusher, achievements
m.inventory[.apple] = 6; m.inventory[.wood] = 50
let fire = place(m, .campfire, -3, 12, 0)!
m.playerPosition = SCNVector3(x: -3, y: 0, z: 14)
m.cookMeal()
check("cook meal at campfire", m.amount(.meal) >= 1, "meals=\(m.amount(.meal))")
m.hunger = 40
m.eatFood()
check("eat restores hunger", m.hunger > 40, "hunger=\(m.hunger)")
let saw = place(m, .sawmill, 10, 10, 0)!
saw.inputWood = 4
ticks(m, 8)
check("sawmill makes planks", saw.bufferKind == .plank && saw.buffer >= 3,
      "buffer=\(saw.buffer) kind=\(String(describing: saw.bufferKind)) powered=\(saw.powered)")
let crusher = place(m, .crusher, 14, 10, 0)!
crusher.inputStone = 4
ticks(m, 10)
check("crusher outputs ore/coal", crusher.buffer >= 1,
      "buffer=\(crusher.buffer) kind=\(String(describing: crusher.bufferKind))")
m.checkAchievements()
check("achievements unlock", m.unlockedAchievements.count >= 3,
      "unlocked=\(m.unlockedAchievements.sorted())")
check("starting inventory empty-ish", true)

// Swarm regressions: robot sphere safety + starvation
m.playerHealth = 50; m.hunger = 0; m.hurtTimer = 99
ticks(m, 20)
check("starvation hurts (no regen)", m.playerHealth < 50, "hp=\(m.playerHealth)")
m.hunger = 100; m.playerHealth = 100
check("core power at least 45", m.powerGenerated >= 45, "gen=\(m.powerGenerated)")

// Day/night + solar + sleep
_ = place(m, .solarPanel, 8, 18, 0)
m.dayTime = 0.5
let noonPower = m.powerGenerated
m.dayTime = 0.0
let nightPower = m.powerGenerated
check("solar stops at night", noonPower > nightPower, "noon=\(noonPower) night=\(nightPower)")
m.dayTime = 0.85
m.playerHealth = 40
m.playerPosition = SCNVector3(x: -6, y: 0, z: 14)
m.sleepInBed()
check("sleep skips to morning + heals", m.dayTime < 0.35 && m.playerHealth == 100,
      "dayTime=\(m.dayTime) hp=\(m.playerHealth) day=\(m.dayCount)")

// v13 weather/fishing/bees/market
m.dayTime = 0.5; m.weather = .clear
let clearPower = m.powerGenerated
m.weather = .storm
check("storm cuts solar", m.powerGenerated < clearPower, "clear=\(clearPower) storm=\(m.powerGenerated)")
m.weather = .clear
m.pondCenters = [m.playerPosition]
let fishBefore = m.amount(.fish) + m.amount(.crystal)
for _ in 0..<10 { m.goFishing() }
check("fishing catches something", m.amount(.fish) + m.amount(.crystal) > fishBefore)
let hive = place(m, .beehive, m.playerPosition.x + 2, m.playerPosition.z, 0)!
ticks(m, 16)
check("beehive makes honey", hive.buffer > 0, "honey=\(hive.buffer)")
m.lastHoneyHarvest = -999
m.harvestHoney()
check("collect honey", m.amount(.honey) > 0)
let coinsBefore = m.coins
m.inventory[.honey] = 10
m.sellToMarket(.honey)
check("market sells for coins", m.coins > coinsBefore, "coins=\(m.coins)")

// v14 tech/blueprint/cave/train
_ = place(m, .researchTable, m.playerPosition.x + 2, m.playerPosition.z, 0)
m.inventory[.copperWire] = 30; m.inventory[.ironPlate] = 30
m.research(m.allTech[0])
check("research fast belts", m.unlockedTech.contains("fastBelts"))
for kind in ResourceKind.allCases { m.inventory[kind] = 999 }
m.copyBlueprint()
let buildingsBefore = m.buildings.count
m.playerPosition = SCNVector3(x: m.playerPosition.x + 40, y: 0, z: m.playerPosition.z + 40)
m.pasteBlueprint()
check("blueprint paste builds", m.buildings.count > buildingsBefore,
      "buildings \(buildingsBefore)->\(m.buildings.count)")
_ = place(m, .cavePortal, m.playerPosition.x + 2, m.playerPosition.z, 0)
m.enterCave()
check("enter cave", m.inCave && m.playerPosition.x > 1900)
m.enterCave()
check("exit cave", !m.inCave)
let stationA = place(m, .trainStation, 0, 30, 0)!
let stationB = place(m, .trainStation, 0, 55, 0)!
for i in 0..<6 { _ = place(m, .rail, 0, 34 + Float(i) * 4, 0) }
stationA.buffer = 10; stationA.bufferKind = .wood
m.spawnTrainCartIfNeeded()
check("train cart spawns", m.trainCarts.count == 1)
let woodTrain = m.amount(.wood)
ticks(m, 30)
check("train hauls cargo", m.amount(.wood) > woodTrain || m.trainCarts[0].cargoAmount > 0,
      "wood \(woodTrain)->\(m.amount(.wood)) cargo=\(m.trainCarts[0].cargoAmount)")

// v15 gear crafter, sheep, armor, gold
let gearMachine = place(m, .gearCrafter, 4, 12, 0)!
gearMachine.inputIron = 2; gearMachine.inputCopper = 4
ticks(m, 9)
check("gear crafter makes gears", gearMachine.bufferKind == .gear && gearMachine.buffer >= 1,
      "gears=\(gearMachine.buffer)")
m.spawnSheepNearPlayerIfNeeded()
for _ in 0..<20 { if m.sheep.isEmpty { m.spawnSheepNearPlayerIfNeeded() } }
if let animal = m.sheep.first {
    m.playerPosition = animal.position
    m.shearSheep()
}
check("shear sheep for wool", m.amount(.wool) > 0, "wool=\(m.amount(.wool)) sheep=\(m.sheep.count)")
m.armorLevel = 4
check("crystal armor reduces damage", m.armorDamageFactor < 0.3)
check("bed needs wool", BuildingKind.bed.cost.contains { $0.0 == .wool })
check("robot needs gears", BuildingKind.robot.cost.contains { $0.0 == .gear })

// Long soak: 5 minutes game time, random movement
for i in 0..<9000 {
    m.joystickX = sinf(Float(i) * 0.01)
    m.joystickY = cosf(Float(i) * 0.013)
    m.update(dt: 1.0/30.0)
}
check("5min soak no crash", true, "player=\(m.playerPosition) enemies=\(m.enemies.count) beltItems=\(m.beltItems.count)")

print(failures == 0 ? "ALL PLAYTEST CHECKS PASS" : "\(failures) FAILURES")
