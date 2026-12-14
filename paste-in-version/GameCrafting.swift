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
            if kind == .craftingTable || kind == .trainCart { continue }
            all.append(Recipe(
                id: "build-\(kind.rawValue)",
                title: kind.title,
                icon: kind.icon,
                detail: kind.detail,
                category: kind.isBuildingPiece ? .building : .machines,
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
        all.append(Recipe(id: "armor1", title: "Wool Armor", icon: "🧶", detail: "Take 22% less damage. Shear sheep for wool.", category: .upgrades, cost: [(.wool, 8), (.wood, 4)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "armor2", title: "Iron Armor", icon: "🦺", detail: "Take 42% less damage from enemies.", category: .upgrades, cost: [(.ironPlate, 6), (.gear, 2)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "armor3", title: "Gold Armor", icon: "🏆", detail: "Take 58% less damage. Shiny and strong.", category: .upgrades, cost: [(.goldBar, 5), (.gear, 2)], buildingKind: nil, needsTable: true))
        all.append(Recipe(id: "armor4", title: "Crystal Armor", icon: "💎", detail: "Take 72% less damage. Best armor in SeedWorks.", category: .upgrades, cost: [(.crystal, 6), (.goldBar, 3), (.gear, 3)], buildingKind: nil, needsTable: true))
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
        case "armor1": return armorLevel >= 1
        case "armor2": return armorLevel >= 2
        case "armor3": return armorLevel >= 3
        case "armor4": return armorLevel >= 4
        case "boots": return hasBoots
        case "backpack": return hasBackpack
        default: return false
        }
    }

    func recipeLockedReason(_ recipe: Recipe) -> String? {
        // Era gating first: locked recipes stay visible with the
        // era needed. Grandfathered saves derive Core level from
        // buildings owned, so nothing already built locks out.
        let neededEra: Int = recipeEra(recipe)
        if neededEra > currentEra {
            return "🔒 \(eraName(neededEra)) era — Core Lv \(neededEra)"
        }
        // Tool levels must be crafted in order.
        switch recipe.id {
        case "axe2": if axeLevel < 1 { return "Craft Wooden Axe first" }
        case "axe3": if axeLevel < 2 { return "Craft Stone Axe first" }
        case "pick2": if pickLevel < 1 { return "Craft Wooden Pickaxe first" }
        case "pick3": if pickLevel < 2 { return "Craft Stone Pickaxe first" }
        case "sword2": if swordLevel < 1 { return "Craft Wooden Sword first" }
        case "sword3": if swordLevel < 2 { return "Craft Stone Sword first" }
        case "armor2": if armorLevel < 1 { return "Craft Wool Armor first" }
        case "armor3": if armorLevel < 2 { return "Craft Iron Armor first" }
        case "armor4": if armorLevel < 3 { return "Craft Gold Armor first" }
        case "build-robot", "build-fighterRobot":
            if countBuildings(.chargingStation) == 0 {
                return "Build a Charging Station 🔋 first"
            }
        default: break
        }
        return nil
    }

    func canAffordRecipe(_ recipe: Recipe) -> Bool {
        return canAfford(cost: recipe.cost)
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
            if !worldCreative { inventory[item.0] = amount(item.0) - item.1 }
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
        case "armor1": armorLevel = max(armorLevel, 1)
        case "armor2": armorLevel = max(armorLevel, 2)
        case "armor3": armorLevel = max(armorLevel, 3)
        case "armor4": armorLevel = max(armorLevel, 4)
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
        refreshPower()
        if selectedBuilding != nil {
            cancelBuild()
        }
        showMessage("🧱 Demolished \(building.kind.title). Half the materials refunded.")
        saveGame()
    }

    func nearestBuilding(maxDistance: Float) -> Building? {
        var best: Building?
        var bestDistance: Float = maxDistance
        for building in buildings {
            let distance: Float = distanceXZ(playerPosition, building.position)
            if distance < bestDistance {
                bestDistance = distance
                best = building
            }
        }
        return best
    }

    /// Chest filter: cycle All -> each resource. Belts and robots
    /// only deliver the chosen resource into this chest.
    func cycleChestFilter() {
        guard let chest = nearestBuilding(maxDistance: 6), chest.kind == .storage else {
            showMessage("Stand near a Big Chest to set its filter.")
            return
        }
        let options: [ResourceKind?] = [nil, .wood, .stone, .ironOre, .copperOre, .coal, .ironPlate, .copperWire, .crystal]
        var nextIndex: Int = 0
        for (index, option) in options.enumerated() {
            if option == chest.filterKind {
                nextIndex = (index + 1) % options.count
            }
        }
        chest.filterKind = options[nextIndex]
        if let filter = chest.filterKind {
            showMessage("📦 Chest filter: only \(filter.icon) \(filter.title) goes in.")
        } else {
            showMessage("📦 Chest filter: everything goes in.")
        }
        saveGame()
    }

    /// Extractor upgrades: expensive, +60% speed per level, max 3.
    func upgradeNearestExtractor() {
        guard let machine = nearestBuilding(maxDistance: 6), machine.kind.isExtractor else {
            showMessage("Stand near an extractor/miner/drill to upgrade it.")
            return
        }
        if machine.level >= 3 {
            showMessage("\(machine.kind.title) is already level 3 (max).")
            return
        }
        let cost: [(ResourceKind, Int)] = machine.level == 1
            ? [(.ironPlate, 3), (.copperWire, 4)]
            : [(.ironPlate, 6), (.copperWire, 8), (.crystal, 1)]
        if !canAfford(cost: cost) {
            showMessage("⬆️ Upgrade to level \(machine.level + 1) needs \(formatCostText(for: cost))")
            return
        }
        for item in cost {
            if !worldCreative { inventory[item.0] = amount(item.0) - item.1 }
        }
        machine.level += 1
        machine.node.scale = SCNVector3(x: 1 + Float(machine.level - 1) * 0.12,
                                        y: 1 + Float(machine.level - 1) * 0.12,
                                        z: 1 + Float(machine.level - 1) * 0.12)
        showMessage("⬆️ \(machine.kind.title) upgraded to level \(machine.level)! Much faster now.")
        saveGame()
    }
}
