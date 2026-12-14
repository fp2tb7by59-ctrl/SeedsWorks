import Foundation
import SceneKit
import UIKit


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
    // Cached animation nodes, looked up once instead of every tick.
    var movingNode: SCNNode?
    var stripeNodes: [SCNNode] = []
    var animationNodesCached: Bool = false
    var refineryFlip: Bool = false
    // Output waiting for a belt or for the player to collect by hand.
    // It only counts as harvested once delivered to a chest/Core.
    var buffer: Int = 0
    var bufferKind: ResourceKind?
    var bufferNode: SCNNode?
    var health: Float = 100
    var level: Int = 1
    var fuel: Int = 0
    var inputIron: Int = 0
    var inputCopper: Int = 0
    var inputCoal: Int = 0
    var inputWood: Int = 0
    var inputStone: Int = 0
    var inputGold: Int = 0
    var filterKind: ResourceKind?
    var powered: Bool = false
    var charge: Float = 0 // Battery only, 0...1000
    var poweredByBattery: Bool = false
    var batteryCharging: Bool = false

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
    var battery: Float = 100
    var charging: Bool = false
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
    var destinationID: UUID?
    var destinationIsCore: Bool = false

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
    case building = "Building"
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
        return formatCostText(for: cost)
    }
}

final class PlantedTree {
    let id: UUID
    var position: SCNVector3
    var growth: Float
    let node: SCNNode
    init(id: UUID, position: SCNVector3, growth: Float, node: SCNNode) {
        self.id = id
        self.position = position
        self.growth = growth
        self.node = node
    }
}
