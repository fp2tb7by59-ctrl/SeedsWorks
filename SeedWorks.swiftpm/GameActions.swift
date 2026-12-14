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
        for building in buildings {
            if building.buffer > 0, let kind = building.bufferKind,
               distanceXZ(playerPosition, building.position) < 4.2 {
                newText = "\(kind.icon) Harvest: collect \(building.buffer) \(kind.title) from \(building.kind.title)"
                break
            }
        }
        if newText.isEmpty, let resource = nearestResource(to: playerPosition, maxDistance: 3.8) {
            newText = "\(resource.kind.resource.icon) Harvest \(resource.kind.title) (\(resource.amount) left)"
        }
        // Only publish on change, so the HUD does not redraw needlessly.
        if newText != nearbyText {
            nearbyText = newText
        }
    }

    func harvest() {
        guard phase == .playing else { return }
        // Collect a machine's waiting output by hand first.
        for building in buildings {
            if building.buffer > 0, let kind = building.bufferKind,
               distanceXZ(playerPosition, building.position) < 4.2 {
                let accepted: Int = addResourcePartial(kind, building.buffer)
                if accepted > 0 {
                    building.buffer -= accepted
                    if building.buffer == 0 { building.bufferKind = nil }
                    swingTimer = 0.32
                    showMessage("\(kind.icon) Collected \(accepted) \(kind.title) by hand from \(building.kind.title).")
                    checkObjectives()
                    saveGame()
                } else {
                    showMessage("Storage is full! Build a Big Chest 📦")
                }
                return
            }
        }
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
            // Punching/harvesting trees sometimes drops a tree seed.
            if !byRobot && resource.kind == .tree && Float.random(in: 0..<1) < 0.35 {
                _ = addResource(.treeSeed, 1, ignoreCapacity: true)
                showMessage("🌱 Tree seed! Plant it from 📦 Inventory to grow a tree farm.")
            }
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
        previewOffsetX = 0
        previewOffsetZ = 0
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

    // Micro-adjuster: nudge the ghost in small 0.5m steps.
    func nudgePreview(dx: Float, dz: Float) {
        previewOffsetX = max(-3, min(3, previewOffsetX + dx))
        previewOffsetZ = max(-3, min(3, previewOffsetZ + dz))
        updatePreview()
    }

    func resetNudge() {
        previewOffsetX = 0
        previewOffsetZ = 0
        updatePreview()
    }

    func cancelBuild() {
        selectedBuilding = nil
        previewOffsetX = 0
        previewOffsetZ = 0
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
        // Easy connecting: belts snap to the end of a nearby belt,
        // house pieces snap beside a nearby piece, lined up with it.
        if previewOffsetX == 0 && previewOffsetZ == 0 {
            if kind == .conveyor {
                var bestDistance: Float = 3.2
                for building in buildings where building.kind == .conveyor {
                    let dirX: Float = sinf(building.rotation)
                    let dirZ: Float = cosf(building.rotation)
                    let snapX: Float = building.position.x + dirX * 3.4
                    let snapZ: Float = building.position.z + dirZ * 3.4
                    let gap: Float = distanceXZ(SCNVector3(x: snapX, y: 0, z: snapZ), SCNVector3(x: targetX, y: 0, z: targetZ))
                    if gap < bestDistance {
                        bestDistance = gap
                        targetX = snapX
                        targetZ = snapZ
                        previewRotation = building.rotation
                    }
                }
            } else if kind.isBuildingPiece {
                var bestDistance: Float = 3.4
                for building in buildings where building.kind.isBuildingPiece {
                    let dx: Float = targetX - building.position.x
                    let dz: Float = targetZ - building.position.z
                    let gap: Float = sqrtf(dx * dx + dz * dz)
                    if gap < bestDistance && gap > 0.1 {
                        bestDistance = gap
                        if abs(dx) > abs(dz) {
                            targetX = building.position.x + (dx > 0 ? 2 : -2)
                            targetZ = building.position.z
                        } else {
                            targetX = building.position.x
                            targetZ = building.position.z + (dz > 0 ? 2 : -2)
                        }
                        if kind == .wall || kind == .windowWall || kind == .door || kind == .fence {
                            previewRotation = building.rotation
                        }
                    }
                }
            }
        }
        // Micro-adjuster offset applies after snapping.
        targetX += previewOffsetX
        targetZ += previewOffsetZ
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

}
