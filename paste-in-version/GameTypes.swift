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
    return sqrtf(distanceSquaredXZ(a, b))
}

func distanceSquaredXZ(_ a: SCNVector3, _ b: SCNVector3) -> Float {
    let dx: Float = a.x - b.x
    let dz: Float = a.z - b.z
    return dx * dx + dz * dz
}

extension UIColor {
    convenience init(rgb: Int) {
        let red: CGFloat = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let green: CGFloat = CGFloat((rgb >> 8) & 0xFF) / 255.0
        let blue: CGFloat = CGFloat(rgb & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, alpha: 1.0)
    }

    func offsetLightness(by amount: CGFloat) -> UIColor {
        var h: CGFloat = 0
        var sat: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        getHue(&h, saturation: &sat, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: sat,
                       brightness: min(1, max(0, b + amount)), alpha: a)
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


func formatCostText(for cost: [(ResourceKind, Int)]) -> String {
    var parts: [String] = []
    for item in cost {
        parts.append("\(item.0.icon) \(item.1)")
    }
    return parts.joined(separator: "  ")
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
    case treeSeed
    case coal
    case apple
    case meal
    case plank
    case fish
    case honey
    case gear
    case wool
    case goldOre
    case goldBar

    var title: String {
        switch self {
        case .wood: return "Wood"
        case .stone: return "Stone"
        case .ironOre: return "Iron Ore"
        case .copperOre: return "Copper Ore"
        case .crystal: return "Crystal"
        case .ironPlate: return "Iron Plate"
        case .copperWire: return "Copper Wire"
        case .treeSeed: return "Tree Seed"
        case .coal: return "Coal"
        case .apple: return "Apple"
        case .meal: return "Cooked Meal"
        case .plank: return "Plank"
        case .fish: return "Fish"
        case .honey: return "Honey"
        case .gear: return "Gear"
        case .wool: return "Wool"
        case .goldOre: return "Gold Ore"
        case .goldBar: return "Gold Bar"
        }
    }

    /// Custom-drawn look via SF Symbols (no emoji in UI, v19).
    var symbolName: String {
        switch self {
        case .wood: return "tree.fill"
        case .stone: return "hexagon.fill"
        case .ironOre: return "mountain.2.fill"
        case .copperOre: return "circle.fill"
        case .crystal: return "diamond.fill"
        case .ironPlate: return "rectangle.fill"
        case .copperWire: return "cable.connector"
        case .treeSeed: return "leaf.fill"
        case .coal: return "flame.fill"
        case .apple: return "apple.logo"
        case .meal: return "fork.knife"
        case .plank: return "rectangle.split.3x1.fill"
        case .fish: return "fish.fill"
        case .honey: return "drop.fill"
        case .gear: return "gearshape.fill"
        case .wool: return "cloud.fill"
        case .goldOre: return "sparkles"
        case .goldBar: return "crown.fill"
        }
    }

    var symbolColor: UIColor {
        switch self {
        case .wood: return UIColor(rgb: 0x8A5A33)
        case .stone: return UIColor(rgb: 0x9AA3AD)
        case .ironOre: return UIColor(rgb: 0xC8CDD4)
        case .copperOre: return UIColor(rgb: 0xE07B39)
        case .crystal: return UIColor(rgb: 0x5FD4F0)
        case .ironPlate: return UIColor(rgb: 0xB9C2CC)
        case .copperWire: return UIColor(rgb: 0xE8934A)
        case .treeSeed: return UIColor(rgb: 0x4CC96F)
        case .coal: return UIColor(rgb: 0x3A3A40)
        case .apple: return UIColor(rgb: 0xE84A4A)
        case .meal: return UIColor(rgb: 0xF0C060)
        case .plank: return UIColor(rgb: 0xC89A5E)
        case .fish: return UIColor(rgb: 0x5FA8D8)
        case .honey: return UIColor(rgb: 0xF2B705)
        case .gear: return UIColor(rgb: 0xAEB8C2)
        case .wool: return UIColor(rgb: 0xF5F2EA)
        case .goldOre: return UIColor(rgb: 0xFFD166)
        case .goldBar: return UIColor(rgb: 0xFFC93C)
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
        case .treeSeed: return "🌱"
        case .coal: return "⬛"
        case .apple: return "🍎"
        case .meal: return "🍲"
        case .plank: return "🪵"
        case .fish: return "🐟"
        case .honey: return "🍯"
        case .gear: return "⚙️"
        case .wool: return "🧶"
        case .goldOre: return "🟡"
        case .goldBar: return "🏆"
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
        case .treeSeed: return UIColor(rgb: 0x5FAE4E)
        case .coal: return UIColor(rgb: 0x2B2B30)
        case .apple: return UIColor(rgb: 0xE23B3B)
        case .meal: return UIColor(rgb: 0xE07B39)
        case .plank: return UIColor(rgb: 0xC9A06B)
        case .fish: return UIColor(rgb: 0x7FB6D9)
        case .honey: return UIColor(rgb: 0xF2B134)
        case .gear: return UIColor(rgb: 0x9AA7B4)
        case .wool: return UIColor(rgb: 0xF5F2EA)
        case .goldOre: return UIColor(rgb: 0xE8C547)
        case .goldBar: return UIColor(rgb: 0xFFD700)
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
    case coal
    case gold

    var title: String {
        switch self {
        case .tree: return "Tree"
        case .stone: return "Stone"
        case .iron: return "Iron Deposit"
        case .copper: return "Copper Deposit"
        case .crystal: return "Crystal"
        case .richCrystal: return "Rich Crystal Rock"
        case .coal: return "Coal Ore"
        case .gold: return "Gold Deposit"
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
        case .coal: return .coal
        case .gold: return .goldOre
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
        case .coal: return 16
        case .gold: return 12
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
        case .coal: return 1.1
        case .gold: return 1.1
        }
    }
}

