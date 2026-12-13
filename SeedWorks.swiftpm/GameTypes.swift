import Foundation
import SceneKit
import UIKit

// MARK: - Small helpers

func clampFloat(_ value: Float, _ low: Float, _ high: Float) -> Float {
    if value < low { return low }
    if value > high { return high }
    return value
}

func distanceXZ(_ a: SCNVector3, _ b: SCNVector3) -> Float {
    let dx: Float = a.x - b.x
    let dz: Float = a.z - b.z
    return sqrtf(dx * dx + dz * dz)
}

extension UIColor {
    convenience init(rgb: Int) {
        let red: CGFloat = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let green: CGFloat = CGFloat((rgb >> 8) & 0xFF) / 255.0
        let blue: CGFloat = CGFloat(rgb & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: 1.0)
    }
}

// MARK: - Deterministic random numbers (world seeds)

struct SeedRNG {
    var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func nextUInt64() -> UInt64 {
        state = state &+ 0x9E3779B97F4A7C15
        var z: UInt64 = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextInt(_ upperBound: Int) -> Int {
        if upperBound <= 0 { return 0 }
        let value: UInt64 = nextUInt64() % UInt64(upperBound)
        return Int(value)
    }

    mutating func rangeInt(_ low: Int, _ high: Int) -> Int {
        if high <= low { return low }
        return low + nextInt(high - low + 1)
    }

    mutating func nextFloat() -> Float {
        let value: UInt64 = nextUInt64() >> 40
        return Float(value) / Float(1 << 24)
    }

    mutating func rangeFloat(_ low: Float, _ high: Float) -> Float {
        return low + nextFloat() * (high - low)
    }

    mutating func chance(_ probability: Float) -> Bool {
        return nextFloat() < probability
    }
}

func chunkSeed(worldSeed: Int, chunkX: Int, chunkZ: Int) -> UInt64 {
    var value: UInt64 = UInt64(bitPattern: Int64(worldSeed)) &* 0xD6E8FEB86659FD93
    value = value ^ (UInt64(bitPattern: Int64(chunkX)) &* 0xA0761D6478BD642F)
    value = value ^ (UInt64(bitPattern: Int64(chunkZ)) &* 0xE7037ED1A0B428DB)
    value = value ^ (value >> 32)
    return value
}

// MARK: - Resources

enum ResourceKind: String, CaseIterable, Codable {
    case wood
    case stone
    case ironOre
    case copperOre
    case crystal
    case ironPlate
    case copperWire

    var title: String {
        switch self {
        case .wood: return "Wood"
        case .stone: return "Stone"
        case .ironOre: return "Iron Ore"
        case .copperOre: return "Copper Ore"
        case .crystal: return "Crystal"
        case .ironPlate: return "Iron Plate"
        case .copperWire: return "Copper Wire"
        }
    }

    var shortTitle: String {
        switch self {
        case .wood: return "Wood"
        case .stone: return "Stone"
        case .ironOre: return "Iron"
        case .copperOre: return "Copper"
        case .crystal: return "Crystal"
        case .ironPlate: return "Plate"
        case .copperWire: return "Wire"
        }
    }

    var icon: String {
        switch self {
        case .wood: return "🪵"
        case .stone: return "🪨"
        case .ironOre: return "⛏️"
        case .copperOre: return "🟠"
        case .crystal: return "💎"
        case .ironPlate: return "⬜"
        case .copperWire: return "🧵"
        }
    }

    var color: UIColor {
        switch self {
        case .wood: return UIColor(rgb: 0x9A6735)
        case .stone: return UIColor(rgb: 0x8B9299)
        case .ironOre: return UIColor(rgb: 0xB0623A)
        case .copperOre: return UIColor(rgb: 0xD97B3F)
        case .crystal: return UIColor(rgb: 0xB07FE8)
        case .ironPlate: return UIColor(rgb: 0xC7CDD4)
        case .copperWire: return UIColor(rgb: 0xE09A52)
        }
    }
}

enum NodeKind: String, CaseIterable {
    case tree
    case stone
    case iron
    case copper
    case crystal
    case richCrystal

    var title: String {
        switch self {
        case .tree: return "Tree"
        case .stone: return "Stone"
        case .iron: return "Iron Deposit"
        case .copper: return "Copper Deposit"
        case .crystal: return "Crystal"
        case .richCrystal: return "Rich Crystal Rock"
        }
    }

    var resource: ResourceKind {
        switch self {
        case .tree: return .wood
        case .stone: return .stone
        case .iron: return .ironOre
        case .copper: return .copperOre
        case .crystal: return .crystal
        case .richCrystal: return .crystal
        }
    }

    var startingAmount: Int {
        switch self {
        case .tree: return 12
        case .stone: return 14
        case .iron: return 16
        case .copper: return 16
        case .crystal: return 8
        case .richCrystal: return 30
        }
    }

    var collisionRadius: Float {
        switch self {
        case .tree: return 0.75
        case .stone: return 1.05
        case .iron: return 1.1
        case .copper: return 1.1
        case .crystal: return 0.9
        case .richCrystal: return 1.35
        }
    }
}

// MARK: - Buildings

enum BuildingKind: String, CaseIterable, Codable {
    case lumberExtractor
    case stoneMiner
    case mineralDrill
    case refinery
    case storage
    case solarPanel
    case conveyor
    case robot
    case fighterRobot
    case craftingTable

    var title: String {
        switch self {
        case .lumberExtractor: return "Lumber Extractor"
        case .stoneMiner: return "Stone Miner"
        case .mineralDrill: return "Mineral Drill"
        case .refinery: return "Refinery"
        case .storage: return "Storage Silo"
        case .solarPanel: return "Solar Panel"
        case .conveyor: return "Conveyor"
        case .robot: return "Helper Robot"
        case .fighterRobot: return "Fighter Robot"
        case .craftingTable: return "Crafting Table"
        }
    }

    var icon: String {
        switch self {
        case .lumberExtractor: return "🪚"
        case .stoneMiner: return "⛏️"
        case .mineralDrill: return "🛠️"
        case .refinery: return "🏭"
        case .storage: return "🛢️"
        case .solarPanel: return "☀️"
        case .conveyor: return "➡️"
        case .robot: return "🤖"
        case .fighterRobot: return "🛡️"
        case .craftingTable: return "🔨"
        }
    }

    var detail: String {
        switch self {
        case .lumberExtractor: return "Near trees. Makes wood."
        case .stoneMiner: return "Near stone. Makes stone."
        case .mineralDrill: return "Near iron, copper or crystal."
        case .refinery: return "Ore → plates and wire."
        case .storage: return "+200 storage space."
        case .solarPanel: return "+25 power."
        case .conveyor: return "Nearby machines +50% speed."
        case .robot: return "Harvests and delivers for you."
        case .fighterRobot: return "Follows you and fights enemies."
        case .craftingTable: return "Craft machines, tools and upgrades here."
        }
    }

    var cost: [(ResourceKind, Int)] {
        switch self {
        case .lumberExtractor: return [(.wood, 10), (.stone, 5)]
        case .stoneMiner: return [(.wood, 15), (.stone, 5)]
        case .mineralDrill: return [(.wood, 20), (.stone, 15), (.ironOre, 5)]
        case .refinery: return [(.stone, 20), (.ironOre, 10), (.wood, 10)]
        case .storage: return [(.wood, 20), (.stone, 10)]
        case .solarPanel: return [(.stone, 10), (.copperOre, 5), (.wood, 10)]
        case .conveyor: return [(.wood, 6), (.stone, 4)]
        case .robot: return [(.wood, 20), (.stone, 10), (.ironOre, 5)]
        case .fighterRobot: return [(.wood, 10), (.stone, 15), (.ironOre, 10), (.copperOre, 5)]
        case .craftingTable: return [(.wood, 8)]
        }
    }

    var costText: String {
        var parts: [String] = []
        for item in cost {
            parts.append("\(item.0.icon) \(item.1)")
        }
        return parts.joined(separator: "  ")
    }

    var powerUse: Int {
        switch self {
        case .lumberExtractor: return 5
        case .stoneMiner: return 5
        case .mineralDrill: return 10
        case .refinery: return 10
        case .storage: return 0
        case .solarPanel: return 0
        case .conveyor: return 2
        case .robot: return 3
        case .fighterRobot: return 5
        case .craftingTable: return 0
        }
    }

    var powerGenerated: Int {
        if self == .solarPanel { return 25 }
        return 0
    }

    var requiredNodeKinds: [NodeKind] {
        switch self {
        case .lumberExtractor: return [.tree]
        case .stoneMiner: return [.stone]
        case .mineralDrill: return [.iron, .copper, .crystal, .richCrystal]
        case .refinery: return []
        case .storage: return []
        case .solarPanel: return []
        case .conveyor: return []
        case .robot: return []
        case .fighterRobot: return []
        case .craftingTable: return []
        }
    }
}

enum GamePhase {
    case menu
    case playing
    case paused
}

struct ChunkKey: Hashable {
    var x: Int
    var z: Int
}

// MARK: - Live world objects

final class ResourceNode {
    let id: String
    let kind: NodeKind
    var amount: Int
    let position: SCNVector3
    let node: SCNNode
    let chunk: ChunkKey
    let baseScale: Float

    init(id: String, kind: NodeKind, amount: Int, position: SCNVector3, node: SCNNode, chunk: ChunkKey, baseScale: Float) {
        self.id = id
        self.kind = kind
        self.amount = amount
        self.position = position
        self.node = node
        self.chunk = chunk
        self.baseScale = baseScale
    }
}

final class Building {
    let id: UUID
    let kind: BuildingKind
    var position: SCNVector3
    var rotation: Float
    var timer: Float = 0
    var outputKind: ResourceKind?
    let node: SCNNode

    init(id: UUID, kind: BuildingKind, position: SCNVector3, rotation: Float, outputKind: ResourceKind?, node: SCNNode) {
        self.id = id
        self.kind = kind
        self.position = position
        self.rotation = rotation
        self.outputKind = outputKind
        self.node = node
    }
}

enum RobotKind: String, Codable {
    case helper
    case fighter
}

enum RobotState {
    case seek
    case harvest
    case returnHome
}

final class Robot {
    let id: UUID
    let kind: RobotKind
    var health: Float
    var maxHealth: Float
    var attackTimer: Float = 0
    var position: SCNVector3
    var heading: Float = 0
    var state: RobotState = .seek
    var targetID: String?
    var carryKind: ResourceKind?
    var carryAmount: Int = 0
    var harvestTimer: Float = 0
    var bobPhase: Float = 0
    let node: SCNNode
    let carryNode: SCNNode

    init(id: UUID, kind: RobotKind, position: SCNVector3, node: SCNNode, carryNode: SCNNode) {
        self.id = id
        self.kind = kind
        self.maxHealth = kind == .fighter ? 150 : 80
        self.health = kind == .fighter ? 150 : 80
        self.position = position
        self.node = node
        self.carryNode = carryNode
    }
}

final class Enemy {
    let id: String
    let lairID: String
    var position: SCNVector3
    let home: SCNVector3
    var heading: Float = 0
    var health: Float
    let maxHealth: Float
    var attackTimer: Float = 0
    var patrolPhase: Float = 0
    var aggro: Bool = false
    let node: SCNNode
    let healthBar: SCNNode

    init(id: String, lairID: String, position: SCNVector3, home: SCNVector3, health: Float, node: SCNNode, healthBar: SCNNode) {
        self.id = id
        self.lairID = lairID
        self.position = position
        self.home = home
        self.health = health
        self.maxHealth = health
        self.node = node
        self.healthBar = healthBar
    }
}

final class Lair {
    let id: String
    let position: SCNVector3
    let chunk: ChunkKey
    var cleared: Bool
    let node: SCNNode

    init(id: String, position: SCNVector3, chunk: ChunkKey, cleared: Bool, node: SCNNode) {
        self.id = id
        self.position = position
        self.chunk = chunk
        self.cleared = cleared
        self.node = node
    }
}

final class BeltItem {
    let kind: ResourceKind
    let node: SCNNode
    var waypoints: [SCNVector3]
    var waypointIndex: Int = 0
    var waitTimer: Float = 0

    init(kind: ResourceKind, node: SCNNode, waypoints: [SCNVector3]) {
        self.kind = kind
        self.node = node
        self.waypoints = waypoints
    }
}

enum QuestKind: String, Codable {
    case deliver
    case harvest
    case build
    case refine
    case defeat
    case clearLair
}

struct VillagerQuest: Codable {
    var day: Int
    var kind: QuestKind
    var resource: ResourceKind?
    var target: Int
    var baseline: Int
    var claimed: Bool
    var rewardResource: ResourceKind
    var rewardAmount: Int
}

final class Villager {
    let index: Int
    let name: String
    var position: SCNVector3
    var targetPosition: SCNVector3
    var heading: Float = 0
    var waitTimer: Float = 0
    var walkPhase: Float = 0
    var quest: VillagerQuest?
    let node: SCNNode

    init(index: Int, name: String, position: SCNVector3, node: SCNNode) {
        self.index = index
        self.name = name
        self.position = position
        self.targetPosition = position
        self.node = node
    }
}

enum RecipeCategory: String, CaseIterable {
    case machines = "Machines"
    case tools = "Tools"
    case upgrades = "Upgrades"
}

struct Recipe {
    let id: String
    let title: String
    let icon: String
    let detail: String
    let category: RecipeCategory
    let cost: [(ResourceKind, Int)]
    let buildingKind: BuildingKind?
    let needsTable: Bool

    var costText: String {
        var parts: [String] = []
        for item in cost {
            parts.append("\(item.0.icon) \(item.1)")
        }
        return parts.joined(separator: "  ")
    }
}

// MARK: - Save data

struct SavedBuilding: Codable {
    var id: UUID
    var kind: BuildingKind
    var x: Float
    var z: Float
    var rotation: Float
    var outputKind: ResourceKind?
}

struct SavedRobot: Codable {
    var id: UUID
    var x: Float
    var z: Float
    var kind: RobotKind?
    var health: Float?
}

struct SavedGame: Codable {
    var seed: Int
    var inventory: [String: Int]
    var buildings: [SavedBuilding]
    var robots: [SavedRobot]
    var playerX: Float
    var playerZ: Float
    var objectiveIndex: Int
    var remainingResources: [String: Int]
    var totalHarvested: Int
    var totalRefined: Int
    var totalCrystal: Int
    var totalBuilt: Int
    var clearedLairs: [String]?
    var lairEnemyCounts: [String: Int]?
    var playerHealth: Float?
    var enemiesDefeated: Int?
    var axeLevel: Int?
    var pickLevel: Int?
    var swordLevel: Int?
    var hasArmor: Bool?
    var hasBoots: Bool?
    var hasBackpack: Bool?
    var villagerQuests: [String: VillagerQuest]?
    var helperGuardMode: Bool?
    var fighterGuardMode: Bool?
}
