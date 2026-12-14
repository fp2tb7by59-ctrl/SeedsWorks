import Foundation
import SceneKit
import UIKit

// v16 contracts + villager jobs. Contracts give finished goods
// (gears, planks, honey, meals, wool, gold bars, wire, fish) a
// purpose; jobs make villagers part of the factory, not decoration.

struct Contract: Codable {
    var id: Int
    var kind: ResourceKind
    var target: Int
    var rewardCoins: Int
    var rewardCrystal: Int
    var tier: Int
}

enum VillagerJob: String, CaseIterable, Codable {
    case none
    case farmer
    case cook
    case miner
    case trader

    var title: String {
        switch self {
        case .none: return "No job"
        case .farmer: return "Farmer"
        case .cook: return "Cook"
        case .miner: return "Miner"
        case .trader: return "Trader"
        }
    }

    var detail: String {
        switch self {
        case .none: return "Wanders and gives daily quests."
        case .farmer: return "Planted trees grow 50% faster; finds apples/seeds."
        case .cook: return "Cooks a meal from apples+wood, else eases hunger."
        case .miner: return "Brings stone/ore/coal/gold regularly."
        case .trader: return "Market sells +25%, buys -15%."
        }
    }
}

extension GameModel {

    // MARK: Contracts

    func contractKindPool() -> [ResourceKind] {
        var pool: [ResourceKind] = [.wood, .stone, .meal, .fish, .coal]
        if currentEra >= 2 {
            pool.append(contentsOf: [.plank, .ironPlate, .copperWire, .wool])
        }
        if currentEra >= 3 {
            pool.append(contentsOf: [.gear, .copperWire, .plank])
        }
        if currentEra >= 4 {
            pool.append(contentsOf: [.honey, .goldBar, .gear, .meal])
        }
        if currentEra >= 5 {
            pool.append(contentsOf: [.goldBar, .honey, .gear])
        }
        return pool
    }

    func makeContract(slot: Int) -> Contract {
        let tier: Int = 1 + contractsCompleted / 3
        var rng: SeedRNG = SeedRNG(seed: chunkSeed(worldSeed: seed &+ contractsCompleted &* 977 &+ slot &* 131,
                                                   chunkX: contractsCompleted + slot * 7,
                                                   chunkZ: tier * 13))
        let pool: [ResourceKind] = contractKindPool()
        let kind: ResourceKind = pool[rng.nextInt(pool.count)]
        let baseTarget: Int
        let unitValue: Int
        switch kind {
        case .gear: baseTarget = 4; unitValue = 22
        case .goldBar: baseTarget = 3; unitValue = 34
        case .honey: baseTarget = 4; unitValue = 16
        case .meal: baseTarget = 5; unitValue = 14
        case .ironPlate: baseTarget = 8; unitValue = 18
        case .copperWire: baseTarget = 12; unitValue = 8
        case .plank: baseTarget = 12; unitValue = 5
        case .wool: baseTarget = 8; unitValue = 7
        case .fish: baseTarget = 6; unitValue = 9
        case .coal: baseTarget = 15; unitValue = 4
        default: baseTarget = 20; unitValue = 2
        }
        let scale: Float = 1 + Float(tier - 1) * 0.35
        let target: Int = max(1, Int(Float(baseTarget) * scale) + rng.rangeInt(0, 3))
        let reward: Int = Int(Float(target * unitValue) * 1.6)
        let crystal: Int = (tier >= 3 && (contractsCompleted + slot) % 3 == 0) ? 1 : 0
        return Contract(id: contractsCompleted * 10 + slot, kind: kind,
                        target: target, rewardCoins: reward,
                        rewardCrystal: crystal, tier: tier)
    }

    func ensureContracts() {
        while contracts.count < 3 {
            contracts.append(makeContract(slot: contracts.count))
        }
        if contracts.count > 3 {
            contracts = Array(contracts.prefix(3))
        }
    }

    func contractText(_ contract: Contract) -> String {
        var text: String = "Deliver \(contract.target) \(contract.kind.icon) \(contract.kind.title) (\(min(amount(contract.kind), contract.target))/\(contract.target)) → \(contract.rewardCoins) coins"
        if contract.rewardCrystal > 0 {
            text += " + \(contract.rewardCrystal) 💎"
        }
        return text
    }

    func deliverContract(index: Int) {
        ensureContracts()
        guard index >= 0 && index < contracts.count else { return }
        let contract: Contract = contracts[index]
        if amount(contract.kind) < contract.target {
            showMessage("Contract needs \(contract.target) \(contract.kind.title). You have \(amount(contract.kind)).", seconds: 4)
            return
        }
        inventory[contract.kind] = amount(contract.kind) - contract.target
        coins += contract.rewardCoins
        if contract.rewardCrystal > 0 {
            _ = addResource(.crystal, contract.rewardCrystal, ignoreCapacity: true)
        }
        contractsCompleted += 1
        contracts[index] = makeContract(slot: index)
        showMessage("📜 Contract done! +\(contract.rewardCoins) coins\(contract.rewardCrystal > 0 ? " +\(contract.rewardCrystal) 💎" : ""). New contract posted.", seconds: 5)
        checkAchievements()
        checkObjectives()
        saveGame()
    }

    // MARK: Villager jobs

    func job(for villager: Villager) -> VillagerJob {
        let raw: String = villagerJobs[String(villager.index)] ?? "none"
        return VillagerJob(rawValue: raw) ?? .none
    }

    func setJob(_ job: VillagerJob, for villager: Villager) {
        villagerJobs[String(villager.index)] = job.rawValue
        showMessage("🏡 \(villager.name) is now: \(job.title). \(job.detail)", seconds: 4)
        saveGame()
    }

    func hasVillagerJob(_ job: VillagerJob) -> Bool {
        for villager in villagers {
            if self.job(for: villager) == job { return true }
        }
        return false
    }

    /// Passive job effects on a slow timer (called from update).
    func updateVillagerJobs(dt: Float) {
        if villagers.isEmpty { return }
        jobTimer += dt
        if jobTimer < 45 { return }
        jobTimer = 0
        for villager in villagers {
            switch job(for: villager) {
            case .farmer:
                for tree in plantedTrees {
                    tree.growth = min(1, tree.growth + 0.03)
                }
                if Float.random(in: 0..<1) < 0.6 {
                    _ = addResource(.apple, 1, ignoreCapacity: true)
                } else {
                    _ = addResource(.treeSeed, 1, ignoreCapacity: true)
                }
            case .cook:
                if amount(.apple) >= 2 && amount(.wood) >= 1 {
                    inventory[.apple] = amount(.apple) - 2
                    inventory[.wood] = amount(.wood) - 1
                    _ = addResource(.meal, 1, ignoreCapacity: true)
                    totalCooked += 1
                    showMessage("🍳 \(villager.name) the Cook made a meal for the village.")
                } else {
                    hunger = min(100, hunger + 3)
                }
            case .miner:
                let kinds: [ResourceKind] = [.stone, .ironOre, .copperOre, .coal, .coal, .goldOre]
                let kind: ResourceKind = kinds[Int.random(in: 0..<kinds.count)]
                let got: Int = Int.random(in: 3...5)
                _ = addResource(kind, got, ignoreCapacity: true)
                showMessage("⛏️ \(villager.name) the Miner brought \(got) \(kind.title).")
            case .trader, .none:
                break
            }
        }
    }
}
