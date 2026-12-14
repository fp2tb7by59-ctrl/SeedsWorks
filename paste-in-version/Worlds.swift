import Foundation
import SceneKit
import UIKit

// Multiple worlds + world settings (v18). Each world has its own
// save slot; the old single save migrates in as "My World".

struct WorldMeta: Codable, Identifiable {
    var id: String
    var name: String
    var seed: Int
    var lastPlayed: Double
    var dayCount: Int
    var coreLevel: Int
    var difficulty: Int      // 0 peaceful, 1 normal, 2 hard
    var dayMinutes: Int      // length of one full day
    var weatherOn: Bool
    var creative: Bool

    var difficultyName: String {
        switch difficulty {
        case 0: return "Peaceful"
        case 2: return "Hard"
        default: return "Normal"
        }
    }
}

extension GameModel {

    var worldsIndexKey: String { return "SeedWorksWorldsV1" }
    var legacySaveKey: String { return "SeedWorksSaveV1" }

    func saveKeyForWorld(_ id: String) -> String {
        return "SeedWorksSave-\(id)"
    }

    var activeSaveKey: String {
        if let id = currentWorldID {
            return saveKeyForWorld(id)
        }
        return legacySaveKey
    }

    func persistWorldsIndex() {
        if let data = try? JSONEncoder().encode(worlds) {
            UserDefaults.standard.set(data, forKey: worldsIndexKey)
        }
        hasSave = !worlds.isEmpty
    }

    /// Load the world list; migrate the pre-v18 single save once.
    func loadWorldsIndex() {
        if let data = UserDefaults.standard.data(forKey: worldsIndexKey),
           let decoded = try? JSONDecoder().decode([WorldMeta].self, from: data) {
            worlds = decoded.sorted { $0.lastPlayed > $1.lastPlayed }
        } else if let legacy = UserDefaults.standard.data(forKey: legacySaveKey),
                  let saved = try? JSONDecoder().decode(SavedGame.self, from: legacy) {
            let meta: WorldMeta = WorldMeta(id: UUID().uuidString, name: "My World",
                                            seed: saved.seed,
                                            lastPlayed: Date().timeIntervalSince1970,
                                            dayCount: saved.dayCount ?? 1,
                                            coreLevel: saved.coreLevel ?? 1,
                                            difficulty: 1, dayMinutes: 8,
                                            weatherOn: true, creative: false)
            UserDefaults.standard.set(legacy, forKey: saveKeyForWorld(meta.id))
            UserDefaults.standard.removeObject(forKey: legacySaveKey)
            worlds = [meta]
            persistWorldsIndex()
        } else {
            worlds = []
        }
        hasSave = !worlds.isEmpty
    }

    func createWorld(name: String, seed: Int, difficulty: Int,
                     dayMinutes: Int, weatherOn: Bool, creative: Bool,
                     starterKit: Bool) {
        let cleanName: String = name.trimmingCharacters(in: .whitespaces)
        let meta: WorldMeta = WorldMeta(
            id: UUID().uuidString,
            name: cleanName.isEmpty ? "World \(worlds.count + 1)" : cleanName,
            seed: seed == 0 ? 12345 : seed,
            lastPlayed: Date().timeIntervalSince1970,
            dayCount: 1, coreLevel: 1, difficulty: difficulty,
            dayMinutes: max(2, min(30, dayMinutes)),
            weatherOn: weatherOn, creative: creative)
        worlds.insert(meta, at: 0)
        currentWorldID = meta.id
        applyWorldSettings(meta)
        persistWorldsIndex()
        saveDeleted = false
        resetWorld(newSeed: meta.seed)
        if starterKit || creative {
            inventory[.wood] = 40
            inventory[.stone] = 25
            inventory[.coal] = 10
            inventory[.apple] = 4
        }
        if creative {
            coreLevel = 5
            applyCoreVisual()
        }
        seedText = String(meta.seed)
        showMessage(creative
            ? "Creative world: all eras unlocked, starter kit given."
            : "Punch trees, build a Crafting Table, grow your factory.", seconds: 5)
        phase = .playing
        saveGame()
    }

    func applyWorldSettings(_ meta: WorldMeta) {
        worldDifficulty = meta.difficulty
        worldDayMinutes = meta.dayMinutes
        worldWeatherOn = meta.weatherOn
        worldCreative = meta.creative
    }

    func loadWorld(_ meta: WorldMeta) {
        currentWorldID = meta.id
        applyWorldSettings(meta)
        continueGame()
    }

    func deleteWorld(_ meta: WorldMeta) {
        UserDefaults.standard.removeObject(forKey: saveKeyForWorld(meta.id))
        worlds.removeAll { $0.id == meta.id }
        if currentWorldID == meta.id {
            currentWorldID = nil
        }
        persistWorldsIndex()
        showMessage("World \"\(meta.name)\" deleted.")
    }

    /// A save always belongs to a listed world.
    func ensureCurrentWorld() {
        if currentWorldID != nil { return }
        if let first = worlds.first {
            currentWorldID = first.id
            return
        }
        let meta: WorldMeta = WorldMeta(id: UUID().uuidString, name: "My World",
                                        seed: seed, lastPlayed: Date().timeIntervalSince1970,
                                        dayCount: dayCount, coreLevel: coreLevel,
                                        difficulty: worldDifficulty,
                                        dayMinutes: worldDayMinutes,
                                        weatherOn: worldWeatherOn, creative: worldCreative)
        worlds = [meta]
        currentWorldID = meta.id
        persistWorldsIndex()
    }

    /// Keep the list entry fresh after every save.
    func touchCurrentWorld() {
        guard let id = currentWorldID,
              let index = worlds.firstIndex(where: { $0.id == id }) else { return }
        worlds[index].lastPlayed = Date().timeIntervalSince1970
        worlds[index].dayCount = dayCount
        worlds[index].coreLevel = coreLevel
        worlds[index].seed = seed
        worlds.sort { $0.lastPlayed > $1.lastPlayed }
        persistWorldsIndex()
    }
}
