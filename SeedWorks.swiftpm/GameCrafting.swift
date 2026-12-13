import Foundation
import SceneKit
import UIKit

extension GameModel {

    var nearCraftingTable: Bool {
        for building in buildings {
            if building.kind == .craftingTable && distanceXZ(playerPosition, building.position) < 7 {
                return true
            }
        }
        return false
    }

    var hasCraftingTable: Bool {
        return countBuildings(.craftingTable) > 0
    }

    func recipes(in category: RecipeCategory) -> [Recipe] {
        var all: [Recipe] = []

        // Machines and robots are crafted at the table, then placed.
        for kind in BuildingKind.allCases {
            if kind == .craftingTable { continue }
            all.append(Recipe(
                id: "build-\(kind.rawValue)",
                title: kind.title,
                icon: kind.icon,
                detail: kind.detail,
                category: .machines,
                cost: kind.cost,
                buildingKind: kind,
                needsTable: true
            ))
        }

        // Tools: each level harvests / hits harder.
        all.append(Recipe(id: "axe1", title: "Wooden Axe", icon: "🪓", detail: "Trees give +1 wood per hit.", category: .tools, cost: [(.wood, 5)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "axe2", title: "Stone Axe", icon: "🪓", detail: "Trees give +2 wood per hit.", category: .tools, cost: [(.wood, 5), (.stone, 5)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "axe3", title: "Iron Axe", icon: "🪓", detail: "Trees give +3 wood per hit.", category: .tools, cost: [(.ironPlate, 3), (.wood, 2)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "pick1", title: "Wooden Pickaxe", icon: "⛏️", detail: "Stone and ore give +1 per hit.", category: .tools, cost: [(.wood, 5)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "pick2", title: "Stone Pickaxe", icon: "⛏️", detail: "Stone and ore give +2 per hit.", category: .tools, cost: [(.wood, 5), (.stone, 5)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "pick3", title: "Iron Pickaxe", icon: "⛏️", detail: "Stone and ore give +3 per hit.", category: .tools, cost: [(.ironPlate, 3), (.wood, 2)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "sword1", title: "Wooden Sword", icon: "🗡️", detail: "Attack damage up.", category: .tools, cost: [(.wood, 6)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "sword2", title: "Stone Sword", icon: "🗡️", detail: "Attack damage up more.", category: .tools, cost: [(.wood, 4), (.stone, 6)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "sword3", title: "Iron Sword", icon: "⚔️", detail: "Big attack damage. Lair guards beware.", category: .tools, cost: [(.ironPlate, 4), (.copperWire, 2)], buildingKind: nil, needsTable: true))

        // Upgrades.
        all.append(Recipe(id: "armor", title: "Scrap Armor", icon: "🦺", detail: "Take 45% less damage from enemies.", category: .upgrades, cost: [(.ironPlate, 5), (.copperWire, 4)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "boots", title: "Swift Boots", icon: "🥾", detail: "Move and sprint faster.", category: .upgrades, cost: [(.copperWire, 5), (.crystal, 2)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "backpack", title: "Big Backpack", icon: "🎒", detail: "Base storage 180 → 300.", category: .upgrades, cost: [(.wood, 15), (.copperWire, 3)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "heal", title: "Repair Kit", icon: "🩹", detail: "Heal yourself to full health.", category: .upgrades, cost: [(.wood, 4), (.copperOre, 2)], buildingKind: nil, needsTable: true))

        var filtered: [Recipe] = []
        for recipe in all {
            if recipe.category == category {
                filtered.append(recipe)
            }
        }
        return filtered
    }

    func recipeOwned(_ recipe: Recipe) -> Bool {
        switch recipe.id {
        case "axe1": return axeLevel >= 1
        case "axe2": return axeLevel >= 2
        case "axe3": return axeLevel >= 3
        case "pick1": return pickLevel >= 1
        case "pick2": return pickLevel >= 2
        case "pick3": return pickLevel >= 3
        case "sword1": return swordLevel >= 1
        case "sword2": return swordLevel >= 2
        case "sword3": return swordLevel >= 3
        case "armor": return hasArmor
        case "boots": return hasBoots
        case "backpack": return hasBackpack
        default: return false
        }
    }

    func recipeLockedReason(_ recipe: Recipe) -> String? {
        // Tool levels must be crafted in order.
        switch recipe.id {
        case "axe2": if axeLevel < 1 { return "Craft Wooden Axe first" }
        case "axe3": if axeLevel < 2 { return "Craft Stone Axe first" }
        case "pick2": if pickLevel < 1 { return "Craft Wooden Pickaxe first" }
        case "pick3": if pickLevel < 2 { return "Craft Stone Pickaxe first" }
        case "sword2": if swordLevel < 1 { return "Craft Wooden Sword first" }
        case "sword3": if swordLevel < 2 { return "Craft Stone Sword first" }
        default: break
        }
        return nil
    }

    func canAffordRecipe(_ recipe: Recipe) -> Bool {
        for item in recipe.cost {
            if amount(item.0) < item.1 {
                return false
            }
        }
        return true
    }

    func craft(_ recipe: Recipe) {
        if recipe.needsTable && !nearCraftingTable {
            showMessage("🔨 Go stand near your Crafting Table to craft this.")
            return
        }
        if recipeOwned(recipe) {
            showMessage("You already have \(recipe.title).")
            return
        }
        if let reason = recipeLockedReason(recipe) {
            showMessage("🔒 \(reason).")
            return
        }

        if let kind = recipe.buildingKind {
            // Machines: crafting opens the placement ghost; cost is paid
            // when you CONFIRM the spot, like before.
            showCrafting = false
            selectBuilding(kind)
            return
        }

        if !canAffordRecipe(recipe) {
            showMessage("Need \(recipe.costText) for \(recipe.title).")
            return
        }
        for item in recipe.cost {
            inventory[item.0] = amount(item.0) - item.1
        }
        switch recipe.id {
        case "axe1": axeLevel = 1
        case "axe2": axeLevel = 2
        case "axe3": axeLevel = 3
        case "pick1": pickLevel = 1
        case "pick2": pickLevel = 2
        case "pick3": pickLevel = 3
        case "sword1": swordLevel = 1
        case "sword2": swordLevel = 2
        case "sword3": swordLevel = 3
        case "armor": hasArmor = true
        case "boots": hasBoots = true
        case "backpack": hasBackpack = true
        case "heal": playerHealth = 100
        default: break
        }
        let generator: UIImpactFeedbackGenerator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        showMessage("\(recipe.icon) Crafted \(recipe.title)!", seconds: 3.5)
        saveGame()
    }

    // MARK: Demolish (quality of life)

    func demolishNearest() {
        var best: Building?
        var bestDistance: Float = 7
        for building in buildings {
            let distance: Float = distanceXZ(playerPosition, building.position)
            if distance < bestDistance {
                bestDistance = distance
                best = building
            }
        }
        guard let building = best else {
            showMessage("Stand near a machine to demolish it (half the cost back).")
            return
        }
        for item in building.kind.cost {
            _ = addResource(item.0, item.1 / 2, ignoreCapacity: true)
        }
        building.node.removeFromParentNode()
        buildings.removeAll { $0 === building }
        if selectedBuilding != nil {
            cancelBuild()
        }
        showMessage("🧱 Demolished \(building.kind.title). Half the materials refunded.")
        saveGame()
    }
}
