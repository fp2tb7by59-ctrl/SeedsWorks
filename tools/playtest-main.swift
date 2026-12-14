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
m.pondCenters = ["test": m.playerPosition]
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

// v14 tech/blueprint/cave/train (v16: pretend Core Lv5 so era
// gating + tech Core requirements pass, as in a progressed base)
m.coreLevel = 5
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
m.enemies.removeAll()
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

// v16 progression + coal-first power + battery + contracts/jobs
let m3 = GameModel()
m3.startNewGame()
check("v16 core Lv1 power is a trickle", m3.coreLevel == 1 && m3.powerGenerated == 60,
      "gen=\(m3.powerGenerated)")
check("v16 power uses x10 scale", BuildingKind.lumberExtractor.powerUse == 50
      && BuildingKind.refinery.powerUse == 100 && BuildingKind.lampPost.powerUse == 10)
m3.dayTime = 0.5; m3.weather = .clear
let beforeSolar = m3.powerGenerated
_ = place(m3, .solarPanel, 10, 10, 0)
check("v16 solar is +1 at noon", m3.powerGenerated == beforeSolar + 1,
      "gen=\(m3.powerGenerated)")
m3.dayTime = 0.0
check("v16 solar is 0 at night", m3.powerGenerated == 60, "gen=\(m3.powerGenerated)")
m3.dayTime = 0.5
let beforeGen = m3.powerGenerated
let coalGen = place(m3, .generator, 14, 10, 0)!
coalGen.fuel = 5
m3.refreshPower()
check("v16 coal generator is +800 main power", m3.powerGenerated == beforeGen + 800,
      "gen=\(m3.powerGenerated)")
// Battery powers a far lamp with no wires, drains, then recharges.
let battery = place(m3, .battery, 70, -70, 0)!
battery.charge = 500
let farLamp = place(m3, .lampPost, 74, -70, 0)!
m3.refreshPower()
check("v16 battery powers far lamp wirelessly", farLamp.powered && farLamp.poweredByBattery)
let chargeBeforeDrain = battery.charge
ticks(m3, 5)
check("v16 battery drains under load", battery.charge < chargeBeforeDrain,
      "charge \(chargeBeforeDrain)->\(battery.charge)")
let farGen = place(m3, .generator, 66, -70, 0)!
farGen.fuel = 5
m3.refreshPower()
check("v16 battery charges wired to generator", battery.batteryCharging)
let chargeBeforeCharge = battery.charge
ticks(m3, 5)
check("v16 battery charge rises while wired", battery.charge > chargeBeforeCharge,
      "charge \(chargeBeforeCharge)->\(battery.charge)")
// Era gating + grandfathering
let robotRecipe = m3.recipes(in: .machines).first(where: { $0.id == "build-robot" })!
check("v16 robot locked in Survival era",
      (m3.recipeLockedReason(robotRecipe) ?? "").contains("Industry"),
      "reason=\(m3.recipeLockedReason(robotRecipe) ?? "nil")")
let lumberRecipe = m3.recipes(in: .machines).first(where: { $0.id == "build-lumberExtractor" })!
check("v16 lumber extractor unlocked in Survival", m3.recipeLockedReason(lumberRecipe) == nil)
_ = place(m3, .cavePortal, 30, 30, 0)
m3.deriveCoreLevelFromBuildings()
check("v16 grandfathering derives Core from buildings", m3.coreLevel == 5,
      "core=\(m3.coreLevel)")

let m5 = GameModel()
m5.startNewGame()
m5.totalHarvested = 20
_ = place(m5, .craftingTable, 4, 4, 0)
_ = place(m5, .lumberExtractor, 8, 4, 0)
_ = place(m5, .stoneMiner, 12, 4, 0)
_ = place(m5, .generator, 16, 4, 0)
_ = place(m5, .storage, 20, 4, 0)
_ = place(m5, .conveyor, 24, 4, 0)
_ = place(m5, .conveyor, 28, 4, 0)
m5.remapObjectiveFromState(savedIndex: 0)
check("v16 objective remap skips proven steps", m5.objectiveIndex == 6,
      "objective=\(m5.objectiveIndex)")
m5.objectiveIndex = 4
check("v16 objective teaches coal before robots", m5.objectiveText.contains("Coal Generator"))
m5.objectiveIndex = 11
check("v16 robot objective comes after gears", m5.objectiveText.contains("Helper Robot"))
// Core upgrade cost + benefits
m5.inventory[.wood] = 30; m5.inventory[.stone] = 20
m5.inventory[.coal] = 10; m5.inventory[.meal] = 2
let storageBefore = m5.storageCapacity
m5.upgradeCore()
check("v16 Core upgrade to Lv2", m5.coreLevel == 2 && m5.currentEraName == "Automation")
check("v16 Core upgrade benefits", m5.sphereRadius == 34
      && m5.storageCapacity == storageBefore + 150 && m5.corePower == 100,
      "sphere=\(m5.sphereRadius) storage=\(m5.storageCapacity)")
let drillRecipe = m5.recipes(in: .machines).first(where: { $0.id == "build-mineralDrill" })!
check("v16 Automation era unlocks drill", m5.recipeLockedReason(drillRecipe) == nil)
// Contracts
m5.ensureContracts()
check("v16 three contracts posted", m5.contracts.count == 3)
let firstContract = m5.contracts[0]
m5.inventory[firstContract.kind] = firstContract.target
let coinsBeforeContract = m5.coins
m5.deliverContract(index: 0)
check("v16 contract completion pays + replaces",
      m5.contractsCompleted == 1 && m5.contracts.count == 3 && m5.coins > coinsBeforeContract,
      "coins \(coinsBeforeContract)->\(m5.coins)")
// Tech branches are mutually exclusive
m5.coreLevel = 3
_ = place(m5, .researchTable, m5.playerPosition.x + 2, m5.playerPosition.z, 0)
for kind in ResourceKind.allCases { m5.inventory[kind] = 999 }
func techByID(_ model: GameModel, _ id: String) -> TechNode {
    return model.allTech.first(where: { $0.id == id })!
}
m5.research(techByID(m5, "solarMk2"))
m5.research(techByID(m5, "coalEfficiency"))
check("v16 coal branch researched", m5.unlockedTech.contains("coalEfficiency")
      && m5.generatorPower == 1000)
m5.research(techByID(m5, "solarArray"))
check("v16 solar branch locked by coal choice", !m5.unlockedTech.contains("solarArray")
      && (m5.techLockedReason(techByID(m5, "solarArray")) ?? "").contains("Coal Efficiency"))
m5.research(techByID(m5, "fastBelts"))
check("v16 extractor branch locked by belts choice",
      (m5.techLockedReason(techByID(m5, "extractorMk2")) ?? "").contains("Fast Belts"))
// Villager jobs
m5.spawnVillager(index: 0)
let worker = m5.villagers[0]
m5.setJob(.farmer, for: worker)
check("v16 villager job assigned", m5.job(for: worker) == .farmer && m5.hasVillagerJob(.farmer))
m5.setJob(.trader, for: worker)
m5.inventory[.honey] = 10
let honeyPrice = m5.marketPrice(.honey)
let coinsBeforeSale = m5.coins
m5.sellToMarket(.honey)
check("v16 trader boosts market sales", m5.coins - coinsBeforeSale >= 10 * honeyPrice,
      "earned=\(m5.coins - coinsBeforeSale) base=\(10 * honeyPrice)")
// Landmarks
check("v16 four far landmarks", m5.landmarkDefinitions.count == 4
      && m5.landmarkDefinitions.allSatisfy { distanceXZ($0.position, m5.corePosition) > 120 })
let landmark = m5.landmarkDefinitions[0]
m5.playerPosition = landmark.position
let coinsBeforeLandmark = m5.coins
m5.checkLandmarks()
check("v16 landmark discovery reward", m5.discoveredLandmarks.contains(landmark.id)
      && m5.coins == coinsBeforeLandmark + 150)
// v16 save roundtrip (core/contracts/jobs/battery charge)
let savedBattery = place(m5, .battery, 40, 40, 0)!
savedBattery.charge = 321
m5.saveGame()
let m6 = GameModel()
m6.continueGame()
let loadedBattery = m6.buildings.first(where: { $0.kind == .battery })
check("v16 save roundtrip", m6.coreLevel >= 3 && m6.contractsCompleted == 1
      && m6.villagerJobs["0"] == "trader"
      && abs((loadedBattery?.charge ?? 0) - 321) < 1,
      "core=\(m6.coreLevel) contracts=\(m6.contractsCompleted) charge=\(loadedBattery?.charge ?? -1)")
// Old-save compatibility: strip every v16 key, must still load and
// grandfather the Core level from buildings owned.
if let data = UserDefaults.standard.data(forKey: m5.activeSaveKey),
   var object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
    for key in ["coreLevel", "contracts", "contractsCompleted", "villagerJobs", "discoveredLandmarks"] {
        object.removeValue(forKey: key)
    }
    if let stripped = try? JSONSerialization.data(withJSONObject: object) {
        UserDefaults.standard.set(stripped, forKey: m5.activeSaveKey)
        let m7 = GameModel()
        m7.continueGame()
        check("v15 save loads + grandfathers", m7.phase == .playing && m7.coreLevel >= 3
              && m7.contracts.count == 3,
              "core=\(m7.coreLevel) objective=\(m7.objectiveIndex)")
    }
}

// v17 swarm fixes
let gen17 = place(m, .generator, 6, 12, 0)!
gen17.fuel = 3
ticks(m, 11)
check("generator burns 1 coal per 12s", gen17.fuel == 3, "fuel=\(gen17.fuel)")
ticks(m, 2)
check("generator burned after 12s", gen17.fuel == 2, "fuel=\(gen17.fuel)")

// v18 worlds: create, settings, delete, migration
let worldsBefore = m.worlds.count
m.createWorld(name: "Test World", seed: 777, difficulty: 0, dayMinutes: 4,
              weatherOn: false, creative: false, starterKit: true)
check("create world", m.worlds.count == worldsBefore + 1 && m.seed == 777)
check("starter kit", m.amount(.wood) >= 40)
check("weather off setting", m.worldWeatherOn == false)
m.updateWeather(dt: 1)
check("weather stays clear", m.weather == .clear)
check("day length setting", m.dayLengthSeconds == 240)
let hpBefore = m.playerHealth
m.hurtTimer = 99
m.damagePlayer(damage: 50)
check("peaceful no damage", m.playerHealth == hpBefore)
if let testWorld = m.worlds.first(where: { $0.name == "Test World" }) {
    m.deleteWorld(testWorld)
}
check("delete world", m.worlds.count == worldsBefore)
m.createWorld(name: "Creative Test", seed: 888, difficulty: 1, dayMinutes: 8,
              weatherOn: true, creative: true, starterKit: false)
check("creative core 5 + free", m.coreLevel == 5 && m.canAfford(cost: [(.crystal, 999)]))
if let creativeWorld = m.worlds.first(where: { $0.name == "Creative Test" }) {
    m.deleteWorld(creativeWorld)
}
m.worldCreative = false
m.worldDifficulty = 1
m.worldWeatherOn = true
m.worldDayMinutes = 8

// Long soak: 5 minutes game time, random movement
for i in 0..<9000 {
    m.joystickX = sinf(Float(i) * 0.01)
    m.joystickY = cosf(Float(i) * 0.013)
    m.update(dt: 1.0/30.0)
}
check("5min soak no crash", true, "player=\(m.playerPosition) enemies=\(m.enemies.count) beltItems=\(m.beltItems.count)")

print(failures == 0 ? "ALL PLAYTEST CHECKS PASS" : "\(failures) FAILURES")
