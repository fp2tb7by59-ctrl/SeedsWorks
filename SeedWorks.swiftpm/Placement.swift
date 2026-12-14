import Foundation
import SceneKit
import UIKit

// Placement validation and extractor facing, split from GameActions.swift for build speed.

extension GameModel {
    func validatePlacement(kind: BuildingKind, at position: SCNVector3, rotation: Float) -> (Bool, String) {
        if !canAfford(kind) {
            return (false, "Need \(kind.costText)")
        }
        if distanceXZ(position, corePosition) < 4.2 {
            return (false, "Too close to the Core")
        }
        if distanceXZ(position, playerPosition) < 2.2 {
            return (false, "Too close to you")
        }
        for building in buildings {
            let gap: Float = distanceXZ(position, building.position)
            if kind.isBuildingPiece && building.kind.isBuildingPiece {
                // House pieces tile on the 2m grid. A floor or roof may
                // share a tile with a wall/door/window; two solid pieces
                // may not share one.
                let layerable: Bool = kind == .floor || kind == .roof || building.kind == .floor || building.kind == .roof
                if gap < 0.6 && !layerable {
                    return (false, "That tile already has a piece")
                }
                if gap >= 0.6 && gap < 1.9 {
                    return (false, "Line pieces up on the grid")
                }
            } else if kind == .floor || kind == .roof {
                if gap < 0.6 {
                    return (false, "Blocked by \(building.kind.title)")
                }
            } else if kind == .conveyor && building.kind == .conveyor {
                // Corner belts sit 2.83m apart centre-to-centre but
                // their ends touch: that is a proper connection.
                let f1: (Float, Float) = forwardXZ(rotation: rotation)
                let f2: (Float, Float) = forwardXZ(rotation: building.rotation)
                let myStart: SCNVector3 = SCNVector3(x: position.x - f1.0 * 2, y: 0, z: position.z - f1.1 * 2)
                let myEnd: SCNVector3 = SCNVector3(x: position.x + f1.0 * 2, y: 0, z: position.z + f1.1 * 2)
                let otherStart: SCNVector3 = SCNVector3(x: building.position.x - f2.0 * 2, y: 0, z: building.position.z - f2.1 * 2)
                let otherEnd: SCNVector3 = SCNVector3(x: building.position.x + f2.0 * 2, y: 0, z: building.position.z + f2.1 * 2)
                let touching: Bool = distanceXZ(myStart, otherEnd) < 0.6
                    || distanceXZ(myEnd, otherStart) < 0.6
                if gap < 1.9 {
                    return (false, "That tile already has a belt")
                }
                if gap < 3.0 && !touching {
                    return (false, "Line belts up on the grid")
                }
            } else if gap < 3.4 {
                return (false, "Too close to another machine")
            }
        }
        for resource in resources.values {
            if distanceXZ(position, resource.position) < 2.4 {
                return (false, "Blocked by \(resource.kind.title)")
            }
        }
        let required: [NodeKind] = kind.requiredNodeKinds
        if kind.isExtractor {
            if let faced = facedResource(kind: kind, at: position, rotation: rotation) {
                let metres: Int = Int(distanceXZ(position, faced.position).rounded())
                return (true, "✅ Facing \(faced.kind.title) (\(metres)m) — tap CONFIRM")
            }
            // Something in range but not in front: tell them to rotate.
            var nearestName: String = ""
            var nearestDistance: Float = 999
            for resource in resources.values {
                if required.contains(resource.kind) {
                    let distance: Float = distanceXZ(position, resource.position)
                    if distance < nearestDistance {
                        nearestDistance = distance
                        nearestName = resource.kind.title
                    }
                }
            }
            if nearestDistance <= 9 {
                return (false, "↻ Rotate (⟳) to FACE the \(nearestName) — the front must point at it")
            }
            if nearestName.isEmpty {
                return (false, "Needs \(required.first?.title ?? "resource") in front within 9m — explore first")
            }
            let metres: Int = Int(nearestDistance.rounded())
            return (false, "Needs \(nearestName) in front within 9m (nearest \(metres)m)")
        }
        if kind == .robot {
            return (true, "✅ Your robot will harvest and deliver to storage")
        }
        if kind == .fighterRobot {
            return (true, "✅ Your fighter will follow you and attack enemies")
        }
        if kind == .craftingTable {
            return (true, "✅ Stand near it and open 📦 Inventory to craft")
        }
        if kind == .conveyor {
            // Tell the player if this belt actually connects.
            let forward: (Float, Float) = forwardXZ(rotation: rotation)
            let start: SCNVector3 = SCNVector3(x: position.x - forward.0 * 2.0, y: 0, z: position.z - forward.1 * 2.0)
            let end: SCNVector3 = SCNVector3(x: position.x + forward.0 * 2.0, y: 0, z: position.z + forward.1 * 2.0)
            var connected: Bool = false
            for building in buildings {
                if building.kind == .conveyor && distanceXZ(start, conveyorEnd(building)) < 1.9 { connected = true }
                if (building.kind.isExtractor || building.kind == .refinery
                    || building.kind == .sawmill || building.kind == .crusher)
                    && distanceXZ(start, outputPort(building)) < 1.9 { connected = true }
                if (building.kind == .refinery || building.kind == .generator
                    || building.kind == .sawmill || building.kind == .crusher)
                    && distanceXZ(end, inputPort(building)) < 2.0 { connected = true }
                if building.kind == .storage && distanceXZ(start, building.position) < 4.6 { connected = true }
                if building.kind == .storage && distanceXZ(end, building.position) < 3.6 { connected = true }
            }
            if distanceXZ(end, corePosition) < 4.4 { connected = true }
            return (true, connected
                ? "✅ Connected! Arrow shows item direction"
                : "⚠️ Not connected to anything yet - snap it to a port or belt end")
        }
        if kind.powerUse > 0 {
            var wired: Bool = distanceXZ(position, corePosition) <= 17
            for building in buildings {
                if (building.kind == .solarPanel || building.kind == .generator || building.kind == .repeater)
                    && distanceXZ(position, building.position) <= wireRange {
                    wired = true
                }
                if building.kind == .battery && building.charge > 1
                    && distanceXZ(position, building.position) <= batteryRange {
                    wired = true
                }
            }
            if !wired {
                return (true, "⚠️ No power here - Coal Generator/Repeater wire within 14m, or a charged Battery within 12m")
            }
        }
        if distanceXZ(position, corePosition) > sphereRadius && !kind.isBuildingPiece {
            return (true, "⚠️ Outside protective sphere - enemies can attack it!")
        }
        return (true, "✅ Good spot — tap CONFIRM")
    }

    /// The resource an extractor is actually pointing at: matching kind,
    /// within 9m, and inside the front cone. Extractors only work on
    /// what they face - rotate the ghost until this finds a target.
    func facedResource(kind: BuildingKind, at position: SCNVector3, rotation: Float) -> ResourceNode? {
        let required: [NodeKind] = kind.requiredNodeKinds
        if required.isEmpty { return nil }
        // Building front is local +Z, rotated by eulerAngles.y.
        let frontX: Float = sinf(rotation)
        let frontZ: Float = cosf(rotation)
        var best: ResourceNode?
        var bestDistance: Float = 9
        for resource in resources.values {
            if !required.contains(resource.kind) { continue }
            let dx: Float = resource.position.x - position.x
            let dz: Float = resource.position.z - position.z
            let distance: Float = sqrtf(dx * dx + dz * dz)
            if distance < 0.5 || distance > bestDistance { continue }
            let alignment: Float = (dx * frontX + dz * frontZ) / distance
            if alignment > 0.55 {
                bestDistance = distance
                best = resource
            }
        }
        return best
    }

    func outputKindForExtractor(kind: BuildingKind, at position: SCNVector3, rotation: Float) -> ResourceKind? {
        let required: [NodeKind] = kind.requiredNodeKinds
        if required.isEmpty { return nil }
        if let faced = facedResource(kind: kind, at: position, rotation: rotation) {
            return faced.kind.resource
        }
        return required[0].resource
    }

}
