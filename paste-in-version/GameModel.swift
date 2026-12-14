import Foundation
import SceneKit
import SwiftUI
import Combine

final class GameModel: ObservableObject {
    // UI state
    @Published var phase: GamePhase = .menu
    @Published var inventory: [ResourceKind: Int] = [:]
    @Published var message: String = ""
    @Published var seed: Int = 12345
    @Published var seedText: String = "12345"
    @Published var objectiveIndex: Int = 0
    @Published var selectedBuilding: BuildingKind?
    @Published var buildValid: Bool = false
    @Published var buildHint: String = ""
    @Published var nearbyText: String = ""
    @Published var hasSave: Bool = false
    @Published var sprinting: Bool = false
    @Published var playerHealth: Float = 100
    @Published var showCrafting: Bool = false
    @Published var showMap: Bool = false
    @Published var talkingVillager: Int?
    @Published var axeLevel: Int = 0
    @Published var pickLevel: Int = 0
    @Published var swordLevel: Int = 0
    @Published var hasArmor: Bool = false
    @Published var hasBoots: Bool = false
    @Published var hasBackpack: Bool = false
    @Published var helperGuardMode: Bool = false
    @Published var fighterGuardMode: Bool = false
    @Published var showSettings: Bool = false
    var saveDeleted: Bool = false
    @Published var sceneVersion: Int = 0

    // Settings (saved separately from the world)
    @Published var lookSensitivity: Double = 1.0
    @Published var invertLook: Bool = false
    @Published var settingsCameraDistance: Double = 15
    @Published var shadowsOn: Bool = true
    @Published var qualityHigh: Bool = true
    @Published var showCrosshair: Bool = true

    // Scene
    var scene: SCNScene = SCNScene()
    var cameraNode: SCNNode = SCNNode()
    var sunNode: SCNNode = SCNNode()
    var playerNode: SCNNode = SCNNode()
    var playerArm: SCNNode?
    var playerLeftArm: SCNNode?
    var playerLeftLeg: SCNNode?
    var playerRightLeg: SCNNode?
    var playerHead: SCNNode?
    var coreCrystal: SCNNode?
    var backdropNode: SCNNode = SCNNode()

    // Player and camera
    var playerPosition: SCNVector3 = SCNVector3(x: 0, y: 0, z: 6)
    var playerHeading: Float = Float.pi
    var velocityX: Float = 0
    var velocityZ: Float = 0
    var joystickX: Float = 0
    var joystickY: Float = 0
    var cameraYaw: Float = 0
    var cameraPitch: Float = 0.48
    var cameraDistance: Float = 15
    var walkPhase: Float = 0
    var swingTimer: Float = 0
    var jumpY: Float = 0
    var jumpVelocity: Float = 0
    var hurtTimer: Float = 99
    var attackCooldown: Float = 0

    // World
    let chunkSize: Float = 44
    let chunkRadius: Int = 2
    var chunks: [ChunkKey: SCNNode] = [:]
    var chunkQueue: [ChunkKey] = []
    var resources: [String: ResourceNode] = [:]
    var remainingResources: [String: Int] = [:]
    var buildings: [Building] = []
    var robots: [Robot] = []
    var enemies: [Enemy] = []
    var lairs: [String: Lair] = [:]
    var clearedLairs: Set<String> = []
    var lairEnemyCounts: [String: Int] = [:]
    var beltItems: [BeltItem] = []
    var villagers: [Villager] = []
    var savedVillagerQuests: [String: VillagerQuest] = [:]
    var villagerTimer: Float = 0
    let corePosition: SCNVector3 = SCNVector3(x: 0, y: 0, z: 0)

    // Build preview
    var previewNode: SCNNode?
    var previewBaseMaterial: SCNMaterial?
    var materialCache: [String: SCNMaterial] = [:]
    var previewPosition: SCNVector3 = SCNVector3(x: 0, y: 0, z: 0)
    var previewRotation: Float = 0
    var previewOffsetX: Float = 0
    var previewOffsetZ: Float = 0
    var plantedTrees: [PlantedTree] = []
    var wireRoot: SCNNode?
    var powerRefreshTimer: Float = 0
    var playerInsideSphere: Bool {
        return distanceXZ(playerPosition, corePosition) <= sphereRadius
    }
    let sphereRadius: Float = 30

    // Progress
    var totalHarvested: Int = 0
    var totalRefined: Int = 0
    var totalCrystal: Int = 0
    var totalBuilt: Int = 0
    var enemiesDefeated: Int = 0
    var totalCooked: Int = 0
    var totalPlanted: Int = 0
    @Published var hunger: Float = 100
    var unlockedAchievements: Set<String> = []
    var achievementTimer: Float = 0
    var wireSignature: String = ""
    var dayTime: Float = 0.34
    var dayCount: Int = 1
    var ambientNode: SCNNode?
    var moonNode: SCNNode?
    var starsNode: SCNNode?
    var weather: WeatherKind = .clear
    var weatherTimer: Float = 90
    var rainNode: SCNNode?
    var pondCenters: [SCNVector3] = []
    var coins: Int = 0
    var totalFishCaught: Int = 0
    var lastHoneyHarvest: Float = -999
    var unlockedTech: Set<String> = []
    var copiedLayout: [CopiedPiece] = []
    var inCave: Bool = false
    var caveBuilt: Bool = false
    var caveReturnPosition: SCNVector3 = SCNVector3(x: 0, y: 0, z: 7)
    var trainCarts: [TrainCart] = []
    var sheep: [Sheep] = []
    var sheepTimer: Float = 0
    var totalWoolSheared: Int = 0
    @Published var armorLevel: Int = 0
    var armorDamageFactor: Float {
        switch armorLevel {
        case 1: return 0.78
        case 2: return 0.58
        case 3: return 0.42
        case 4: return 0.28
        default: return hasArmor ? 0.55 : 1
        }
    }
    var armorName: String {
        switch armorLevel {
        case 1: return "Wool Armor"
        case 2: return "Iron Armor"
        case 3: return "Gold Armor"
        case 4: return "Crystal Armor"
        default: return hasArmor ? "Scrap Armor" : "No armor"
        }
    }

    // Timers
    var elapsed: Float = 0
    var messageTimer: Float = 0
    var chunkTimer: Float = 0
    var objectiveTimer: Float = 0
    var autosaveTimer: Float = 0
    var nearbyTimer: Float = 0
    var powerWarningTimer: Float = 0

    let saveKey: String = "SeedWorksSaveV1"

    init() {
        for kind in ResourceKind.allCases {
            inventory[kind] = 0
        }
        hasSave = UserDefaults.standard.data(forKey: saveKey) != nil
        loadSettings()
        setupScene()
        loadInitialChunks()
        updateCamera(snap: true)
    }

    // MARK: Inventory

    func amount(_ kind: ResourceKind) -> Int {
        return inventory[kind] ?? 0
    }

    var totalStored: Int {
        var total: Int = 0
        for kind in ResourceKind.allCases {
            total += amount(kind)
        }
        return total
    }

    var storageCapacity: Int {
        var capacity: Int = hasBackpack ? 340 : 220
        for building in buildings {
            if building.kind == .storage {
                capacity += 300
            }
        }
        return capacity
    }

    var powerGenerated: Int {
        var total: Int = 45
        for building in buildings {
            if building.kind == .generator {
                if building.fuel > 0 { total += 80 }
            } else if building.kind == .solarPanel {
                total += Int(Float(building.kind.powerGenerated) * daylightFactor * weather.solarFactor * (unlockedTech.contains("solarMk2") ? 1.6 : 1))
            } else {
                total += building.kind.powerGenerated
            }
        }
        return total
    }

    var powerUsed: Int {
        var total: Int = 0
        for building in buildings {
            total += building.kind.powerUse
        }
        for robot in robots {
            total += robot.kind == .fighter ? BuildingKind.fighterRobot.powerUse : BuildingKind.robot.powerUse
        }
        return total
    }

    var hasEnoughPower: Bool {
        return powerUsed <= powerGenerated
    }

    @discardableResult
    func addResource(_ kind: ResourceKind, _ count: Int, ignoreCapacity: Bool = false) -> Bool {
        if count <= 0 { return true }
        if !ignoreCapacity && totalStored + count > storageCapacity {
            return false
        }
        inventory[kind] = amount(kind) + count
        if kind == .crystal {
            totalCrystal += count
        }
        return true
    }

    func canAfford(cost: [(ResourceKind, Int)]) -> Bool {
        for item in cost {
            if amount(item.0) < item.1 {
                return false
            }
        }
        return true
    }

    func canAfford(_ kind: BuildingKind) -> Bool {
        return canAfford(cost: kind.cost)
    }

    // Adds as much as fits; returns how many were accepted.
    @discardableResult
    func addResourcePartial(_ kind: ResourceKind, _ count: Int) -> Int {
        let space: Int = max(0, storageCapacity - totalStored)
        let accepted: Int = min(count, space)
        if accepted > 0 {
            _ = addResource(kind, accepted)
        }
        return accepted
    }

    func spendCost(_ kind: BuildingKind) {
        for item in kind.cost {
            inventory[item.0] = amount(item.0) - item.1
        }
    }

    func showMessage(_ text: String, seconds: Float = 3.0) {
        message = text
        messageTimer = seconds
    }

    // MARK: Objectives

    var objectiveText: String {
        switch objectiveIndex {
        case 0: return "🎯 Punch trees and harvest 15 resources (\(min(totalHarvested, 15))/15)"
        case 1: return "🎯 Open 📦 Inventory and place a Crafting Table 🔨"
        case 2: return "🎯 At the table, craft a Lumber Extractor"
        case 3: return "🎯 Craft a Stone Miner near stone"
        case 4: return "🎯 Build a Charging Station 🔋, then a Helper Robot 🤖"
        case 5: return "🎯 Craft a Big Chest 📦"
        case 6: return "🎯 Craft a Refinery, refine 5 items (\(min(totalRefined, 5))/5)"
        case 7: return "🎯 Craft a Solar Panel for more power"
        case 8: return "🎯 Craft a Mineral Drill near ore"
        case 9: return "🎯 Craft a Fighter Robot 🛡️"
        case 10: return "🎯 Clear an enemy lair, collect 5 Crystal (\(min(totalCrystal, 5))/5)"
        case 11: return "🎯 Grow your base: 12 machines, villagers will move in!"
        default: return "🎯 Free play — help your villagers, grow your factory!"
        }
    }

    func countBuildings(_ kind: BuildingKind) -> Int {
        var total: Int = 0
        for building in buildings {
            if building.kind == kind {
                total += 1
            }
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

    func objectiveComplete(_ index: Int) -> Bool {
        switch index {
        case 0: return totalHarvested >= 15
        case 1: return countBuildings(.craftingTable) >= 1
        case 2: return countBuildings(.lumberExtractor) >= 1
        case 3: return countBuildings(.stoneMiner) >= 1
        case 4: return robots.count >= 1
        case 5: return countBuildings(.storage) >= 1
        case 6: return countBuildings(.refinery) >= 1 && totalRefined >= 5
        case 7: return countBuildings(.solarPanel) >= 1
        case 8: return countBuildings(.mineralDrill) >= 1
        case 9: return fighterCount >= 1
        case 10: return clearedLairs.count >= 1 && totalCrystal >= 5
        case 11: return totalBuilt >= 12
        default: return false
        }
    }

    func checkObjectives() {
        var advanced: Bool = true
        while advanced && objectiveIndex <= 11 {
            if objectiveComplete(objectiveIndex) {
                objectiveIndex += 1
                addResource(.wood, 10, ignoreCapacity: true)
                addResource(.stone, 10, ignoreCapacity: true)
                showMessage("✅ Objective complete! Reward: +10 🪵 +10 🪨", seconds: 4)
            } else {
                advanced = false
            }
        }
    }

}
