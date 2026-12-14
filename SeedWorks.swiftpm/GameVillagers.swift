import Foundation
import SceneKit
import UIKit

extension GameModel {

    var villagerNames: [String] {
        return ["Mia", "Leo", "Sofia", "Ben", "Lena", "Finn"]
    }

    /// A villager needs a bed inside a walled room (4+ wall pieces
    /// near the bed), plus their own requirement.
    func validBedCount() -> Int {
        var count: Int = 0
        for bed in buildings where bed.kind == .bed {
            var walls: Int = 0
            for other in buildings {
                if other.kind == .wall || other.kind == .windowWall
                    || other.kind == .door || other.kind == .stoneWall {
                    if distanceXZ(bed.position, other.position) < 7 {
                        walls += 1
                    }
                }
            }
            if walls >= 4 { count += 1 }
        }
        return count
    }

    func villagerRequirementMet(index: Int) -> Bool {
        switch index {
        case 0: return true
        case 1: return countBuildings(.storage) >= 1
        case 2: return countBuildings(.lampPost) >= 2
        case 3: return countBuildings(.refinery) >= 1
        case 4: return robots.count >= 1
        default: return countBuildings(.generator) >= 2
        }
    }

    func villagerRequirementText(index: Int) -> String {
        switch index {
        case 0: return "bed in a walled room"
        case 1: return "bed + room + a Big Chest 📦"
        case 2: return "bed + room + 2 Lamp Posts 💡"
        case 3: return "bed + room + a Refinery 🏭"
        case 4: return "bed + room + a Robot 🤖"
        default: return "bed + room + 2 Coal Generators ⚡ (solar is too weak!)"
        }
    }

    var desiredVillagerCount: Int {
        var count: Int = 0
        let beds: Int = validBedCount()
        while count < villagerCap && count < beds && villagerRequirementMet(index: count) {
            count += 1
        }
        return count
    }

    var currentDayNumber: Int {
        // Local calendar day, so quests reset at the player's midnight.
        let calendar: Calendar = Calendar.current
        return calendar.ordinality(of: .day, in: .era, for: Date()) ?? 0
    }

    func currentVillagerQuests() -> [String: VillagerQuest] {
        var result: [String: VillagerQuest] = savedVillagerQuests
        for villager in villagers {
            if let quest = villager.quest {
                result[String(villager.index)] = quest
            }
        }
        return result
    }

    func updateVillagers(dt: Float) {
        villagerTimer += dt
        if villagerTimer >= 2.5 {
            villagerTimer = 0
            while villagers.count < desiredVillagerCount {
                spawnVillager(index: villagers.count)
            }
        }

        for villager in villagers {
            ensureQuest(for: villager)
            if let marker = villager.node.childNode(withName: "questMarker", recursively: false) {
                let questDone: Bool = villager.quest?.claimed ?? false
                marker.isHidden = questDone
                marker.position.y = 3.12 + sinf(elapsed * 3 + Float(villager.index)) * 0.12
            }

            let distance: Float = distanceXZ(villager.position, villager.targetPosition)
            if distance < 0.5 {
                villager.waitTimer -= dt
                if villager.waitTimer <= 0 {
                    villager.waitTimer = Float.random(in: 2...6)
                    // Wander around the base, near machines and the Core.
                    var anchor: SCNVector3 = corePosition
                    if !buildings.isEmpty && Bool.random() {
                        let randomBuilding: Building = buildings[Int.random(in: 0..<buildings.count)]
                        anchor = randomBuilding.position
                    }
                    let angle: Float = Float.random(in: 0...(Float.pi * 2))
                    let radius: Float = Float.random(in: 2.5...7)
                    villager.targetPosition = SCNVector3(
                        x: anchor.x + sinf(angle) * radius,
                        y: 0,
                        z: anchor.z + cosf(angle) * radius
                    )
                }
            } else {
                let dx: Float = villager.targetPosition.x - villager.position.x
                let dz: Float = villager.targetPosition.z - villager.position.z
                let length: Float = sqrtf(dx * dx + dz * dz)
                villager.heading = atan2f(dx, dz)
                let step: Float = min(length, 2.1 * dt)
                villager.position.x += dx / length * step
                villager.position.z += dz / length * step
                villager.walkPhase += dt * 7
            }

            // Face the player when close, like they want to talk.
            if distanceXZ(villager.position, playerPosition) < 4 {
                let dx: Float = playerPosition.x - villager.position.x
                let dz: Float = playerPosition.z - villager.position.z
                villager.heading = atan2f(dx, dz)
            }
            let bob: Float = distance >= 0.5 ? abs(sinf(villager.walkPhase)) * 0.07 : 0
            villager.node.position = SCNVector3(x: villager.position.x, y: bob, z: villager.position.z)
            villager.node.eulerAngles.y = villager.heading
        }
    }

    func spawnVillager(index: Int) {
        let name: String = villagerNames[index % villagerNames.count]
        let angle: Float = Float(index) * 1.15 + 0.6
        let spawnPosition: SCNVector3 = SCNVector3(x: sinf(angle) * 6, y: 0, z: cosf(angle) * 6 + 3)
        let visual: SCNNode = makeVillagerVisual(index: index)
        visual.position = spawnPosition
        scene.rootNode.addChildNode(visual)
        let villager: Villager = Villager(index: index, name: name, position: spawnPosition, node: visual)
        if let savedQuest = savedVillagerQuests[String(index)] {
            villager.quest = savedQuest
        }
        villagers.append(villager)
        ensureQuest(for: villager)
        if phase == .playing {
            showMessage("🏡 \(name) moved into your base! Talk to \(name) for a daily quest.", seconds: 5)
        }
    }

    func nearestVillager(maxDistance: Float) -> Villager? {
        var best: Villager?
        var bestDistance: Float = maxDistance
        for villager in villagers {
            let distance: Float = distanceXZ(playerPosition, villager.position)
            if distance < bestDistance {
                bestDistance = distance
                best = villager
            }
        }
        return best
    }

    // MARK: Daily quests

    func ensureQuest(for villager: Villager) {
        let today: Int = currentDayNumber
        if let quest = villager.quest, quest.day == today {
            return
        }
        var rng: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed + today * 131, chunkX: villager.index * 17 + 5, chunkZ: today % 997))
        let roll: Int = rng.nextInt(6)
        var quest: VillagerQuest
        switch roll {
        case 0:
            let resources: [ResourceKind] = [.wood, .stone, .ironOre, .copperOre]
            let resource: ResourceKind = resources[rng.nextInt(resources.count)]
            quest = VillagerQuest(day: today, kind: .deliver, resource: resource, target: rng.rangeInt(10, 25), baseline: 0, claimed: false, rewardResource: .crystal, rewardAmount: rng.rangeInt(1, 3))
        case 1:
            quest = VillagerQuest(day: today, kind: .harvest, resource: nil, target: rng.rangeInt(20, 40), baseline: totalHarvested, claimed: false, rewardResource: .ironPlate, rewardAmount: rng.rangeInt(2, 4))
        case 2:
            quest = VillagerQuest(day: today, kind: .build, resource: nil, target: rng.rangeInt(2, 4), baseline: totalBuilt, claimed: false, rewardResource: .copperWire, rewardAmount: rng.rangeInt(4, 8))
        case 3:
            quest = VillagerQuest(day: today, kind: .refine, resource: nil, target: rng.rangeInt(5, 12), baseline: totalRefined, claimed: false, rewardResource: .crystal, rewardAmount: rng.rangeInt(1, 2))
        case 4:
            quest = VillagerQuest(day: today, kind: .defeat, resource: nil, target: rng.rangeInt(3, 6), baseline: enemiesDefeated, claimed: false, rewardResource: .ironPlate, rewardAmount: rng.rangeInt(3, 5))
        default:
            quest = VillagerQuest(day: today, kind: .clearLair, resource: nil, target: 1, baseline: clearedLairs.count, claimed: false, rewardResource: .crystal, rewardAmount: rng.rangeInt(3, 5))
        }
        villager.quest = quest
    }

    func questProgress(_ quest: VillagerQuest) -> Int {
        switch quest.kind {
        case .deliver:
            if let resource = quest.resource {
                return min(amount(resource), quest.target)
            }
            return 0
        case .harvest:
            return min(max(0, totalHarvested - quest.baseline), quest.target)
        case .build:
            return min(max(0, totalBuilt - quest.baseline), quest.target)
        case .refine:
            return min(max(0, totalRefined - quest.baseline), quest.target)
        case .defeat:
            return min(max(0, enemiesDefeated - quest.baseline), quest.target)
        case .clearLair:
            return min(max(0, clearedLairs.count - quest.baseline), quest.target)
        }
    }

    func questText(for villager: Villager) -> String {
        guard let quest = villager.quest else {
            return "No quest today. Come back tomorrow!"
        }
        if quest.claimed {
            return "Thanks for your help today! New quest tomorrow. 🌙"
        }
        switch quest.kind {
        case .deliver:
            let resourceName: String = quest.resource?.title ?? "resources"
            return "Could you bring me \(quest.target) \(resourceName)? I need it for my house."
        case .harvest:
            return "Please harvest \(quest.target) resources today. The base is growing!"
        case .build:
            return "Build \(quest.target) new machines or robots. Bigger base, more neighbours!"
        case .refine:
            return "Refine \(quest.target) items in a Refinery for me."
        case .defeat:
            return "Those lair guards scare me. Defeat \(quest.target) of them?"
        case .clearLair:
            return "Clear one whole enemy lair and free the Rich Crystal Rock!"
        }
    }

    func questComplete(_ quest: VillagerQuest) -> Bool {
        return questProgress(quest) >= quest.target
    }

    func claimQuest(for villager: Villager) {
        guard var quest = villager.quest else { return }
        if quest.claimed { return }
        if !questComplete(quest) {
            showMessage("\(villager.name): \"Not finished yet — \(questProgress(quest))/\(quest.target).\"")
            return
        }
        if quest.kind == .deliver, let resource = quest.resource {
            inventory[resource] = amount(resource) - quest.target
        }
        quest.claimed = true
        villager.quest = quest
        _ = addResource(quest.rewardResource, quest.rewardAmount, ignoreCapacity: true)
        _ = addResource(.wood, 10, ignoreCapacity: true)
        showMessage("🎁 \(villager.name) thanks you! Reward: +\(quest.rewardAmount) \(quest.rewardResource.icon) +10 🪵", seconds: 5)
        saveGame()
    }
}
