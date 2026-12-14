import Foundation

// Save-data structs, split from GameTypes.swift for build speed.

// MARK: - Save data

struct SavedBuilding: Codable {
    var id: UUID
    var kind: BuildingKind
    var x: Float
    var z: Float
    var rotation: Float
    var outputKind: ResourceKind?
    var buffer: Int?
    var bufferKind: ResourceKind?
    var health: Float?
    var level: Int?
    var fuel: Int?
    var inputIron: Int?
    var inputCopper: Int?
    var inputCoal: Int?
    var filterKind: ResourceKind?
    var inputWood: Int?
    var inputStone: Int?
    var charge: Float?
    var inputGold: Int?
}

struct SavedRobot: Codable {
    var id: UUID
    var x: Float
    var z: Float
    var kind: RobotKind?
    var health: Float?
    var carryKind: ResourceKind?
    var carryAmount: Int?
    var battery: Float?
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
    // Resources riding conveyor belts when the game was saved;
    // credited back to inventory on load so nothing is lost.
    var beltCargo: [String]?
    var plantedTrees: [SavedTree]?
    var totalCooked: Int?
    var totalPlanted: Int?
    var hunger: Float?
    var achievements: [String]?
    var dayTime: Float?
    var dayCount: Int?
    var coins: Int?
    var weather: String?
    var tech: [String]?
    var armorLevel: Int?
    var coreLevel: Int?
    var contracts: [Contract]?
    var contractsCompleted: Int?
    var villagerJobs: [String: String]?
    var discoveredLandmarks: [String]?
    var inCave: Bool?
    var caveReturnX: Float?
    var caveReturnZ: Float?
}

struct SavedTree: Codable {
    var id: UUID
    var x: Float
    var z: Float
    var growth: Float
}
