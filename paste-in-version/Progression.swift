import Foundation
import SceneKit
import UIKit

// v16 progression: five eras tied to Core levels, a fixed objective
// chain that teaches systems in dependency order, and deterministic
// far-away landmarks. Coal is the main power source; solar is a
// trickle (see PowerSystem / GameModel.powerGenerated).

extension BuildingKind {
    /// Era (1-5) in which this building unlocks. Core level = era.
    var era: Int {
        switch self {
        case .craftingTable, .lumberExtractor, .stoneMiner, .generator, .coalExtractor,
             .conveyor, .storage, .campfire, .floor, .wall, .windowWall,
             .door, .roof, .fence:
            return 1 // Survival
        case .mineralDrill, .refinery, .sawmill, .crusher, .solarPanel,
             .repeater, .lampPost, .sprinkler:
            return 2 // Automation
        case .gearCrafter, .chargingStation, .robot, .battery,
             .researchTable, .stove:
            return 3 // Industry
        case .bed, .stairs, .stoneWall, .stoneFloor, .beehive,
             .fighterRobot:
            return 4 // Village
        case .cavePortal, .rail, .trainStation, .trainCart:
            return 5 // Expedition
        }
    }
}

extension GameModel {

    func eraName(_ era: Int) -> String {
        switch era {
        case 1: return "Survival"
        case 2: return "Automation"
        case 3: return "Industry"
        case 4: return "Village"
        default: return "Expedition"
        }
    }

    var currentEra: Int { return min(5, max(1, coreLevel)) }
    var currentEraName: String { return eraName(currentEra) }

    /// Era needed for a non-building recipe (tools / upgrades).
    func recipeEra(_ recipe: Recipe) -> Int {
        if let kind = recipe.buildingKind { return kind.era }
        switch recipe.id {
        case "axe1", "pick1", "sword1", "heal": return 1
        case "axe2", "pick2", "sword2", "armor1", "backpack": return 2
        case "axe3", "pick3", "sword3", "armor2": return 3
        case "armor3", "boots": return 4
        case "armor4": return 5
        default: return 1
        }
    }

    func eraLockedReason(for kind: BuildingKind) -> String? {
        if worldCreative { return nil }
        if kind.era > currentEra {
            return "🔒 \(eraName(kind.era)) era — upgrade the Core to Lv \(kind.era)"
        }
        return nil
    }

    func countBuildings(_ kind: BuildingKind) -> Int {
        var total: Int = 0
        for building in buildings {
            if building.kind == kind { total += 1 }
        }
        return total
    }

    var fighterCount: Int {
        var total: Int = 0
        for robot in robots {
            if robot.kind == .fighter { total += 1 }
        }
        return total
    }

    // MARK: Core levels

    /// Protective sphere grows with the Core: 30m -> 46m.
    var sphereRadius: Float { return 30 + Float(max(0, coreLevel - 1)) * 4 }

    /// Small trickle from the Core itself. Enough to limp the first
    /// extractor; real power comes from coal.
    var corePower: Int { return 60 + max(0, coreLevel - 1) * 40 }

    var villagerCap: Int { return min(6, 1 + coreLevel) }

    /// Bundle to reach the NEXT Core level (nil at max). Costs use
    /// goods the current era can already make, so no deadlocks.
    var nextCoreCost: [(ResourceKind, Int)]? {
        switch coreLevel {
        case 1: return [(.wood, 30), (.stone, 20), (.coal, 10), (.meal, 2)]
        case 2: return [(.plank, 12), (.ironPlate, 8), (.copperWire, 8), (.meal, 4)]
        case 3: return [(.gear, 6), (.plank, 8), (.wool, 8), (.meal, 6)]
        case 4: return [(.goldBar, 6), (.crystal, 6), (.gear, 8), (.honey, 6)]
        default: return nil
        }
    }

    var coreUpgradeText: String {
        if coreLevel >= 5 {
            return "Core Lv 5 MAX · \(currentEraName) era · sphere \(Int(sphereRadius))m · Core power \(corePower)"
        }
        let cost: String = formatCostText(for: nextCoreCost ?? [])
        return "Core Lv \(coreLevel) · \(currentEraName) era → Lv \(coreLevel + 1) \(eraName(coreLevel + 1)): \(cost) · bigger sphere, +150 storage, +1 villager, +40 Core power, new recipes"
    }

    func upgradeCore() {
        guard coreLevel < 5, let cost = nextCoreCost else {
            showMessage("Core is already Lv 5, the maximum.")
            return
        }
        if !canAfford(cost: cost) {
            showMessage("Core Lv \(coreLevel + 1) needs \(formatCostText(for: cost))", seconds: 5)
            return
        }
        for item in cost {
            if !worldCreative { inventory[item.0] = amount(item.0) - item.1 }
        }
        coreLevel += 1
        applyCoreVisual()
        refreshPower()
        checkObjectives()
        showMessage("⭐ Core upgraded to Lv \(coreLevel)! \(currentEraName) era unlocked — new recipes in the Crafting Table. Sphere \(Int(sphereRadius))m.", seconds: 6)
        saveGame()
    }

    /// Scale dome/ring/crystal to the Core level. Nodes are scaled,
    /// never recreated (scene/camera rule).
    func applyCoreVisual() {
        let scale: Float = sphereRadius / 30
        sphereDomeNode?.scale = SCNVector3(x: scale, y: scale, z: scale)
        sphereRingNode?.scale = SCNVector3(x: scale, y: 1, z: scale)
        let crystalScale: Float = 1 + Float(max(0, coreLevel - 1)) * 0.22
        coreCrystal?.scale = SCNVector3(x: crystalScale, y: crystalScale, z: crystalScale)
    }

    /// Grandfather old saves: the Core level is at least the highest
    /// era of anything already built, so an existing base never
    /// locks its owner out of their own machines.
    func deriveCoreLevelFromBuildings() {
        var derived: Int = 1
        for building in buildings {
            derived = max(derived, building.kind.era)
        }
        if !robots.isEmpty { derived = max(derived, 3) }
        if fighterCount > 0 { derived = max(derived, 4) }
        if unlockedTech.count >= 2 { derived = max(derived, 4) }
        if armorLevel >= 3 { derived = max(derived, 4) }
        if !villagerJobs.isEmpty { derived = max(derived, 4) }
        if derived > coreLevel {
            coreLevel = derived
        }
        coreLevel = min(5, max(1, coreLevel))
        applyCoreVisual()
    }

    // MARK: Objectives (fixed teaching order, v16)

    var objectiveText: String {
        switch objectiveIndex {
        case 0: return "🎯 Punch trees and harvest 15 resources (\(min(totalHarvested, 15))/15)"
        case 1: return "🎯 Open 📦 Inventory and place a Crafting Table 🔨"
        case 2: return "🎯 At the table, build a Lumber Extractor facing a tree"
        case 3: return "🎯 Build a Stone Miner facing stone"
        case 4: return "🎯 Mine ⬛ coal, build a Coal Generator ⚡ and feed it coal — coal is your main power!"
        case 5: return "🎯 Belt line: 2+ Conveyors into a Big Chest 📦"
        case 6: return "🎯 Upgrade the Core to Lv 2 in the Guide (Automation era)"
        case 7: return "🎯 Build a Mineral Drill facing iron/copper/coal"
        case 8: return "🎯 Build a Refinery, refine 5 items (\(min(totalRefined, 5))/5)"
        case 9: return "🎯 Upgrade the Core to Lv 3 (Industry era)"
        case 10: return "🎯 Build a Gear Crafter and make a Gear ⚙️"
        case 11: return "🎯 Build a Charging Station 🔋, then a Helper Robot 🤖"
        case 12: return "🎯 Upgrade the Core to Lv 4 (Village era)"
        case 13: return "🎯 House a villager: bed in a walled room (sawmill planks + sheep wool)"
        case 14: return "🎯 Build a Fighter Robot 🛡️ and clear an enemy lair"
        case 15: return "🎯 Research Table 🔬: research your first tech (choose a branch!)"
        case 16: return "🎯 Upgrade the Core to Lv 5 (Expedition era)"
        case 17: return "🎯 Build a Cave Portal 🕳️ or two Train Stations 🚉"
        default: return "🎯 Free play — contracts, landmarks far away, grow your factory!"
        }
    }

    func objectiveComplete(_ index: Int) -> Bool {
        switch index {
        case 0: return totalHarvested >= 15
        case 1: return countBuildings(.craftingTable) >= 1
        case 2: return countBuildings(.lumberExtractor) >= 1
        case 3: return countBuildings(.stoneMiner) >= 1
        case 4: return countBuildings(.generator) >= 1
        case 5: return countBuildings(.storage) >= 1 && countBuildings(.conveyor) >= 2
        case 6: return coreLevel >= 2
        case 7: return countBuildings(.mineralDrill) >= 1
        case 8: return countBuildings(.refinery) >= 1 && totalRefined >= 5
        case 9: return coreLevel >= 3
        case 10: return countBuildings(.gearCrafter) >= 1
            && (amount(.gear) >= 1 || countBuildings(.chargingStation) >= 1 || !robots.isEmpty)
        case 11: return countBuildings(.chargingStation) >= 1 && !robots.isEmpty
        case 12: return coreLevel >= 4
        case 13: return !villagers.isEmpty
        case 14: return fighterCount >= 1 && !clearedLairs.isEmpty
        case 15: return countBuildings(.researchTable) >= 1 && !unlockedTech.isEmpty
        case 16: return coreLevel >= 5
        case 17: return countBuildings(.cavePortal) >= 1 || countBuildings(.trainStation) >= 2
        default: return false
        }
    }

    func checkObjectives() {
        var advanced: Bool = true
        while advanced && objectiveIndex <= 17 {
            if objectiveComplete(objectiveIndex) {
                objectiveIndex += 1
                _ = addResource(.wood, 10, ignoreCapacity: true)
                _ = addResource(.stone, 10, ignoreCapacity: true)
                showMessage("✅ Objective complete! Reward: +10 🪵 +10 🪨", seconds: 4)
            } else {
                advanced = false
            }
        }
    }

    /// Old saves stored the v15 objective index. Never send an
    /// advanced player back to punching trees: recompute progress
    /// from what their base proves, keeping the furthest point.
    func remapObjectiveFromState(savedIndex: Int) {
        objectiveIndex = 0
        var guardCount: Int = 0
        while objectiveIndex <= 17 && objectiveComplete(objectiveIndex) && guardCount < 30 {
            objectiveIndex += 1
            guardCount += 1
        }
        // A brand-new player keeps 0; an old save with no buildings
        // but a mid index (demolished base) keeps a clamped index.
        // High-water mark: demolishing a machine never sends an
        // advanced player backward (v16 index space only).
        if coreLevel >= 2 || totalBuilt > 5 {
            objectiveIndex = max(objectiveIndex, min(max(savedIndex, 0), 18))
        }
        objectiveIndex = min(max(objectiveIndex, 0), 18)
    }

    // MARK: Landmarks (deterministic, far from spawn)

    struct Landmark {
        let id: String
        let name: String
        let position: SCNVector3
        let nodeKind: NodeKind
    }

    var landmarkDefinitions: [Landmark] {
        var rng: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed &+ 777001, chunkX: 31, chunkZ: -17))
        let specs: [(String, String, NodeKind)] = [
            ("grove", "Ancient Grove", .tree),
            ("spire", "Crystal Spire", .richCrystal),
            ("canyon", "Gold Canyon", .gold),
            ("ruin", "Sunken Ruin", .crystal)
        ]
        var result: [Landmark] = []
        for (index, spec) in specs.enumerated() {
            let angle: Float = Float(index) * Float.pi / 2 + rng.rangeFloat(-0.5, 0.5)
            let radius: Float = rng.rangeFloat(135, 185)
            let position: SCNVector3 = SCNVector3(x: sinf(angle) * radius, y: 0,
                                                  z: cosf(angle) * radius)
            result.append(Landmark(id: spec.0, name: spec.1,
                                   position: position, nodeKind: spec.2))
        }
        return result
    }

    var landmarkHintText: String {
        var best: Landmark?
        var bestDistance: Float = 99999
        for landmark in landmarkDefinitions where !discoveredLandmarks.contains(landmark.id) {
            let distance: Float = distanceXZ(playerPosition, landmark.position)
            if distance < bestDistance {
                bestDistance = distance
                best = landmark
            }
        }
        guard let target = best else {
            return "All 4 landmarks discovered. Explorer!"
        }
        let dx: Float = target.position.x - playerPosition.x
        let dz: Float = target.position.z - playerPosition.z
        var direction: String = "north"
        if abs(dx) > abs(dz) {
            direction = dx > 0 ? "east" : "west"
        } else {
            direction = dz > 0 ? "south" : "north"
        }
        return "Landmark hint: something rich lies \(Int(bestDistance))m \(direction). Take a Fighter Robot and a Battery for lamps."
    }

    /// Called on the objective timer (not per frame).
    func checkLandmarks() {
        for landmark in landmarkDefinitions {
            if discoveredLandmarks.contains(landmark.id) { continue }
            if distanceXZ(playerPosition, landmark.position) < 18 {
                discoveredLandmarks.insert(landmark.id)
                coins += 150
                _ = addResource(.crystal, 3, ignoreCapacity: true)
                showMessage("🗺️ Discovered \(landmark.name)! Reward: +150 coins +3 💎. Rich nodes here!", seconds: 6)
                checkAchievements()
                saveGame()
            }
        }
    }

    /// Chunk-gen hook: if a landmark centre falls in this chunk,
    /// add its marker visual + rich nodes to the chunk root.
    func addLandmarkIfNeeded(key: ChunkKey, root: SCNNode,
                             centerX: Float, centerZ: Float) {
        for landmark in landmarkDefinitions {
            let localX: Float = landmark.position.x - centerX
            let localZ: Float = landmark.position.z - centerZ
            if abs(localX) > chunkSize / 2 || abs(localZ) > chunkSize / 2 {
                continue
            }
            // Marker: tall glowing pillar so it reads from far away.
            let pillar: SCNNode = addCone(topRadius: 0.4, bottomRadius: 2.2,
                                          height: 13,
                                          color: UIColor(rgb: 0xB07FE8),
                                          x: localX, y: 6.5, z: localZ,
                                          parent: root, emissive: true)
            pillar.castsShadow = false
            _ = addSphere(radius: 1.1, color: UIColor(rgb: 0xFFE08A),
                          x: localX, y: 13.6, z: localZ,
                          parent: root, emissive: true)
            for index in 0..<6 {
                let angle: Float = Float(index) / 6 * Float.pi * 2
                let offsetX: Float = sinf(angle) * 6.5
                let offsetZ: Float = cosf(angle) * 6.5
                let id: String = "landmark-\(landmark.id)-\(index)"
                var amount: Int = landmark.nodeKind.startingAmount * 3
                if let savedAmount = remainingResources[id] {
                    amount = savedAmount
                }
                if amount <= 0 { continue }
                var visualRNG: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed &+ index &* 31337, chunkX: key.x, chunkZ: key.z))
                let visual: SCNNode = makeResourceVisual(kind: landmark.nodeKind, rng: &visualRNG)
                visual.position = SCNVector3(x: localX + offsetX, y: 0, z: localZ + offsetZ)
                visual.scale = SCNVector3(x: 1.5, y: 1.5, z: 1.5)
                root.addChildNode(visual)
                let worldPosition: SCNVector3 = SCNVector3(x: landmark.position.x + offsetX,
                                                           y: 0,
                                                           z: landmark.position.z + offsetZ)
                resources[id] = ResourceNode(id: id, kind: landmark.nodeKind,
                                             amount: amount, position: worldPosition,
                                             node: visual, chunk: key, baseScale: 1.5)
            }
        }
    }
}
