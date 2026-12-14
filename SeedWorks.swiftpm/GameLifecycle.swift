import Foundation
import SceneKit
import UIKit

// Starting, resetting and saving, split from GameModel.swift for build speed.

extension GameModel {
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
        inventory[.wood] = 0
        inventory[.stone] = 0
        showMessage("Left joystick moves (push fully to sprint). Harvest trees and stone, build from the hotbar.", seconds: 5)
        phase = .playing
        saveGame()
    }

    func continueGame() {
        if currentWorldID == nil, let first = worlds.first {
            currentWorldID = first.id
            applyWorldSettings(first)
        }
        guard let data = UserDefaults.standard.data(forKey: activeSaveKey) else {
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
                building.buffer = item.buffer ?? 0
                building.bufferKind = item.bufferKind
                building.health = item.health ?? 100
                building.level = item.level ?? 1
                building.fuel = item.fuel ?? 0
                building.inputIron = item.inputIron ?? 0
                building.inputCopper = item.inputCopper ?? 0
                building.inputCoal = item.inputCoal ?? 0
                building.filterKind = item.filterKind
                building.inputWood = item.inputWood ?? 0
                building.inputStone = item.inputStone ?? 0
                building.charge = item.charge ?? 0
                building.inputGold = item.inputGold ?? 0
                buildings.append(building)
            }
            for item in saved.robots {
                spawnRobot(at: SCNVector3(x: item.x, y: 0, z: item.z), id: item.id, kind: item.kind ?? .helper, health: item.health, carryKind: item.carryKind, carryAmount: item.carryAmount ?? 0)
                if let robot = robots.last {
                    robot.battery = item.battery ?? 100
                }
            }
            // Credit resources that were riding belts at save time.
            if let beltCargo = saved.beltCargo {
                for rawKind in beltCargo {
                    if let kind = ResourceKind(rawValue: rawKind) {
                        _ = addResource(kind, 1, ignoreCapacity: true)
                    }
                }
            }
            totalCooked = saved.totalCooked ?? 0
            totalPlanted = saved.totalPlanted ?? 0
            hunger = saved.hunger ?? 100
            unlockedAchievements = Set(saved.achievements ?? [])
            dayTime = saved.dayTime ?? 0.34
            dayCount = saved.dayCount ?? 1
            coins = saved.coins ?? 0
            weather = WeatherKind(rawValue: saved.weather ?? "clear") ?? .clear
            unlockedTech = Set(saved.tech ?? [])
            armorLevel = saved.armorLevel ?? (hasArmor ? 2 : 0)
            coreLevel = min(5, max(1, saved.coreLevel ?? 1))
            contractsCompleted = saved.contractsCompleted ?? 0
            contracts = saved.contracts ?? []
            villagerJobs = saved.villagerJobs ?? [:]
            discoveredLandmarks = Set(saved.discoveredLandmarks ?? [])
            jobTimer = 0
            for item in saved.plantedTrees ?? [] {
                spawnPlantedTree(id: item.id, position: SCNVector3(x: item.x, y: 0, z: item.z), growth: item.growth)
            }
            saveDeleted = false
            // Reload chunks last, so saved remaining amounts apply and
            // resources do not spawn inside restored machines.
            clearChunks()
            loadInitialChunks()
            // v16 grandfathering: era/Core from buildings owned,
            // objective recomputed from state (old index ignored
            // for any base that proves it is further along).
            deriveCoreLevelFromBuildings()
            remapObjectiveFromState(savedIndex: saved.objectiveIndex)
            ensureContracts()
            inCave = saved.inCave ?? false
            caveReturnPosition = SCNVector3(x: saved.caveReturnX ?? 0, y: 0, z: saved.caveReturnZ ?? 7)
            if inCave && !caveBuilt {
                buildCave()
                caveBuilt = true
            }
            if !inCave && abs(playerPosition.x) > 1500 {
                playerPosition = caveReturnPosition
            }
            spawnTrainCartIfNeeded()
            refreshPower()
            seedText = String(saved.seed)
            updateCamera(snap: true)
            phase = .playing
            showMessage("Welcome back to seed \(saved.seed).", seconds: 3)
        } catch {
            showMessage("That save could not be loaded. Start a new world.")
            hasSave = false
            UserDefaults.standard.removeObject(forKey: activeSaveKey)
        }
    }

    func resetWorld(newSeed: Int, loadChunks: Bool = true) {
        seed = newSeed
        for kind in ResourceKind.allCases {
            inventory[kind] = 0
        }
        objectiveIndex = 0
        hunger = 100
        dayTime = 0.34
        dayCount = 1
        coins = 0
        weather = .clear
        unlockedTech = []
        coreLevel = 1
        contracts = []
        contractsCompleted = 0
        villagerJobs = [:]
        discoveredLandmarks = []
        jobTimer = 0
        ensureContracts()
        inCave = false
        caveBuilt = false
        trainCarts = []
        totalCooked = 0
        totalPlanted = 0
        unlockedAchievements = []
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
        armorLevel = 0
        copiedLayout = []
        sheep = []
        pondCenters = [:]
        wireSignature = ""
        totalFishCaught = 0
        totalWoolSheared = 0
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
        plantedTrees = []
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
        ensureCurrentWorld()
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
                outputKind: building.outputKind,
                buffer: building.buffer,
                bufferKind: building.bufferKind,
                health: building.health,
                level: building.level,
                fuel: building.fuel,
                inputIron: building.inputIron,
                inputCopper: building.inputCopper,
                inputCoal: building.inputCoal,
                filterKind: building.filterKind,
                inputWood: building.inputWood,
                inputStone: building.inputStone,
                charge: building.charge,
                inputGold: building.inputGold
            )
            savedBuildings.append(item)
        }
        var savedRobots: [SavedRobot] = []
        for robot in robots {
            savedRobots.append(SavedRobot(id: robot.id, x: robot.position.x, z: robot.position.z, kind: robot.kind, health: robot.health, carryKind: robot.carryKind, carryAmount: robot.carryAmount, battery: robot.battery))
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
            beltCargo: beltItems.map { $0.kind.rawValue },
            plantedTrees: savedTrees(),
            totalCooked: totalCooked,
            totalPlanted: totalPlanted,
            hunger: hunger,
            achievements: Array(unlockedAchievements),
            dayTime: dayTime,
            dayCount: dayCount,
            coins: coins,
            weather: weather.rawValue,
            tech: Array(unlockedTech),
            armorLevel: armorLevel,
            coreLevel: coreLevel,
            contracts: contracts,
            contractsCompleted: contractsCompleted,
            villagerJobs: villagerJobs,
            discoveredLandmarks: Array(discoveredLandmarks),
            inCave: inCave,
            caveReturnX: caveReturnPosition.x,
            caveReturnZ: caveReturnPosition.z
        )
        do {
            let data: Data = try JSONEncoder().encode(saved)
            UserDefaults.standard.set(data, forKey: activeSaveKey)
            hasSave = true
            touchCurrentWorld()
        } catch {
            // Saving is best-effort; gameplay continues either way.
        }
    }

    func savedTrees() -> [SavedTree] {
        var trees: [SavedTree] = plantedTrees.map {
            SavedTree(id: $0.id, x: $0.position.x, z: $0.position.z, growth: $0.growth)
        }
        // Grown farm trees live in resources; save them as grown saplings.
        for resource in resources.values {
            if resource.id.hasPrefix("planted-"),
               let uuid = UUID(uuidString: String(resource.id.dropFirst(8))) {
                trees.append(SavedTree(id: uuid, x: resource.position.x, z: resource.position.z, growth: 1))
            }
        }
        return trees
    }
}
