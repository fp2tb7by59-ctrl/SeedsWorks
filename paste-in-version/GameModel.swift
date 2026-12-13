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

    // Progress
    var totalHarvested: Int = 0
    var totalRefined: Int = 0
    var totalCrystal: Int = 0
    var totalBuilt: Int = 0
    var enemiesDefeated: Int = 0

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
        var capacity: Int = hasBackpack ? 300 : 180
        for building in buildings {
            if building.kind == .storage {
                capacity += 200
            }
        }
        return capacity
    }

    var powerGenerated: Int {
        var total: Int = 35
        for building in buildings {
            total += building.kind.powerGenerated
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
        case 0: return "🎯 Harvest 15 resources (\(min(totalHarvested, 15))/15)"
        case 1: return "🎯 Place a Crafting Table 🔨 (hotbar)"
        case 2: return "🎯 At the table, craft a Lumber Extractor"
        case 3: return "🎯 Craft a Stone Miner near stone"
        case 4: return "🎯 Craft your first Helper Robot 🤖"
        case 5: return "🎯 Craft a Storage Silo"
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

    // MARK: Starting / resetting

    func randomSeed() {
        let value: Int = Int.random(in: 1000...999999)
        seedText = String(value)
    }

    func startNewGame() {
        saveDeleted = false
        let parsed: Int = Int(seedText.filter { $0.isNumber }) ?? 12345
        let chosenSeed: Int = parsed == 0 ? 12345 : parsed
        resetWorld(newSeed: chosenSeed)
        inventory[.wood] = 15
        inventory[.stone] = 10
        showMessage("Left joystick moves (push fully to sprint). Harvest trees and stone, build from the hotbar.", seconds: 5)
        phase = .playing
        saveGame()
    }

    func continueGame() {
        guard let data = UserDefaults.standard.data(forKey: saveKey) else {
            showMessage("No saved world found.")
            return
        }
        do {
            let saved: SavedGame = try JSONDecoder().decode(SavedGame.self, from: data)
            resetWorld(newSeed: saved.seed, loadChunks: false)
            for kind in ResourceKind.allCases {
                inventory[kind] = saved.inventory[kind.rawValue] ?? 0
            }
            remainingResources = saved.remainingResources
            objectiveIndex = saved.objectiveIndex
            totalHarvested = saved.totalHarvested
            totalRefined = saved.totalRefined
            totalCrystal = saved.totalCrystal
            totalBuilt = saved.totalBuilt
            clearedLairs = Set(saved.clearedLairs ?? [])
            lairEnemyCounts = saved.lairEnemyCounts ?? [:]
            enemiesDefeated = saved.enemiesDefeated ?? 0
            playerHealth = saved.playerHealth ?? 100
            axeLevel = saved.axeLevel ?? 0
            pickLevel = saved.pickLevel ?? 0
            swordLevel = saved.swordLevel ?? 0
            hasArmor = saved.hasArmor ?? false
            hasBoots = saved.hasBoots ?? false
            hasBackpack = saved.hasBackpack ?? false
            savedVillagerQuests = saved.villagerQuests ?? [:]
            helperGuardMode = saved.helperGuardMode ?? false
            fighterGuardMode = saved.fighterGuardMode ?? false
            playerPosition = SCNVector3(x: saved.playerX, y: 0, z: saved.playerZ)
            playerNode.position = playerPosition

            for item in saved.buildings {
                let position: SCNVector3 = SCNVector3(x: item.x, y: 0, z: item.z)
                let visual: SCNNode = makeBuildingVisual(kind: item.kind, ghost: false)
                visual.position = position
                visual.eulerAngles.y = item.rotation
                scene.rootNode.addChildNode(visual)
                let building: Building = Building(id: item.id, kind: item.kind, position: position, rotation: item.rotation, outputKind: item.outputKind, node: visual)
                buildings.append(building)
            }
            for item in saved.robots {
                spawnRobot(at: SCNVector3(x: item.x, y: 0, z: item.z), id: item.id, kind: item.kind ?? .helper, health: item.health, carryKind: item.carryKind, carryAmount: item.carryAmount ?? 0)
            }
            // Credit resources that were riding belts at save time.
            if let beltCargo = saved.beltCargo {
                for rawKind in beltCargo {
                    if let kind = ResourceKind(rawValue: rawKind) {
                        _ = addResource(kind, 1, ignoreCapacity: true)
                    }
                }
            }
            saveDeleted = false
            // Reload chunks last, so saved remaining amounts apply and
            // resources do not spawn inside restored machines.
            clearChunks()
            loadInitialChunks()
            seedText = String(saved.seed)
            updateCamera(snap: true)
            phase = .playing
            showMessage("Welcome back to seed \(saved.seed).", seconds: 3)
        } catch {
            showMessage("That save could not be loaded. Start a new world.")
            hasSave = false
        }
    }

    func resetWorld(newSeed: Int, loadChunks: Bool = true) {
        seed = newSeed
        for kind in ResourceKind.allCases {
            inventory[kind] = 0
        }
        objectiveIndex = 0
        totalHarvested = 0
        totalRefined = 0
        totalCrystal = 0
        totalBuilt = 0
        enemiesDefeated = 0
        playerHealth = 100
        hurtTimer = 99
        jumpY = 0
        jumpVelocity = 0
        elapsed = 0
        selectedBuilding = nil
        showCrafting = false
        showMap = false
        talkingVillager = nil
        axeLevel = 0
        pickLevel = 0
        swordLevel = 0
        hasArmor = false
        hasBoots = false
        hasBackpack = false
        helperGuardMode = false
        fighterGuardMode = false
        sprinting = false
        joystickX = 0
        joystickY = 0
        velocityX = 0
        velocityZ = 0
        playerPosition = SCNVector3(x: 0, y: 0, z: 7)
        playerHeading = Float.pi
        cameraYaw = 0
        cameraPitch = 0.48
        cameraDistance = 15
        remainingResources = [:]
        buildings = []
        robots = []
        enemies = []
        lairs = [:]
        clearedLairs = []
        lairEnemyCounts = [:]
        beltItems = []
        villagers = []
        savedVillagerQuests = [:]
        previewNode = nil
        previewBaseMaterial = nil

        // Rebuild inside the SAME scene object: SwiftUI may not swap the
        // SCNView's scene, which left the old world on screen while the
        // game (and map) moved in the new one.
        setupScene()
        if loadChunks {
            loadInitialChunks()
        }
        updateCamera(snap: true)
    }

    func pauseGame() {
        if phase == .playing {
            phase = .paused
            joystickX = 0
            joystickY = 0
            saveGame()
        }
    }

    func resumeGame() {
        phase = .playing
    }

    func saveAndGoToMenu() {
        saveGame()
        phase = .menu
        joystickX = 0
        joystickY = 0
    }

    // MARK: Saving

    func saveGame() {
        if saveDeleted {
            return
        }
        if phase == .menu && buildings.isEmpty && totalHarvested == 0 {
            return
        }
        var savedInventory: [String: Int] = [:]
        for kind in ResourceKind.allCases {
            savedInventory[kind.rawValue] = amount(kind)
        }
        var savedBuildings: [SavedBuilding] = []
        for building in buildings {
            let item: SavedBuilding = SavedBuilding(
                id: building.id,
                kind: building.kind,
                x: building.position.x,
                z: building.position.z,
                rotation: building.rotation,
                outputKind: building.outputKind
            )
            savedBuildings.append(item)
        }
        var savedRobots: [SavedRobot] = []
        for robot in robots {
            savedRobots.append(SavedRobot(id: robot.id, x: robot.position.x, z: robot.position.z, kind: robot.kind, health: robot.health, carryKind: robot.carryKind, carryAmount: robot.carryAmount))
        }
        // Remember partially harvested nodes that are currently loaded.
        for resource in resources.values {
            if resource.amount == resource.kind.startingAmount {
                remainingResources.removeValue(forKey: resource.id)
            } else {
                remainingResources[resource.id] = resource.amount
            }
        }
        let saved: SavedGame = SavedGame(
            seed: seed,
            inventory: savedInventory,
            buildings: savedBuildings,
            robots: savedRobots,
            playerX: playerPosition.x,
            playerZ: playerPosition.z,
            objectiveIndex: objectiveIndex,
            remainingResources: remainingResources,
            totalHarvested: totalHarvested,
            totalRefined: totalRefined,
            totalCrystal: totalCrystal,
            totalBuilt: totalBuilt,
            clearedLairs: Array(clearedLairs),
            lairEnemyCounts: lairEnemyCounts,
            playerHealth: playerHealth,
            enemiesDefeated: enemiesDefeated,
            axeLevel: axeLevel,
            pickLevel: pickLevel,
            swordLevel: swordLevel,
            hasArmor: hasArmor,
            hasBoots: hasBoots,
            hasBackpack: hasBackpack,
            villagerQuests: currentVillagerQuests(),
            helperGuardMode: helperGuardMode,
            fighterGuardMode: fighterGuardMode,
            beltCargo: beltItems.map { $0.kind.rawValue }
        )
        do {
            let data: Data = try JSONEncoder().encode(saved)
            UserDefaults.standard.set(data, forKey: saveKey)
            hasSave = true
        } catch {
            // Saving is best-effort; gameplay continues either way.
        }
    }
}
