import Foundation
import SceneKit
import UIKit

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
        case .conveyor: return "Carries machine output to the Core or a Silo. Chain belts together!"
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
        return formatCostText(for: cost)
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
