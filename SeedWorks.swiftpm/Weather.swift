import Foundation
import SceneKit
import UIKit

// Weather & seasons (v13): rain waters farms but cuts solar,
// storms are stronger, winter slows growth and brings snow.

enum WeatherKind: String {
    case clear, rain, storm, snow
    var title: String {
        switch self {
        case .clear: return "Clear"
        case .rain: return "Rain"
        case .storm: return "Storm"
        case .snow: return "Snow"
        }
    }
    var solarFactor: Float {
        switch self {
        case .clear: return 1
        case .rain: return 0.45
        case .storm: return 0.2
        case .snow: return 0.6
        }
    }
}

extension GameModel {

    var seasonName: String {
        switch ((dayCount - 1) / 4) % 4 {
        case 0: return "Spring"
        case 1: return "Summer"
        case 2: return "Autumn"
        default: return "Winter"
        }
    }

    var isWinter: Bool { return seasonName == "Winter" }

    var weatherText: String {
        return "\(seasonName) · \(weather.title)"
    }

    func updateWeather(dt: Float) {
        if !worldWeatherOn {
            weather = .clear
            return
        }
        weatherTimer -= dt
        if weatherTimer <= 0 {
            weatherTimer = Float.random(in: 110...220)
            let roll: Float = Float.random(in: 0..<1)
            let old: WeatherKind = weather
            if isWinter {
                weather = roll < 0.45 ? .snow : (roll < 0.6 ? .storm : .clear)
            } else if seasonName == "Summer" {
                weather = roll < 0.75 ? .clear : (roll < 0.92 ? .rain : .storm)
            } else {
                weather = roll < 0.55 ? .clear : (roll < 0.85 ? .rain : .storm)
            }
            if weather != old && phase == .playing {
                switch weather {
                case .rain: showMessage("Rain begins. Tree farms grow faster, solar drops.", seconds: 4)
                case .storm: showMessage("Storm! Solar is weak. Stay near lamps and the sphere.", seconds: 4)
                case .snow: showMessage("Snowfall. Growth slows in winter.", seconds: 4)
                case .clear: showMessage("The sky clears.", seconds: 3)
                }
                refreshPower()
            }
        }
        if let rain = rainNode {
            rain.position = SCNVector3(x: playerPosition.x, y: 0, z: playerPosition.z)
            rain.isHidden = weather == .clear
            rain.opacity = weather == .storm ? 0.85 : 0.55
        }
    }

    func makeRain() {
        let rain: SCNNode = SCNNode()
        var rng: SeedRNG = SeedRNG(seed: 4242)
        for _ in 0..<90 {
            let drop: SCNNode = addBox(width: 0.035, height: 0.85, depth: 0.035,
                                       color: UIColor(rgb: 0xBFE3F5),
                                       x: rng.rangeFloat(-22, 22),
                                       y: rng.rangeFloat(4, 17),
                                       z: rng.rangeFloat(-22, 22),
                                       parent: rain, emissive: true)
            drop.castsShadow = false
            drop.opacity = 0.7
        }
        rain.isHidden = true
        scene.rootNode.addChildNode(rain)
        rainNode = rain
    }

    // MARK: Fishing

    func nearPond() -> Bool {
        for pond in pondCenters.values {
            if distanceXZ(playerPosition, pond) < 7.5 { return true }
        }
        return false
    }

    func goFishing() {
        if !nearPond() {
            showMessage("Find a pond to fish. Look for blue water with reeds.")
            return
        }
        if hunger < 5 {
            showMessage("Too hungry to fish. Eat something first.")
            return
        }
        hunger = max(0, hunger - 3)
        let roll: Float = Float.random(in: 0..<1)
        if roll < 0.18 {
            showMessage("The fish got away...")
        } else if roll < 0.28 {
            _ = addResource(.crystal, 1, ignoreCapacity: true)
            showMessage("You caught a crystal fish! +1 crystal", seconds: 4)
        } else {
            let count: Int = roll > 0.85 ? 2 : 1
            _ = addResource(.fish, count, ignoreCapacity: true)
            totalFishCaught += count
            showMessage("Caught \(count) fish. Cook at a campfire or sell at the market.")
        }
        saveGame()
    }

    // MARK: Beekeeping

    func harvestHoney() {
        var hive: Building?
        var hiveDistance: Float = 6
        for building in buildings where building.kind == .beehive {
            let distance: Float = distanceXZ(playerPosition, building.position)
            if distance < hiveDistance { hiveDistance = distance; hive = building }
        }
        guard let hive = hive else {
            showMessage("Stand near a Beehive to collect honey.")
            return
        }
        if hive.buffer <= 0 {
            showMessage("No honey yet. Bees work faster near trees and flowers.")
            return
        }
        // Rushing the bees makes them angry.
        if elapsed - lastHoneyHarvest < 20 && hive.buffer < 3 {
            playerHealth = max(1, playerHealth - 6)
            hurtTimer = 0
            showMessage("The bees are angry! Wait for more honey before rushing them.")
            return
        }
        lastHoneyHarvest = elapsed
        let taken: Int = hive.buffer
        hive.buffer = 0
        hive.bufferKind = nil
        _ = addResource(.honey, taken, ignoreCapacity: true)
        showMessage("Collected \(taken) honey. Eat it or sell it to villagers.")
        saveGame()
    }

    // MARK: Villager market (daily prices)

    func marketPrice(_ kind: ResourceKind) -> Int {
        var rng: SeedRNG = SeedRNG(seed: UInt64(dayCount * 131 + kind.rawValue.count * 17 + seed))
        let base: Int
        switch kind {
        case .wood: base = 2
        case .stone: base = 2
        case .apple: base = 5
        case .fish: base = 9
        case .honey: base = 16
        case .meal: base = 14
        case .plank: base = 5
        case .ironPlate: base = 18
        case .copperWire: base = 8
        case .crystal: base = 60
        case .gear: base = 22
        case .wool: base = 7
        case .goldBar: base = 34
        default: base = 3
        }
        let swing: Float = 0.7 + rng.nextFloat() * 0.8
        return max(1, Int(Float(base) * swing))
    }

    func sellToMarket(_ kind: ResourceKind) {
        if villagers.isEmpty {
            showMessage("No villagers yet. Build a bed in a walled room first.")
            return
        }
        let count: Int = min(amount(kind), 10)
        if count <= 0 {
            showMessage("You have no \(kind.title) to sell.")
            return
        }
        inventory[kind] = amount(kind) - count
        var earned: Int = count * marketPrice(kind)
        if hasVillagerJob(.trader) {
            earned = Int(Float(earned) * 1.25)
        }
        coins += earned
        showMessage("Sold \(count) \(kind.title) for \(earned) coins. Balance: \(coins)")
        saveGame()
    }

    func buyFromMarket(_ kind: ResourceKind) {
        var price: Int = marketPrice(kind) * 2
        if hasVillagerJob(.trader) {
            price = max(1, Int(Float(price) * 0.85))
        }
        if coins < price {
            showMessage("Need \(price) coins for \(kind.title). Sell surplus first.")
            return
        }
        coins -= price
        _ = addResource(kind, kind == .treeSeed ? 3 : 1, ignoreCapacity: true)
        showMessage("Bought \(kind.title) for \(price) coins. Balance: \(coins)")
        saveGame()
    }
}
