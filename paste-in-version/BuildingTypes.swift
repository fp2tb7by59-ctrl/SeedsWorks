import Foundation
import SceneKit
import UIKit

// MARK: - Buildings

enum BuildingKind: String, CaseIterable, Codable {
    case lumberExtractor
    case stoneMiner
    case mineralDrill
    case coalExtractor
    case refinery
    case storage
    case solarPanel
    case conveyor
    case robot
    case fighterRobot
    case craftingTable
    case floor
    case wall
    case windowWall
    case door
    case roof
    case fence
    case generator
    case chargingStation
    case repeater
    case bed
    case lampPost
    case stairs
    case stoneWall
    case stoneFloor
    case campfire
    case stove
    case sawmill
    case crusher
    case sprinkler
    case beehive
    case researchTable
    case cavePortal
    case rail
    case trainStation
    case trainCart
    case gearCrafter
    case battery

    var title: String {
        switch self {
        case .lumberExtractor: return "Lumber Extractor"
        case .stoneMiner: return "Stone Miner"
        case .mineralDrill: return "Mineral Drill"
        case .coalExtractor: return "Coal Extractor"
        case .refinery: return "Refinery"
        case .storage: return "Big Chest"
        case .solarPanel: return "Solar Panel"
        case .conveyor: return "Conveyor"
        case .robot: return "Helper Robot"
        case .fighterRobot: return "Fighter Robot"
        case .craftingTable: return "Crafting Table"
        case .floor: return "Wooden Floor"
        case .wall: return "Wooden Wall"
        case .windowWall: return "Window Wall"
        case .door: return "Door"
        case .roof: return "Roof"
        case .fence: return "Fence"
        case .generator: return "Coal Generator"
        case .chargingStation: return "Charging Station"
        case .repeater: return "Power Repeater"
        case .bed: return "Bed"
        case .lampPost: return "Lamp Post"
        case .stairs: return "Stairs"
        case .stoneWall: return "Stone Wall"
        case .stoneFloor: return "Stone Floor"
        case .campfire: return "Campfire"
        case .stove: return "Kitchen Stove"
        case .sawmill: return "Sawmill"
        case .crusher: return "Stone Crusher"
        case .sprinkler: return "Sprinkler"
        case .beehive: return "Beehive"
        case .researchTable: return "Research Table"
        case .cavePortal: return "Cave Portal"
        case .rail: return "Rail"
        case .trainStation: return "Train Station"
        case .trainCart: return "Train Cart"
        case .gearCrafter: return "Gear Crafter"
        case .battery: return "Battery"
        }
    }

    var icon: String {
        switch self {
        case .lumberExtractor: return "🪚"
        case .stoneMiner: return "⛏️"
        case .mineralDrill: return "🛠️"
        case .coalExtractor: return "⬛"
        case .refinery: return "🏭"
        case .storage: return "📦"
        case .solarPanel: return "☀️"
        case .conveyor: return "➡️"
        case .robot: return "🤖"
        case .fighterRobot: return "🛡️"
        case .craftingTable: return "🔨"
        case .floor: return "🟫"
        case .wall: return "🧱"
        case .windowWall: return "🪟"
        case .door: return "🚪"
        case .roof: return "🏠"
        case .fence: return "🪵"
        case .generator: return "⚡"
        case .chargingStation: return "🔋"
        case .repeater: return "📡"
        case .bed: return "🛏️"
        case .lampPost: return "💡"
        case .stairs: return "🪜"
        case .stoneWall: return "🏰"
        case .stoneFloor: return "⬜"
        case .campfire: return "🔥"
        case .stove: return "🍳"
        case .sawmill: return "🪚"
        case .crusher: return "🗜️"
        case .sprinkler: return "💦"
        case .beehive: return "🐝"
        case .researchTable: return "🔬"
        case .cavePortal: return "🕳️"
        case .rail: return "🛤️"
        case .trainStation: return "🚉"
        case .trainCart: return "🚃"
        case .gearCrafter: return "⚙️"
        case .battery: return "🔋"
        }
    }

    var detail: String {
        switch self {
        case .lumberExtractor: return "Must FACE a tree. Makes wood."
        case .stoneMiner: return "Must FACE stone. Makes stone."
        case .mineralDrill: return "Must FACE iron, copper or crystal."
        case .coalExtractor: return "Must FACE a coal seam. Feeds your generators."
        case .refinery: return "Ore → plates and wire."
        case .storage: return "+300 storage. Belts and robots drop off here; a belt pointing away takes items out."
        case .solarPanel: return "+1 power at noon. Really weak — hundreds needed. Coal is main power."
        case .conveyor: return "Carries items to the Core or a Big Chest. Chain belts together!"
        case .robot: return "Harvests and delivers for you."
        case .fighterRobot: return "Follows you and fights enemies."
        case .craftingTable: return "Craft machines, tools and upgrades here."
        case .floor: return "House floor tile. Walk on it."
        case .wall: return "House wall. Blocks movement."
        case .windowWall: return "Wall with a window. Blocks movement."
        case .door: return "Doorway you can walk through."
        case .roof: return "Roof tile. Place over walls."
        case .fence: return "Fence piece for yards and pens."
        case .generator: return "MAIN POWER: burns coal for +800 power. Feed coal by belt into its green input, or by hand."
        case .chargingStation: return "Robots charge here. Build this BEFORE any robot!"
        case .repeater: return "Extends wires: carries power 14m further."
        case .bed: return "A villager needs a bed in a walled room to move in."
        case .lampPost: return "Lights up your base at night. Uses 10 power; a Battery can power far lamps with no wire."
        case .stairs: return "Stairs for building up to roofs."
        case .stoneWall: return "Strong stone wall."
        case .stoneFloor: return "Stone floor tile."
        case .campfire: return "Cook apples into meals. Cozy light at night."
        case .stove: return "Cook 2 meals at once with coal. Needs wire power."
        case .sawmill: return "2 Wood in, 3 Planks out. Green input, orange output."
        case .crusher: return "Crush stone, sometimes find iron/copper inside!"
        case .sprinkler: return "Planted trees near it grow 3x faster."
        case .beehive: return "Bees make honey. Faster near trees. Do not rush them!"
        case .researchTable: return "Research tech upgrades here (Guide tab)."
        case .cavePortal: return "Enter deep caves full of rare ores. Dangerous!"
        case .rail: return "Lay rails between two Train Stations."
        case .trainStation: return "Belt items into its buffer, train hauls them."
        case .trainCart: return "Hauls cargo between stations."
        case .gearCrafter: return "Iron Plate + Copper Wire in, Gears out. Robots need gears!"
        case .battery: return "Stores charge. Wire it to Core/Generator to charge, then it powers lamps/machines within 12m with NO wires."
        }
    }

    var cost: [(ResourceKind, Int)] {
        switch self {
        case .lumberExtractor: return [(.wood, 10), (.stone, 5)]
        case .stoneMiner: return [(.wood, 15), (.stone, 5)]
        case .mineralDrill: return [(.wood, 20), (.stone, 15), (.ironOre, 5)]
        case .coalExtractor: return [(.wood, 15), (.stone, 20)]
        case .refinery: return [(.stone, 20), (.ironOre, 10), (.wood, 10)]
        case .storage: return [(.wood, 25), (.stone, 10)]
        case .solarPanel: return [(.wood, 4), (.stone, 2), (.copperOre, 1)]
        case .conveyor: return [(.wood, 6), (.stone, 4)]
        case .robot: return [(.wood, 30), (.stone, 20), (.gear, 4), (.copperWire, 10), (.crystal, 1)]
        case .fighterRobot: return [(.wood, 20), (.stone, 25), (.gear, 6), (.ironPlate, 6), (.crystal, 2)]
        case .craftingTable: return [(.wood, 8)]
        case .floor: return [(.wood, 4)]
        case .wall: return [(.wood, 6)]
        case .windowWall: return [(.wood, 6), (.stone, 2)]
        case .door: return [(.wood, 8)]
        case .roof: return [(.wood, 6), (.stone, 2)]
        case .fence: return [(.wood, 3)]
        case .generator: return [(.stone, 18), (.ironOre, 8), (.copperOre, 4)]
        case .chargingStation: return [(.stone, 15), (.gear, 2), (.copperWire, 8)]
        case .repeater: return [(.wood, 8), (.copperWire, 4), (.stone, 5)]
        case .bed: return [(.plank, 6), (.wool, 4)]
        case .lampPost: return [(.wood, 4), (.stone, 4), (.copperWire, 2)]
        case .stairs: return [(.plank, 4), (.stone, 2)]
        case .stoneWall: return [(.stone, 8)]
        case .stoneFloor: return [(.stone, 5)]
        case .campfire: return [(.wood, 8), (.stone, 6)]
        case .stove: return [(.stone, 15), (.ironPlate, 3), (.wood, 6)]
        case .sawmill: return [(.wood, 20), (.stone, 10), (.ironOre, 6)]
        case .crusher: return [(.stone, 20), (.ironOre, 10), (.copperOre, 5)]
        case .sprinkler: return [(.wood, 8), (.copperWire, 6), (.stone, 5)]
        case .beehive: return [(.plank, 6), (.wood, 8)]
        case .researchTable: return [(.plank, 8), (.ironPlate, 2), (.crystal, 1)]
        case .cavePortal: return [(.stone, 30), (.crystal, 3), (.ironPlate, 4)]
        case .rail: return [(.ironOre, 2), (.wood, 2)]
        case .trainStation: return [(.wood, 25), (.stone, 15), (.ironPlate, 6)]
        case .trainCart: return [(.wood, 1)]
        case .gearCrafter: return [(.stone, 12), (.ironPlate, 3), (.copperWire, 6)]
        case .battery: return [(.ironPlate, 4), (.copperWire, 8), (.gear, 1)]
        }
    }

    var costText: String {
        return formatCostText(for: cost)
    }

    var powerUse: Int {
        switch self {
        case .lumberExtractor: return 50
        case .stoneMiner: return 50
        case .mineralDrill: return 100
        case .coalExtractor: return 60
        case .refinery: return 100
        case .storage: return 0
        case .solarPanel: return 0
        case .conveyor: return 5
        case .robot: return 30
        case .fighterRobot: return 50
        case .craftingTable: return 0
        case .generator: return 0
        case .chargingStation: return 50
        case .repeater: return 10
        case .lampPost: return 10
        case .stove: return 40
        case .sawmill: return 60
        case .crusher: return 80
        case .sprinkler: return 30
        case .campfire: return 0
        case .beehive: return 0
        case .researchTable: return 30
        case .cavePortal: return 50
        case .rail: return 0
        case .trainStation: return 40
        case .trainCart: return 0
        case .gearCrafter: return 70
        case .battery: return 0
        case .floor, .wall, .windowWall, .door, .roof, .fence, .bed, .stairs, .stoneWall, .stoneFloor: return 0
        }
    }

    var powerGenerated: Int {
        if self == .solarPanel { return 1 }
        if self == .generator { return 800 }
        return 0
    }

    var requiredNodeKinds: [NodeKind] {
        switch self {
        case .lumberExtractor: return [.tree]
        case .stoneMiner: return [.stone]
        case .mineralDrill: return [.iron, .copper, .crystal, .richCrystal, .coal, .gold]
        case .coalExtractor: return [.coal]
        case .refinery: return []
        case .storage: return []
        case .solarPanel: return []
        case .conveyor: return []
        case .robot: return []
        case .fighterRobot: return []
        case .craftingTable: return []
        case .floor, .wall, .windowWall, .door, .roof, .fence: return []
        case .generator, .chargingStation, .repeater, .bed, .lampPost, .stairs, .stoneWall, .stoneFloor: return []
        case .campfire, .stove, .sawmill, .crusher, .sprinkler, .beehive: return []
        case .researchTable, .cavePortal, .rail, .trainStation, .trainCart, .gearCrafter, .battery: return []
        }
    }

    /// Basic blueprint shown in the Inventory guide: what goes in,
    /// what the machine does, and how the output gets to storage.
    var blueprint: String {
        switch self {
        case .lumberExtractor: return "🌳 Tree in front → 🪚 cuts → 🪵 Wood waits in its crate. Belt to a 📦 Big Chest, or collect by hand (Harvest)."
        case .stoneMiner: return "🪨 Stone in front → ⛏️ mines → 🪨 Stone in its crate. Belt to a chest, or collect by hand."
        case .mineralDrill: return "⛏️ Ore in front → 🛠️ drills → ore in its crate. Belt to a chest, or collect by hand."
        case .coalExtractor: return "⬛ Coal seam in front → extractor → coal crate. Belt it straight into a Coal Generator!"
        case .refinery: return "2 Iron Ore → 1 Iron Plate, 1 Copper Ore → 2 Copper Wire. Output waits in its crate for a belt or your hands."
        case .storage: return "📦 Belts and robots drop items IN. A belt pointing away takes items OUT. +300 storage."
        case .solarPanel: return "☀️ +1 power at noon, 0 at night. REALLY weak: a normal base needs hundreds. Build Coal Generators for real power; solar only trickles into Batteries."
        case .conveyor: return "➡️ Place next to a machine/chest and it snaps to connect. Items ride belt to belt into a chest or the Core."
        case .robot: return "🤖 Harvests trees/rocks and delivers to the nearest Big Chest or Core."
        case .fighterRobot: return "🛡️ Follows you and fights lair guards. Set to guard the base in Inventory."
        case .craftingTable: return "🔨 Stand near it and open 📦 Inventory to build machines, tools and house pieces."
        case .floor: return "🟫 House floor. Pieces snap together; use the micro-adjust arrows to nudge."
        case .wall: return "🧱 House wall. Snaps to floors and other walls."
        case .windowWall: return "🪟 Wall with a window. Snaps like a wall."
        case .door: return "🚪 Walk-through doorway. Snaps between walls."
        case .roof: return "🏠 Roof tile over walls. Snaps to the house grid."
        case .fence: return "🪵 Fence for tree farms and yards. Snaps in a line."
        case .generator: return "⬛ Coal belt → 🟢 INPUT → ⚡ +800 power → wires to machines within 14m. This is your MAIN power. No coal = no power!"
        case .chargingStation: return "🔋 Build BEFORE robots. Low-battery robots drive here and charge. Needs wire power."
        case .repeater: return "📡 Put between a Coal Generator and far machines: wire range +14m each hop. Or use a Battery for far lamps."
        case .bed: return "🛏️ Villager home: bed + walled room (4+ walls near the bed). Each villager has extra wishes - see Guide list."
        case .lampPost: return "💡 Night light. Uses 10 power by wire, or place a charged Battery within 12m — no long wire needed!"
        case .stairs: return "🪜 Snaps to walls/floors to reach roofs."
        case .stoneWall: return "🏰 Stronger house wall, snaps like wood."
        case .stoneFloor: return "⬜ Stone floor, snaps like wood."
        case .campfire: return "🔥 2 🍎 + 1 🪵 → 1 🍲 meal. Stand near it, tap Cook. Eat meals to heal + fill hunger."
        case .stove: return "🍳 2 🍎 + 1 ⬛ coal → 2 🍲 meals. Faster, needs wire power."
        case .sawmill: return "🪵 Belt/hand wood into 🟢 INPUT → 🪵 planks out 🟠 OUTPUT. Beds need planks!"
        case .crusher: return "🪨 Stone into 🟢 INPUT → crushed: often ⛏️ iron or 🟠 copper out 🟠 OUTPUT."
        case .sprinkler: return "💦 Planted trees within 12m grow 3x faster. Needs wire power."
        case .beehive: return "🐝 Honey builds up over time, faster near trees. Collect by hand, sell to villagers. Rushing bees = stings!"
        case .researchTable: return "🔬 Stand near it, open Guide, research Fast Belts / Mk2 machines / Deep Drill."
        case .cavePortal: return "🕳️ Step in for rich crystal/iron/copper/coal caves with guardians. Same portal exits."
        case .rail: return "🛤️ Lay a line of rails between 2 stations (about 1 rail per 5m)."
        case .trainStation: return "🚉 Belt items to the station, they wait in its buffer. Cart hauls up to 30 to the other station."
        case .trainCart: return "🚃 Automatic cargo cart."
        case .gearCrafter: return "⚙️ Two materials in green INPUT: 1 Iron Plate + 2 Copper Wire -> 1 Gear out orange OUTPUT."
        case .battery: return "🔋 Wire to Core/Coal Generator to charge fast (nearby solar trickles). Charged, it powers lamps + machines within 12m with NO wires, draining as it works. Perfect for far lights!"
        }
    }

    var isExtractor: Bool {
        return self == .lumberExtractor || self == .stoneMiner || self == .mineralDrill || self == .coalExtractor
    }

    var isBuildingPiece: Bool {
        switch self {
        case .floor, .wall, .windowWall, .door, .roof, .fence, .bed, .lampPost, .stairs, .stoneWall, .stoneFloor:
            return true
        default:
            return false
        }
    }

    /// Floors, doors and roofs never trap the player.
    var blocksMovement: Bool {
        switch self {
        case .floor, .door, .roof, .stairs, .stoneFloor:
            return false
        default:
            return true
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
