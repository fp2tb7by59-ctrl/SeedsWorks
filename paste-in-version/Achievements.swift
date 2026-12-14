import Foundation
import SceneKit
import UIKit

// Achievement system: hype milestones with rewards, shown in the Guide.

struct Achievement {
    let id: String
    let icon: String
    let title: String
    let detail: String
}

extension GameModel {

    var allAchievements: [Achievement] {
        return [
            Achievement(id: "firstTree", icon: "🌳", title: "First Punch", detail: "Harvest your first resource"),
            Achievement(id: "harvest100", icon: "⛏️", title: "Hard Worker", detail: "Harvest 100 resources"),
            Achievement(id: "harvest1000", icon: "🏭", title: "Factory Boss", detail: "Harvest 1000 resources"),
            Achievement(id: "table", icon: "🔨", title: "Crafter", detail: "Place a Crafting Table"),
            Achievement(id: "firstMachine", icon: "🪚", title: "Automation!", detail: "Build your first extractor"),
            Achievement(id: "beltLine", icon: "➡️", title: "Belt Line", detail: "Build 5 conveyors"),
            Achievement(id: "refine10", icon: "🏭", title: "Refined Taste", detail: "Refine 10 items"),
            Achievement(id: "generator", icon: "⚡", title: "Power Up", detail: "Build a Coal Generator"),
            Achievement(id: "robot", icon: "🤖", title: "Robot Friend", detail: "Build your first robot"),
            Achievement(id: "villager", icon: "🏡", title: "Good Neighbour", detail: "A villager moves in"),
            Achievement(id: "village", icon: "🏘️", title: "Village Founder", detail: "3 villagers live in your base"),
            Achievement(id: "lair", icon: "🏆", title: "Lair Slayer", detail: "Clear an enemy lair"),
            Achievement(id: "crystal10", icon: "💎", title: "Crystal Collector", detail: "Collect 10 crystal"),
            Achievement(id: "cook", icon: "🍲", title: "Master Chef", detail: "Cook your first meal"),
            Achievement(id: "farm", icon: "🌱", title: "Tree Farmer", detail: "Plant 5 tree seeds"),
            Achievement(id: "house", icon: "🏠", title: "Home Builder", detail: "Build 20 house pieces"),
            Achievement(id: "rich", icon: "📦", title: "Stockpile", detail: "Store 400 resources"),
            Achievement(id: "explorer", icon: "🗺️", title: "Explorer", detail: "Travel 150m from the Core"),
            Achievement(id: "core5", icon: "⭐", title: "Expedition Core", detail: "Upgrade the Core to Lv 5"),
            Achievement(id: "battery", icon: "🔋", title: "Wireless Light", detail: "Build a Battery"),
            Achievement(id: "contract", icon: "📜", title: "Contractor", detail: "Complete a contract"),
            Achievement(id: "landmark", icon: "🧭", title: "Landmark Found", detail: "Discover a far landmark")
        ]
    }

    func achievementDone(_ id: String) -> Bool {
        switch id {
        case "firstTree": return totalHarvested >= 1
        case "harvest100": return totalHarvested >= 100
        case "harvest1000": return totalHarvested >= 1000
        case "table": return countBuildings(.craftingTable) >= 1
        case "firstMachine": return buildings.contains { $0.kind.isExtractor }
        case "beltLine": return countBuildings(.conveyor) >= 5
        case "refine10": return totalRefined >= 10
        case "generator": return countBuildings(.generator) >= 1
        case "robot": return robots.count >= 1
        case "villager": return villagers.count >= 1
        case "village": return villagers.count >= 3
        case "lair": return clearedLairs.count >= 1
        case "crystal10": return totalCrystal >= 10
        case "cook": return totalCooked >= 1
        case "farm": return totalPlanted >= 5
        case "house": return buildings.filter { $0.kind.isBuildingPiece }.count >= 20
        case "rich": return totalStored >= 400
        case "explorer": return distanceXZ(playerPosition, corePosition) >= 150
        case "core5": return coreLevel >= 5
        case "battery": return countBuildings(.battery) >= 1
        case "contract": return contractsCompleted >= 1
        case "landmark": return !discoveredLandmarks.isEmpty
        default: return false
        }
    }

    func checkAchievements() {
        for achievement in allAchievements {
            if !unlockedAchievements.contains(achievement.id) && achievementDone(achievement.id) {
                unlockedAchievements.insert(achievement.id)
                if achievement.id == "lair" {
                    _ = addResource(.crystal, 2, ignoreCapacity: true)
                    showMessage("🏆 ACHIEVEMENT: \(achievement.icon) \(achievement.title)! Reward +2 💎", seconds: 5)
                } else {
                    _ = addResource(.meal, 1, ignoreCapacity: true)
                    _ = addResource(.wood, 10, ignoreCapacity: true)
                    showMessage("🏆 ACHIEVEMENT: \(achievement.icon) \(achievement.title)! Reward +1 🍲 +10 🪵", seconds: 5)
                }
                saveGame()
            }
        }
    }

    // MARK: Cooking and hunger

    func cookMeal() {
        var near: Building?
        var nearDistance: Float = 6
        for building in buildings where building.kind == .campfire || building.kind == .stove {
            let distance: Float = distanceXZ(playerPosition, building.position)
            if distance < nearDistance {
                nearDistance = distance
                near = building
            }
        }
        guard let near = near else {
            showMessage("Stand near a Campfire 🔥 or Stove 🍳 to cook.")
            return
        }
        if near.kind == .stove && !near.powered {
            showMessage("🍳 The stove needs wire power!")
            return
        }
        let useFish: Bool = amount(.apple) < 2 && amount(.fish) >= 2
        if amount(.apple) < 2 && !useFish {
            showMessage("Need 2 apples or 2 fish. Punch trees or fish at a pond!")
            return
        }
        if near.kind == .campfire {
            if amount(.wood) < 1 {
                showMessage("🔥 Need 1 wood for the campfire.")
                return
            }
            inventory[.wood] = amount(.wood) - 1
            if useFish { inventory[.fish] = amount(.fish) - 2 } else { inventory[.apple] = amount(.apple) - 2 }
            _ = addResource(.meal, 1, ignoreCapacity: true)
            totalCooked += 1
            showMessage("🍲 Cooked a meal on the campfire! Tap Eat when hungry.")
        } else {
            if amount(.coal) < 1 {
                showMessage("🍳 Need 1 coal for the stove.")
                return
            }
            inventory[.coal] = amount(.coal) - 1
            if useFish { inventory[.fish] = amount(.fish) - 2 } else { inventory[.apple] = amount(.apple) - 2 }
            _ = addResource(.meal, 2, ignoreCapacity: true)
            totalCooked += 2
            showMessage("🍲🍲 Stove cooked 2 meals!")
        }
        checkAchievements()
        saveGame()
    }

    func eatFood() {
        if amount(.meal) > 0 {
            inventory[.meal] = amount(.meal) - 1
            hunger = min(100, hunger + 70)
            playerHealth = min(100, playerHealth + 30)
            showMessage("🍲 Yum! Hunger and health restored.")
        } else if amount(.honey) > 0 {
            inventory[.honey] = amount(.honey) - 1
            hunger = min(100, hunger + 35)
            playerHealth = min(100, playerHealth + 15)
            showMessage("Sweet honey! Hunger and health restored.")
        } else if amount(.apple) > 0 {
            inventory[.apple] = amount(.apple) - 1
            hunger = min(100, hunger + 25)
            playerHealth = min(100, playerHealth + 5)
            showMessage("🍎 Crunch! Hunger +25.")
        } else {
            showMessage("No food. Punch trees for 🍎 apples, cook at a 🔥 campfire.")
            return
        }
        saveGame()
    }

    func updateHunger(dt: Float) {
        hunger = worldCreative ? 100 : max(0, hunger - dt * 0.09)
        if hunger <= 0 {
            playerHealth = max(1, playerHealth - dt * 0.8)
        }
        achievementTimer += dt
        if achievementTimer > 2 {
            achievementTimer = 0
            checkAchievements()
        }
    }
}
