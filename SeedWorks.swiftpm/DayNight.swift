import Foundation
import SceneKit
import UIKit

// Day and night cycle (v11): sun and moon cross the sky, sky colors
// change, solar panels only generate in daylight, beds let you sleep
// through the night.

extension GameModel {

    /// 0 = midnight, 0.25 = sunrise, 0.5 = noon, 0.75 = sunset.
    /// One full day lasts 8 minutes.
    var dayLengthSeconds: Float { return Float(max(2, worldDayMinutes)) * 60 }

    /// 0 at night, 1 at noon, smooth at sunrise/sunset.
    var daylightFactor: Float {
        let sunHeight: Float = sinf((dayTime - 0.25) * Float.pi * 2)
        return max(0, min(1, sunHeight * 1.6 + 0.12))
    }

    var isNight: Bool { return daylightFactor < 0.08 }

    var clockText: String {
        let hours: Int = Int(dayTime * 24)
        let minutes: Int = Int((dayTime * 24 - Float(hours)) * 60)
        let icon: String = isNight ? "🌙" : (daylightFactor < 0.45 ? "🌅" : "☀️")
        return "\(icon) Day \(dayCount) · \(String(format: "%02d:%02d", hours, minutes))"
    }

    func updateDayNight(dt: Float) {
        let wasNight: Bool = isNight
        dayTime += dt / dayLengthSeconds
        if dayTime >= 1 {
            dayTime -= 1
            dayCount += 1
            showMessage("☀️ Day \(dayCount) begins!", seconds: 4)
        }
        if !wasNight && isNight && phase == .playing {
            showMessage("🌙 Night falls. Solar panels stop - coal and lamps time! Sleep in a 🛏️ bed to skip.", seconds: 5)
        }
        applySky()
    }

    func applySky() {
        let factor: Float = daylightFactor
        let angle: Float = (dayTime - 0.25) * Float.pi * 2
        // Sun crosses east -> west; moon opposite.
        sunNode.position = SCNVector3(x: playerPosition.x + cosf(angle) * 70,
                                      y: sinf(angle) * 65 + 4,
                                      z: playerPosition.z + 30)
        sunNode.look(at: playerPosition, up: SCNVector3(x: 0, y: 1, z: 0),
                     localFront: SCNVector3(x: 0, y: 0, z: -1))
        if let light = sunNode.light {
            light.intensity = CGFloat(60 + factor * 980)
            light.color = factor < 0.45 && factor > 0.02
                ? UIColor(rgb: 0xFFB36B) : UIColor(rgb: 0xFFF2D8)
        }
        if let moon = moonNode {
            moon.position = SCNVector3(x: playerPosition.x - cosf(angle) * 120,
                                       y: -sinf(angle) * 80 + 18,
                                       z: playerPosition.z - 60)
            moon.isHidden = factor > 0.25
        }
        if let stars = starsNode {
            stars.position = SCNVector3(x: playerPosition.x, y: 0, z: playerPosition.z)
            stars.isHidden = factor > 0.18
        }
        // Sky: deep blue night -> orange dawn/dusk -> bright day.
        let dawn: Float = max(0, 1 - abs(factor - 0.22) * 4)
        let red: CGFloat = CGFloat(0.05 + factor * 0.48 + dawn * 0.38)
        let green: CGFloat = CGFloat(0.08 + factor * 0.67 + dawn * 0.12)
        let blue: CGFloat = CGFloat(0.22 + factor * 0.66 - dawn * 0.1)
        scene.background.contents = UIColor(red: red, green: green, blue: blue, alpha: 1)
        scene.fogColor = UIColor(red: red, green: green, blue: blue, alpha: 1)
        if let ambient = ambientNode?.light {
            ambient.intensity = CGFloat(95 + factor * 360)
        }
    }

    func makeSkyBodies() {
        let moon: SCNNode = addSphere(radius: 6, color: UIColor(rgb: 0xF4F1DE),
                                      x: 0, y: 60, z: -60, parent: scene.rootNode, emissive: true)
        moon.castsShadow = false
        moonNode = moon
        let stars: SCNNode = SCNNode()
        var rng: SeedRNG = SeedRNG(seed: 777)
        for _ in 0..<140 {
            let starAngle: Float = rng.nextFloat() * Float.pi * 2
            let starRadius: Float = 60 + rng.nextFloat() * 110
            let star: SCNNode = addSphere(radius: 0.55, color: UIColor(white: 1, alpha: 1),
                                          x: sinf(starAngle) * starRadius,
                                          y: 55 + rng.nextFloat() * 70,
                                          z: cosf(starAngle) * starRadius,
                                          parent: stars, emissive: true)
            star.castsShadow = false
        }
        scene.rootNode.addChildNode(stars)
        starsNode = stars
    }

    /// Sleep in a bed: skip to morning, heal, get hungry.
    func sleepInBed() {
        var nearBed: Bool = false
        for building in buildings where building.kind == .bed {
            if distanceXZ(playerPosition, building.position) < 5 {
                nearBed = true
            }
        }
        if !nearBed {
            showMessage("Stand near a 🛏️ Bed to sleep.")
            return
        }
        if dayTime > 0.3 && dayTime < 0.72 {
            showMessage("☀️ It's daytime - sleep when evening comes.")
            return
        }
        if dayTime >= 0.72 {
            dayCount += 1
        }
        dayTime = 0.29
        playerHealth = 100
        hunger = max(5, hunger - 25)
        // Villagers get fresh quests in the morning.
        savedVillagerQuests = [:]
        for villager in villagers {
            villager.quest = nil
        }
        applySky()
        refreshPower()
        showMessage("🌅 Good morning! Day \(dayCount). Fully healed, a bit hungry.", seconds: 5)
        saveGame()
    }
}
