import Foundation
import SceneKit
import UIKit

// Wired power (v8): Core, solar panels and coal generators feed
// machines through wires. Repeaters extend the wire range. A machine
// with no wire to a live source does not run.

extension GameModel {

    var wireRange: Float { return 14 }

    func isPowerSource(_ building: Building) -> Bool {
        if building.kind == .solarPanel { return daylightFactor * weather.solarFactor > 0.08 }
        if building.kind == .generator { return building.fuel > 0 }
        return false
    }

    /// Recompute which buildings are wired to a live source, and
    /// redraw the wire lines. Called when buildings change and once
    /// a second (generator fuel runs out).
    func refreshPower() {
        var livePoints: [(SCNVector3, Float)] = [(corePosition, 17)]
        for building in buildings where isPowerSource(building) {
            livePoints.append((building.position, wireRange))
        }
        // Repeaters chain: a repeater near a live point becomes live.
        var changed: Bool = true
        var liveRepeaters: Set<UUID> = []
        while changed {
            changed = false
            for building in buildings where building.kind == .repeater && !liveRepeaters.contains(building.id) {
                for point in livePoints {
                    if distanceXZ(building.position, point.0) <= point.1 {
                        liveRepeaters.insert(building.id)
                        livePoints.append((building.position, wireRange))
                        changed = true
                        break
                    }
                }
            }
        }
        for building in buildings {
            if building.kind == .repeater {
                building.powered = liveRepeaters.contains(building.id)
            } else if isPowerSource(building) {
                building.powered = true
            } else {
                var powered: Bool = false
                for point in livePoints {
                    if distanceXZ(building.position, point.0) <= point.1 {
                        powered = true
                        break
                    }
                }
                building.powered = powered
            }
        }
        // Only redraw wires when something actually changed
        // (swarm perf bot: rebuilding 140 nodes every second).
        var signature: String = ""
        for building in buildings where building.powered {
            signature += "\(building.id.uuidString);"
        }
        signature += "|\(livePoints.count)|\(Int(daylightFactor * 10))"
        if signature != wireSignature {
            wireSignature = signature
            rebuildWires(livePoints: livePoints)
        }
        capLights()
    }

    /// At most 6 real lights near the player (lamps/campfires);
    /// the rest glow emissive only. SceneKit charges every light
    /// against every fragment.
    func capLights() {
        var lights: [(SCNNode, Float)] = []
        for building in buildings {
            if building.kind == .lampPost || building.kind == .campfire {
                if let lightNode = building.node.childNode(withName: "pointLight", recursively: false) {
                    lights.append((lightNode, distanceXZ(playerPosition, building.position)))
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
            if length < 0.5 { continue }
            let wire: SCNNode = addCylinder(radius: 0.045, height: length,
                                            color: UIColor(rgb: 0x2B2B30),
                                            x: (from.x + to.x) / 2, y: 2.6,
                                            z: (from.z + to.z) / 2, parent: root)
            wire.eulerAngles.z = Float.pi / 2
            wire.eulerAngles.y = -atan2f(dz, dx)
            let glow: SCNNode = addSphere(radius: 0.11, color: UIColor(rgb: 0xFFE08A),
                                          x: to.x, y: 2.6, z: to.z, parent: root, emissive: true)
            _ = glow
            drawn += 1
        }
        scene.rootNode.addChildNode(root)
        wireRoot = root
    }

    /// Generators burn one coal every 20 seconds while they have fuel.
    func updateGenerators(dt: Float) {
        for building in buildings where building.kind == .generator {
            if building.fuel > 0 {
                building.timer += dt
                if building.timer >= 20 {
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
