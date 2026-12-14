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
        if newText.isEmpty {
            for building in buildings where building.kind == .battery {
                if distanceXZ(playerPosition, building.position) < 5 {
                    let percent: Int = Int(building.charge / batteryCapacity * 100)
                    newText = "🔋 Battery \(percent)% charged — powers lamps/machines within 12m, no wires"
                    break
                }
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
        // Feed a refinery/generator by hand.
        for building in buildings {
            if distanceXZ(playerPosition, building.position) >= 4.6 { continue }
            if building.kind == .battery {
                let percent: Int = Int(building.charge / batteryCapacity * 100)
                let state: String = building.batteryCharging ? "charging from wire" : (building.charge > 1 ? "powering 12m around it" : "empty — wire it to Core/Coal Generator")
                showMessage("🔋 Battery \(percent)% — \(state). Far lamps need no long wire!", seconds: 4)
                return
            }
            if building.kind == .gearCrafter && (amount(.ironPlate) > 0 || amount(.copperWire) > 0) {
                let plates: Int = min(amount(.ironPlate), 6)
                let wire: Int = min(amount(.copperWire), 12)
                inventory[.ironPlate] = amount(.ironPlate) - plates
                inventory[.copperWire] = amount(.copperWire) - wire
                building.inputIron += plates
                building.inputCopper += wire
                showMessage("Gear Crafter input: plates \(building.inputIron), wire \(building.inputCopper). 1 plate + 2 wire = 1 gear.")
                saveGame()
                return
            }
            if building.kind == .sawmill && amount(.wood) > 0 {
                let fed: Int = min(amount(.wood), 10)
                inventory[.wood] = amount(.wood) - fed
                building.inputWood += fed
                showMessage("🪚 Fed \(fed) wood into the Sawmill. Planks coming out the back!")
                saveGame()
                return
            }
            if building.kind == .crusher && amount(.stone) > 0 {
                let fed: Int = min(amount(.stone), 10)
                inventory[.stone] = amount(.stone) - fed
                building.inputStone += fed
                showMessage("🗜️ Fed \(fed) stone into the Crusher.")
                saveGame()
                return
            }
            if building.kind == .generator && amount(.coal) > 0 {
                let fed: Int = min(amount(.coal), 10)
                inventory[.coal] = amount(.coal) - fed
                building.fuel += fed
                showMessage("⬛ Fed \(fed) coal into the Generator. Fuel: \(building.fuel) · ⚡ \(powerUsed)/\(powerGenerated)")
                refreshPower()
                saveGame()
                return
            }
            if building.kind == .refinery
                && (amount(.ironOre) > 0 || amount(.copperOre) > 0 || amount(.coal) > 0 || amount(.goldOre) > 0) {
                let iron: Int = min(amount(.ironOre), 10)
                let copper: Int = min(amount(.copperOre), 10)
                let coal: Int = min(amount(.coal), 10)
                let gold: Int = min(amount(.goldOre), 10)
                inventory[.ironOre] = amount(.ironOre) - iron
                inventory[.copperOre] = amount(.copperOre) - copper
                inventory[.coal] = amount(.coal) - coal
                inventory[.goldOre] = amount(.goldOre) - gold
                building.inputIron += iron
                building.inputCopper += copper
                building.inputCoal += coal
                building.inputGold += gold
                showMessage("🏭 Refinery input: ⛏️\(building.inputIron) 🟠\(building.inputCopper) ⬛\(building.inputCoal). Needs coal to refine!")
                saveGame()
                return
            }
        }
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
            if !byRobot && resource.kind == .tree && Float.random(in: 0..<1) < 0.25 {
                _ = addResource(.apple, 1, ignoreCapacity: true)
                showMessage("🍎 Apple! Eat it, or cook meals at a 🔥 campfire.")
            }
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
        if let locked = eraLockedReason(for: kind) {
            showMessage(locked, seconds: 4)
            return
        }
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
        previewRotation = (atan2f(forward.0, forward.1) / (Float.pi / 2)).rounded() * (Float.pi / 2)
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
        // Micro-adjust removed in v19: everything lives on the grid.
        _ = dx; _ = dz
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
        previewRotation += Float.pi / 2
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
        // Connection system: belts snap exactly onto ports and belt
        // ends (position AND rotation), pieces snap to the closest
        // neighbouring tile. Checked case by case in v8.
        if previewOffsetX == 0 && previewOffsetZ == 0 {
            if kind == .conveyor {
                var candidates: [(Float, Float, Float)] = []
                for building in buildings {
                    let machineForward: (Float, Float) = forwardXZ(rotation: building.rotation)
                    if building.kind == .conveyor {
                        // Chain: start touching the other belt's end.
                        candidates.append((building.position.x + machineForward.0 * 4,
                                           building.position.z + machineForward.1 * 4,
                                           building.rotation))
                        // Corner belts: turn left or right at the end.
                        let endX: Float = building.position.x + machineForward.0 * 2
                        let endZ: Float = building.position.z + machineForward.1 * 2
                        for perp in [(machineForward.1, -machineForward.0),
                                     (-machineForward.1, machineForward.0)] as [(Float, Float)] {
                            candidates.append((endX + perp.0 * 2, endZ + perp.1 * 2,
                                               atan2f(perp.0, perp.1)))
                        }
                    } else if building.kind.isExtractor || building.kind == .refinery
                        || building.kind == .sawmill || building.kind == .crusher {
                        // Start touching the OUTPUT port, pointing away.
                        let port: SCNVector3 = outputPort(building)
                        candidates.append((port.x - machineForward.0 * 2.0,
                                           port.z - machineForward.1 * 2.0,
                                           atan2f(-machineForward.0, -machineForward.1)))
                    }
                    if building.kind == .refinery || building.kind == .generator
                        || building.kind == .sawmill || building.kind == .crusher {
                        // End touching the INPUT hopper, pointing in.
                        let port: SCNVector3 = inputPort(building)
                        candidates.append((port.x + machineForward.0 * 2.0,
                                           port.z + machineForward.1 * 2.0,
                                           atan2f(-machineForward.0, -machineForward.1)))
                    }
                    if building.kind == .storage {
                        // Out of any chest side, pointing away.
                        for side in [(1, 0), (-1, 0), (0, 1), (0, -1)] as [(Float, Float)] {
                            candidates.append((building.position.x + side.0 * 4,
                                               building.position.z + side.1 * 4,
                                               atan2f(side.0, side.1)))
                        }
                    }
                }
                var bestDistance: Float = 4.2
                for candidate in candidates {
                    let gap: Float = distanceXZ(SCNVector3(x: candidate.0, y: 0, z: candidate.1),
                                                SCNVector3(x: targetX, y: 0, z: targetZ))
                    if gap < bestDistance {
                        bestDistance = gap
                        targetX = candidate.0
                        targetZ = candidate.1
                        previewRotation = candidate.2
                    }
                }
            } else if kind.isBuildingPiece {
                var bestDistance: Float = 4.6
                for building in buildings where building.kind.isBuildingPiece {
                    for side in [(2, 0), (-2, 0), (0, 2), (0, -2)] as [(Float, Float)] {
                        let snapX: Float = building.position.x + side.0
                        let snapZ: Float = building.position.z + side.1
                        let gap: Float = distanceXZ(SCNVector3(x: snapX, y: 0, z: snapZ),
                                                    SCNVector3(x: targetX, y: 0, z: targetZ))
                        if gap < bestDistance {
                            bestDistance = gap
                            targetX = snapX
                            targetZ = snapZ
                            if kind == .wall || kind == .windowWall || kind == .door
                                || kind == .fence || kind == .stoneWall {
                                previewRotation = building.rotation
                            }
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
