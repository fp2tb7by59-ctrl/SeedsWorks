import Foundation
import SceneKit
import UIKit

// Wired power (v8): Core, solar panels and coal generators feed
// machines through wires. Repeaters extend the wire range. A machine
// with no wire to a live source does not run.

extension GameModel {

    var wireRange: Float { return 14 }
    var batteryRange: Float { return 12 }
    var batteryCapacity: Float { return 1000 }

    func isPowerSource(_ building: Building) -> Bool {
        if building.kind == .solarPanel { return daylightFactor * weather.solarFactor > 0.08 }
        if building.kind == .generator { return building.fuel > 0 }
        if building.kind == .battery { return building.charge > 1 }
        return false
    }

    /// Recompute wired power + battery coverage, redraw wires.
    /// Strong points (Core, fueled Coal Generators, repeaters fed
    /// by them) charge Batteries fast. Solar points are weak: they
    /// keep the wired flag alive but only trickle into Batteries.
    /// A charged Battery then powers everything within 12m with
    /// NO wires — far lamp posts included (Mark, v16).
    func refreshPower() {
        // (position, range, isStrong)
        var livePoints: [(SCNVector3, Float, Bool)] = [(corePosition, 17, true)]
        for building in buildings {
            if building.kind == .generator && building.fuel > 0 {
                livePoints.append((building.position, wireRange, true))
            } else if building.kind == .solarPanel
                        && daylightFactor * weather.solarFactor > 0.08 {
                livePoints.append((building.position, wireRange, false))
            }
        }
        // Repeaters chain; strong if any strong point feeds them.
        var liveRepeaters: Set<UUID> = []
        var strongRepeaters: Set<UUID> = []
        var changed: Bool = true
        while changed {
            changed = false
            for building in buildings where building.kind == .repeater {
                var fedStrong: Bool = false
                var fed: Bool = false
                for point in livePoints {
                    if distanceXZ(building.position, point.0) <= point.1 {
                        fed = true
                        if point.2 { fedStrong = true }
                    }
                }
                if fed && !liveRepeaters.contains(building.id) {
                    liveRepeaters.insert(building.id)
                    if fedStrong { strongRepeaters.insert(building.id) }
                    livePoints.append((building.position, wireRange, fedStrong))
                    changed = true
                } else if fedStrong && !strongRepeaters.contains(building.id) {
                    strongRepeaters.insert(building.id)
                    livePoints.append((building.position, wireRange, true))
                    changed = true
                }
            }
        }
        func wiredState(_ building: Building) -> (Bool, Bool) {
            var fed: Bool = false
            var fedStrong: Bool = false
            for point in livePoints {
                if distanceXZ(building.position, point.0) <= point.1 {
                    fed = true
                    if point.2 { fedStrong = true }
                }
            }
            return (fed, fedStrong)
        }
        // First pass: wired power + battery charging state.
        for building in buildings {
            building.poweredByBattery = false
            if building.kind == .repeater {
                building.powered = liveRepeaters.contains(building.id)
                building.batteryCharging = false
            } else if building.kind == .battery {
                let state: (Bool, Bool) = wiredState(building)
                // Fast charge only from strong points; solar trickle
                // is handled in updateBatteries by nearby panels.
                building.batteryCharging = state.1
                building.powered = state.0 || building.charge > 1
            } else if building.kind == .generator {
                building.powered = building.fuel > 0 || wiredState(building).0
                building.batteryCharging = false
            } else if building.kind == .solarPanel {
                building.powered = true
                building.batteryCharging = false
            } else {
                building.powered = wiredState(building).0
                building.batteryCharging = false
            }
        }
        // Second pass: charged batteries power their 12m radius
        // wirelessly. They do not charge other batteries.
        for battery in buildings where battery.kind == .battery && battery.charge > 1 {
            for building in buildings {
                if building === battery || building.kind == .battery { continue }
                if building.powered { continue }
                if distanceXZ(building.position, battery.position) <= batteryRange {
                    building.powered = true
                    building.poweredByBattery = true
                }
            }
        }
        var signature: String = ""
        for building in buildings where building.powered {
            signature += "\(building.id.uuidString)\(building.poweredByBattery ? "b" : "w");"
        }
        signature += "|\(livePoints.count)|\(Int(daylightFactor * 10))|\(coreLevel)"
        if signature != wireSignature {
            wireSignature = signature
            let wiredPoints: [(SCNVector3, Float)] = livePoints.map { ($0.0, $0.1) }
            rebuildWires(livePoints: wiredPoints)
        }
        capLights()
    }

    /// Battery charge/drain. Charging: +25/s wired to Core/coal,
    /// +0.5/s per nearby solar panel in daylight. Drain is
    /// proportional to the load it alone serves (a 10-power lamp
    /// drains 1.5/s, so a full battery lights it ~11 minutes;
    /// a 50-power extractor drains 7.5/s).
    func updateBatteries(dt: Float) {
        var needsRefresh: Bool = false
        for battery in buildings where battery.kind == .battery {
            let before: Float = battery.charge
            if battery.batteryCharging {
                battery.charge = min(batteryCapacity, battery.charge + 25 * dt)
            } else {
                var panels: Int = 0
                for other in buildings where other.kind == .solarPanel {
                    if distanceXZ(other.position, battery.position) <= batteryRange {
                        panels += 1
                    }
                }
                if panels > 0 {
                    let trickle: Float = Float(panels) * 0.5 * daylightFactor * weather.solarFactor
                    battery.charge = min(batteryCapacity, battery.charge + trickle * dt)
                }
            }
            var load: Float = 0
            for building in buildings where building.poweredByBattery {
                if distanceXZ(building.position, battery.position) <= batteryRange {
                    var servers: Int = 0
                    for other in buildings where other.kind == .battery && other.charge > 1 {
                        if distanceXZ(building.position, other.position) <= batteryRange {
                            servers += 1
                        }
                    }
                    load += Float(building.kind.powerUse) / Float(max(1, servers))
                }
            }
            if load > 0 && battery.charge > 0 {
                battery.charge = max(0, battery.charge - load * 0.08 * dt)
            }
            if (before > 1 && battery.charge <= 1) || (before <= 1 && battery.charge > 1) {
                needsRefresh = true
            }
            // Charge bar visual.
            if let bar = battery.node.childNode(withName: "chargeBar", recursively: false) {
                let fraction: Float = max(0.02, battery.charge / batteryCapacity)
                bar.scale = SCNVector3(x: fraction, y: 1, z: 1)
                bar.isHidden = battery.charge <= 1
            }
        }
        if needsRefresh {
            refreshPower()
        }
    }

    /// At most 6 real lights near the player (powered lamps and
    /// campfires); unpowered lamps stay dark. The rest glow
    /// emissive only. SceneKit charges every light per fragment.
    func capLights() {
        var lights: [(SCNNode, Float)] = []
        for building in buildings {
            let isLamp: Bool = building.kind == .lampPost && building.powered
            if isLamp || building.kind == .campfire {
                if let lightNode = building.node.childNode(withName: "pointLight", recursively: false) {
                    lights.append((lightNode, distanceXZ(playerPosition, building.position)))
                }
            } else if building.kind == .lampPost {
                if let lightNode = building.node.childNode(withName: "pointLight", recursively: false) {
                    lightNode.isHidden = true
                }
            }
        }
        lights.sort { $0.1 < $1.1 }
        for (index, entry) in lights.enumerated() {
            entry.0.isHidden = index >= 6
        }
    }

    func rebuildWires(livePoints: [(SCNVector3, Float)]) {
        wireRoot?.removeFromParentNode()
        let root: SCNNode = SCNNode()
        var drawn: Int = 0
        for building in buildings {
            if building.kind.isBuildingPiece || building.kind == .storage
                || building.kind == .craftingTable || isPowerSource(building) {
                continue
            }
            if !building.powered || drawn >= 70 { continue }
            // Wire from the nearest live point.
            var nearest: SCNVector3?
            var nearestDistance: Float = 999
            for point in livePoints {
                let distance: Float = distanceXZ(building.position, point.0)
                if distance <= point.1 && distance < nearestDistance
                    && distance > 0.5 {
                    nearestDistance = distance
                    nearest = point.0
                }
            }
            guard let from = nearest else { continue }
            let to: SCNVector3 = building.position
            let dx: Float = to.x - from.x
            let dz: Float = to.z - from.z
            let length: Float = sqrtf(dx * dx + dz * dz)
            if length < 3 { continue }
            // Sagging wire: 5 segments dipping in the middle (v19).
            let segments: Int = 5
            var previous: SCNVector3 = SCNVector3(x: from.x, y: 2.9, z: from.z)
            for step in 1...segments {
                let t: Float = Float(step) / Float(segments)
                let sag: Float = sinf(t * Float.pi) * min(1.1, length * 0.09)
                let point: SCNVector3 = SCNVector3(x: from.x + dx * t, y: 2.9 - sag, z: from.z + dz * t)
                let segDx: Float = point.x - previous.x
                let segDy: Float = point.y - previous.y
                let segDz: Float = point.z - previous.z
                let segLength: Float = sqrtf(segDx * segDx + segDy * segDy + segDz * segDz)
                let wire: SCNNode = addCylinder(radius: 0.028, height: segLength,
                                                color: UIColor(rgb: 0x55504A),
                                                x: (previous.x + point.x) / 2,
                                                y: (previous.y + point.y) / 2,
                                                z: (previous.z + point.z) / 2, parent: root)
                wire.eulerAngles.z = Float.pi / 2
                wire.eulerAngles.y = -atan2f(segDz, segDx)
                previous = point
            }
            _ = addSphere(radius: 0.09, color: UIColor(rgb: 0xFFE08A),
                          x: to.x, y: 2.9, z: to.z, parent: root, emissive: true)
            drawn += 1
        }
        scene.rootNode.addChildNode(root)
        wireRoot = root
    }

    /// Generators burn one coal every 12 seconds (18 with Coal
    /// Efficiency). A coal drill makes 1 coal / 5s, so one drill
    /// line sustains about two generators plus a refinery.
    func updateGenerators(dt: Float) {
        for building in buildings where building.kind == .generator {
            if building.fuel > 0 {
                building.timer += dt
                let burnInterval: Float = unlockedTech.contains("coalEfficiency") ? 18 : 12
                if building.timer >= burnInterval {
                    building.timer = 0
                    building.fuel -= 1
                    if building.fuel == 0 {
                        showMessage("⚡ Coal Generator is out of coal! Belt ⬛ coal into its green input.")
                        refreshPower()
                    }
                }
            } else {
                building.timer = 0
            }
        }
    }
}
