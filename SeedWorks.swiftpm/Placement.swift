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
                // share a tile with a different layer (wall/door/window
                // or each other); two of the same piece may not.
                let layerable: Bool = kind != building.kind && (kind == .floor || kind == .roof || building.kind == .floor || building.kind == .roof)
                if gap < 0.6 && !layerable {
                    return (false, "That tile already has a piece")
                }
                if gap >= 0.6 && gap < 1.9 {
                    return (false, "Line pieces up on the grid")
                }
            } else if building.kind == .floor || building.kind == .roof {
                // Machines and tables can sit on your house floor,
                // under your roof.
                continue
            } else if kind == .floor || kind == .roof {
                if gap < 0.6 {
                    return (false, "Blocked by \(building.kind.title)")
                }
            } else if kind.isBuildingPiece {
                // Walls and fences can enclose a base, just not inside
                // a machine.
                if gap < 1.9 {
                    return (false, "Too close to \(building.kind.title)")
                }
            } else if gap < 3.4 {
                return (false, "Too close to another machine")
            }
        }
        for resource in resources.values {
            if !kinds.isEmpty && !kinds.contains(resource.kind) {
                continue
            }
            let distance: Float = distanceXZ(position, resource.position)
            if distance < bestDistance {
                bestDistance = distance
                best = resource
            }
        }
        return best
    }

    func updateNearbyText() {
        var newText: String = ""
        if let resource = nearestResource(to: playerPosition, maxDistance: 3.8) {
            newText = "\(resource.kind.resource.icon) Harvest \(resource.kind.title) (\(resource.amount) left)"
        }
        // Only publish on change, so the HUD does not redraw needlessly.
        if newText != nearbyText {
            nearbyText = newText
        }
    }

    func harvest() {
        guard phase == .playing else { return }
        guard let resource = nearestResource(to: playerPosition, maxDistance: 3.8) else {
            showMessage("Walk close to a tree, rock or deposit, then tap Harvest.")
            return
        }
        if totalStored >= storageCapacity {
            showMessage("Storage is full! Build a Big Chest 📦")
            return
        }
        let dx: Float = resource.position.x - playerPosition.x
        let dz: Float = resource.position.z - playerPosition.z
        playerHeading = atan2f(dx, dz)
        swingTimer = 0.32
        let toolBonus: Int = resource.kind == .tree ? axeLevel : pickLevel
        collectFrom(resource: resource, count: 1 + toolBonus, byRobot: false)
        checkObjectives()
    }

    @discardableResult
    func collectFrom(resource: ResourceNode, count: Int, byRobot: Bool) -> Int {
        var collected: Int = 0
        for _ in 0..<count {
            if resource.amount <= 0 { break }
            if !byRobot {
                if !addResource(resource.kind.resource, 1) {
                    break
                }
            }
            resource.amount -= 1
            collected += 1
            totalHarvested += 1
        }
        if collected > 0 {
            pulseResource(resource)
            if resource.amount <= 0 {
                remainingResources[resource.id] = 0
                resource.node.removeFromParentNode()
                resources.removeValue(forKey: resource.id)
                if !byRobot {
                    showMessage("\(resource.kind.title) finished. Explore for more!")
                }
            } else {
                remainingResources[resource.id] = resource.amount
            }
        }
        return collected
    }

    func pulseResource(_ resource: ResourceNode) {
        let small: Float = resource.baseScale * 0.92
        let normal: Float = resource.baseScale
        resource.node.removeAllActions()
        let shrink: SCNAction = SCNAction.scale(to: CGFloat(small), duration: 0.07)
        let grow: SCNAction = SCNAction.scale(to: CGFloat(normal), duration: 0.12)
        resource.node.runAction(SCNAction.sequence([shrink, grow]))
    }

    // MARK: Building

    func selectBuilding(_ kind: BuildingKind) {
        if selectedBuilding == kind {
            cancelBuild()
            return
        }
        selectedBuilding = kind
        // Start facing the way the camera looks, so extractors and
        // belts usually point the right way immediately.
        let forward: (Float, Float) = cameraForwardXZ()
        previewRotation = atan2f(forward.0, forward.1)
        if let old = previewNode {
            old.removeFromParentNode()
        }
        let ghost: SCNNode = makeBuildingVisual(kind: kind, ghost: true)
        scene.rootNode.addChildNode(ghost)
        previewNode = ghost
        if let base = ghost.childNode(withName: "basePlate", recursively: false) {
            previewBaseMaterial = base.geometry?.materials.first
        }
        updatePreview()
        showMessage("\(kind.icon) \(kind.title): \(kind.detail) Cost \(kind.costText)", seconds: 4)
    }

    func cancelBuild() {
        selectedBuilding = nil
        buildValid = false
        buildHint = ""
        if let ghost = previewNode {
            ghost.removeFromParentNode()
        }
        previewNode = nil
        previewBaseMaterial = nil
    }

    func rotatePreview() {
        previewRotation += Float.pi / 4
        updatePreview()
    }

    func cameraForwardXZ() -> (Float, Float) {
        return (-sinf(cameraYaw), -cosf(cameraYaw))
    }

    func updatePreview() {
        guard let kind = selectedBuilding, let ghost = previewNode else { return }
        let forward: (Float, Float) = cameraForwardXZ()
        var targetX: Float = playerPosition.x + forward.0 * 5.5
        var targetZ: Float = playerPosition.z + forward.1 * 5.5
        // Snap to a friendly 2 metre grid so pieces line up.
        targetX = (targetX / 2).rounded() * 2
        targetZ = (targetZ / 2).rounded() * 2
        previewPosition = SCNVector3(x: targetX, y: 0, z: targetZ)
        ghost.position = previewPosition
        ghost.eulerAngles.y = previewRotation

        let result: (Bool, String) = validatePlacement(kind: kind, at: previewPosition, rotation: previewRotation)
        if result.0 != buildValid {
            buildValid = result.0
        }
        if result.1 != buildHint {
            buildHint = result.1
        }
        if let material = previewBaseMaterial {
            if buildValid {
                material.diffuse.contents = UIColor(rgb: 0x35C759)
                material.emission.contents = UIColor(rgb: 0x35C759)
                material.emission.intensity = 0.55
            } else {
                material.diffuse.contents = UIColor(rgb: 0xE5484D)
                material.emission.contents = UIColor(rgb: 0xE5484D)
                material.emission.intensity = 0.55
            }
        }
    }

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
                return (false, "Needs \(required[0].title) in front within 9m — explore first")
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
