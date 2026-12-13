import Foundation
import SceneKit
import UIKit

extension GameModel {

    // MARK: Harvesting by hand

    func nearestResource(to position: SCNVector3, maxDistance: Float, kinds: [NodeKind] = []) -> ResourceNode? {
        var best: ResourceNode?
        var bestDistance: Float = maxDistance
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
            showMessage("Storage is full! Build a Storage Silo 🛢️")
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
        previewRotation = 0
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

        let result: (Bool, String) = validatePlacement(kind: kind, at: previewPosition)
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

    func validatePlacement(kind: BuildingKind, at position: SCNVector3) -> (Bool, String) {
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
            if distanceXZ(position, building.position) < 3.4 {
                return (false, "Too close to another machine")
            }
        }
        for resource in resources.values {
            if distanceXZ(position, resource.position) < 2.4 {
                return (false, "Blocked by \(resource.kind.title)")
            }
        }
        let required: [NodeKind] = kind.requiredNodeKinds
        if !required.isEmpty {
            var nearbyCount: Int = 0
            var nearestName: String = ""
            var nearestDistance: Float = 999
            for resource in resources.values {
                if required.contains(resource.kind) {
                    let distance: Float = distanceXZ(position, resource.position)
                    if distance <= 9 {
                        nearbyCount += 1
                    }
                    if distance < nearestDistance {
                        nearestDistance = distance
                        nearestName = resource.kind.title
                    }
                }
            }
            if nearbyCount == 0 {
                if nearestName.isEmpty {
                    return (false, "Needs \(required[0].title) within 9m — explore first")
                }
                let metres: Int = Int(nearestDistance.rounded())
                return (false, "Needs \(nearestName) within 9m (nearest \(metres)m)")
            }
            return (true, "✅ \(nearbyCount) resource node(s) in range — tap CONFIRM")
        }
        if kind == .robot {
            return (true, "✅ Your robot will harvest and deliver to storage")
        }
        if kind == .fighterRobot {
            return (true, "✅ Your fighter will follow you and attack enemies")
        }
        if kind == .craftingTable {
            return (true, "✅ Stand near it and tap 🔨 to craft")
        }
        return (true, "✅ Good spot — tap CONFIRM")
    }

    func outputKindForExtractor(kind: BuildingKind, at position: SCNVector3) -> ResourceKind? {
        let required: [NodeKind] = kind.requiredNodeKinds
        if required.isEmpty { return nil }
        if let nearest = nearestResource(to: position, maxDistance: 9.5, kinds: required) {
            return nearest.kind.resource
        }
        return required[0].resource
    }

}
